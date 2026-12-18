// Only coverage and simulation use this host. The safety proof leaves feedback free.
// Send 48 CFG words and 513 WT words, then select the image stream.
module cover_host (input wire core_clk, rst_n);
  wire ready, b_start;
  logic [9:0] n;
  logic b_done;

  always @(posedge core_clk or negedge rst_n) begin
    if (!rst_n) begin
      n      <= 0;
      b_done <= 0;
    end else begin
      if (ready && n < 561)
        n <= n + 1'b1;

      // SRAM B replies one cycle after each request.
      b_done <= b_start;
    end
  end

  system_top dut (
    .core_clk                 (core_clk),
    .rst_n                    (rst_n),
    .load_ready_raw           (ready),

    .load_valid_w             (1'b1),
    .load_last_w              (n == 47 || n == 560),
    .load_sel                 (n == 561),
    .load_data_w              ({22'b0, n}),

    .run_sram_b_start         (b_start),
    .sram_b_done              (b_done),
    .conv_frame_rearm_done    (b_done),
    .conv_in_adapter_up_ready (1'b1),
    .sram_a_data_ready        (1'b1),
    .conv_pool_valid          (1'b1),
    .conv_pool_data           (32'd0),

    .fc_done                  (1'b1),
    .fc_acc0                  (32'd0),
    .fc_acc1                  (32'd0),
    .fc_acc2                  (32'd0),

    .predict_valid            (),
    .predict_class            (),
    .busy                     ()
  );
endmodule
