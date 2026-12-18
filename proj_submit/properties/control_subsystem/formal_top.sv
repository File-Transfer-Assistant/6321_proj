// Connect the FSMs as in system_top and observe their requests before the SRAM A mux.
// Memory and compute feedback can change on any cycle.
module control_subsystem (
  input wire clk, rst_n,
  input wire load_sel, load_valid, load_last,
  input wire [31:0] load_data,
  input wire preload_wr_ready, conv_adapter_up_ready,
  input wire sram_a_done, sram_b_done, conv_frame_rearm, fc_done,
  input wire signed [31:0] fc_acc0, fc_acc1, fc_acc2
);
  wire runner_start, runner_done, runner_busy, runner_is_fc, runner_pass_id;
  wire [1:0] runner_layer_sel;
  wire top_a_start, run_a_start, run_a_pass, predict_valid;
  wire [2:0] top_a_layer, run_a_layer;
  wire [1:0] top_a_data, run_a_data;

  top_fsm #(.ACC_W(32)) u_top_fsm (
    .clk                   (clk),
    .rst_n                 (rst_n),
    .load_sel              (load_sel),
    .load_valid            (load_valid),
    .load_last             (load_last),
    .load_data             (load_data),
    .load_ready            (),
    .busy                  (),
    .predict_valid         (predict_valid),
    .predict_class         (),

    .runner_start          (runner_start),
    .runner_layer_sel      (runner_layer_sel),
    .runner_pass_id        (runner_pass_id),
    .runner_is_fc          (runner_is_fc),
    .runner_done           (runner_done),

    .sram_a_start          (top_a_start),
    .sram_a_layer_sel      (top_a_layer),
    .sram_a_data_sel       (top_a_data),
    .sram_a_done           (sram_a_done),

    .preload_wr_valid      (),
    .preload_wr_data       (),
    .preload_wr_ready      (preload_wr_ready),

    .pixel_stream_active   (),
    .conv_adapter_up_ready (conv_adapter_up_ready),
    .conv_frame_rearm      (conv_frame_rearm),

    .fc_acc0               (fc_acc0),
    .fc_acc1               (fc_acc1),
    .fc_acc2               (fc_acc2)
  );

  layer_runner_fsm u_runner (
    .clk              (clk),
    .rst_n            (rst_n),
    .start            (runner_start),
    .layer_sel        (runner_layer_sel),
    .pass_id          (runner_pass_id),
    .is_fc            (runner_is_fc),
    .done             (runner_done),
    .busy             (runner_busy),

    .sram_a_start     (run_a_start),
    .sram_a_layer_sel (run_a_layer),
    .sram_a_data_sel  (run_a_data),
    .sram_a_pass_id   (run_a_pass),
    .sram_a_done      (sram_a_done),

    .sram_b_start     (),
    .sram_b_layer_sel (),
    .sram_b_data_sel  (),
    .sram_b_pass_id   (),
    .sram_b_done      (sram_b_done),
    .conv_frame_rearm (conv_frame_rearm),
    .fc_done          (fc_done)
  );
endmodule
