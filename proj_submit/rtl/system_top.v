// The host supplies packed 32-bit words. SRAM B and the compute blocks drive
// the feedback inputs. Both FSMs and the SRAM A path use the original wiring.
// Mux logic from the accelerator system_top.v, lines 199-228 and 373-434.
module system_top (
  input wire core_clk, rst_n,

  // load_last_w marks the last valid word in each host segment.
  input wire load_sel, load_valid_w, load_last_w,  // load_sel = 0 for the model, 1 for pixels
  input wire [31:0] load_data_w,

  input wire sram_b_done, conv_frame_rearm_done, fc_done,
  input wire conv_in_adapter_up_ready, sram_a_data_ready,  // Pixel and SRAM read backpressure
  input wire conv_pool_valid,                     // L2 writeback to SRAM A
  input wire [31:0] conv_pool_data,
  input wire signed [31:0] fc_acc0, fc_acc1, fc_acc2,

  output wire load_ready_raw, busy, predict_valid,
  output wire [1:0] predict_class,
  output wire run_sram_b_start                    // External SRAM B request
);
  wire runner_start, runner_done, runner_pass_id, runner_is_fc;
  wire [1:0] runner_layer_sel;

  wire top_sram_a_start, run_sram_a_start, run_sram_a_pass_id;
  wire [2:0] top_sram_a_layer_sel, run_sram_a_layer_sel, run_sram_b_layer_sel;
  wire [1:0] top_sram_a_data_sel, run_sram_a_data_sel, run_sram_b_data_sel;
  wire run_sram_b_pass_id, preload_wr_valid, pixel_stream_active;
  wire [31:0] preload_wr_data;

  wire sram_a_start, sram_a_done, sram_a_pass_id, sram_a_pool_ready;
  wire [2:0] sram_a_layer_sel;
  wire [1:0] sram_a_data_sel;
  wire [31:0] sram_a_read_data;
  wire sram_a_data_valid, sram_a_data_last;

  // Register the owner and delay start one cycle so the command lines up with it.
  reg preload_mode;
  always @(posedge core_clk or negedge rst_n) begin
    if (!rst_n)                preload_mode <= 1'b1;
    else if (top_sram_a_start) preload_mode <= 1'b1;
    else if (run_sram_a_start) preload_mode <= 1'b0;
  end

  reg sram_a_start_d;
  always @(posedge core_clk or negedge rst_n) begin
    if (!rst_n) sram_a_start_d <= 1'b0;
    else        sram_a_start_d <= top_sram_a_start | run_sram_a_start;
  end

  assign sram_a_start     = sram_a_start_d;
  assign sram_a_layer_sel = preload_mode ? top_sram_a_layer_sel : run_sram_a_layer_sel;
  assign sram_a_data_sel  = preload_mode ? top_sram_a_data_sel  : run_sram_a_data_sel;
  assign sram_a_pass_id   = preload_mode ? 1'b0                : run_sram_a_pass_id;

  // The host and the L2 pool output share the write port.
  wire [31:0] sram_a_pool_data  = preload_mode ? load_data_w    : conv_pool_data;
  wire        sram_a_pool_valid = preload_mode ? (preload_wr_valid && load_valid_w)
                                              : conv_pool_valid;
  wire        preload_wr_ready  = preload_mode ? sram_a_pool_ready : 1'b0;

  // Both FSMs see the same SRAM A completion pulse.
  top_fsm #(.ACC_W(32)) u_top_fsm (
    .clk                   (core_clk),
    .rst_n                 (rst_n),
    .load_sel              (load_sel),
    .load_valid            (load_valid_w),
    .load_data             (load_data_w),
    .load_last             (load_last_w),
    .load_ready            (load_ready_raw),
    .busy                  (busy),
    .predict_valid         (predict_valid),
    .predict_class         (predict_class),

    .runner_start          (runner_start),
    .runner_layer_sel      (runner_layer_sel),
    .runner_pass_id        (runner_pass_id),
    .runner_is_fc          (runner_is_fc),
    .runner_done           (runner_done),

    .sram_a_start          (top_sram_a_start),
    .sram_a_layer_sel      (top_sram_a_layer_sel),
    .sram_a_data_sel       (top_sram_a_data_sel),
    .sram_a_done           (sram_a_done),

    .preload_wr_valid      (preload_wr_valid),
    .preload_wr_data       (preload_wr_data),
    .preload_wr_ready      (preload_wr_ready),

    .pixel_stream_active   (pixel_stream_active),
    .conv_adapter_up_ready (conv_in_adapter_up_ready),
    .conv_frame_rearm      (conv_frame_rearm_done),

    .fc_acc0               (fc_acc0),
    .fc_acc1               (fc_acc1),
    .fc_acc2               (fc_acc2)
  );

  layer_runner_fsm u_runner (
    .clk              (core_clk),
    .rst_n            (rst_n),
    .start            (runner_start),
    .layer_sel        (runner_layer_sel),
    .pass_id          (runner_pass_id),
    .is_fc            (runner_is_fc),
    .busy             (),
    .done             (runner_done),

    .sram_a_start     (run_sram_a_start),
    .sram_a_layer_sel (run_sram_a_layer_sel),
    .sram_a_data_sel  (run_sram_a_data_sel),
    .sram_a_pass_id   (run_sram_a_pass_id),
    .sram_a_done      (sram_a_done),

    .sram_b_start     (run_sram_b_start),
    .sram_b_layer_sel (run_sram_b_layer_sel),
    .sram_b_data_sel  (run_sram_b_data_sel),
    .sram_b_pass_id   (run_sram_b_pass_id),
    .sram_b_done      (sram_b_done),
    .conv_frame_rearm (conv_frame_rearm_done),
    .fc_done          (fc_done)
  );

  top_sram_A u_sram_a (
    .clk        (core_clk),
    .rst_n      (rst_n),
    .layer_sel  (sram_a_layer_sel),
    .data_sel   (sram_a_data_sel),
    .pass_id    (sram_a_pass_id),

    .start      (sram_a_start),
    .busy       (),
    .done       (sram_a_done),
    .data_ready (sram_a_data_ready),
    .read_data  (sram_a_read_data),
    .data_valid (sram_a_data_valid),
    .data_last  (sram_a_data_last),
    .pool_ready (sram_a_pool_ready),
    .pool_data  (sram_a_pool_data),
    .pool_valid (sram_a_pool_valid)
  );
endmodule
