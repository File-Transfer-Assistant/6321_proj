// Plan B 验证顶层。保留原 DUT 的两个 FSM、SRAM A 选择器和存储通路。
// 输入从打包后的 32 位主机接口开始。SRAM B 和计算单元以外部反馈表示。
// 两段 RTL 来自原 system_top.v 的 199–228 行和 373–434 行。
module system_top (
  input wire core_clk, rst_n,
  input wire load_sel, load_valid_w, load_last_w,       // 模型或图像、数据有效、分段末字
  input wire [31:0] load_data_w,                      // 已打包的主机数据
  input wire sram_b_done, conv_frame_rearm_done, fc_done, // 外部完成反馈
  input wire conv_in_adapter_up_ready, sram_a_data_ready, // 图像及 SRAM 读接收端
  input wire conv_pool_valid,                         // L2 写回数据有效
  input wire [31:0] conv_pool_data,
  input wire signed [31:0] fc_acc0, fc_acc1, fc_acc2,
  output wire load_ready_raw, busy, predict_valid,
  output wire [1:0] predict_class,
  output wire run_sram_b_start                       // 仅供外界观察 B 请求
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

  // 请求源选择寄存器及一拍延迟。预加载写入与 L2 写回共用 A 的写端口。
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

  // =============================================================
  // SRAM_A write port MUX
  // =============================================================
  // Preload: load_data from external host
  // Inference: pool_data from Conv (L2 writeback to SRAM_A)
  wire [31:0] sram_a_pool_data  = preload_mode ? load_data_w    : conv_pool_data;
  wire        sram_a_pool_valid = preload_mode ? (preload_wr_valid && load_valid_w)
                                               : conv_pool_valid;
  // (removed sram_a_pool_last — top_sram_A no longer requires a last marker)

  // SRAM_A preload_wr_ready = sram_a_pool_ready (when in preload mode)
  wire        preload_wr_ready  = preload_mode ? sram_a_pool_ready : 1'b0;

  // 两个 FSM 与 SRAM A 沿用真实 DUT 连线。
  top_fsm #(.ACC_W(32)) u_top_fsm (
    .clk(core_clk), .rst_n(rst_n),
    .load_sel(load_sel), .load_valid(load_valid_w),
    .load_data(load_data_w), .load_last(load_last_w),
    .load_ready(load_ready_raw),
    .busy(busy), .predict_valid(predict_valid), .predict_class(predict_class),
    .runner_start(runner_start),
    .runner_layer_sel(runner_layer_sel),
    .runner_pass_id(runner_pass_id),
    .runner_is_fc(runner_is_fc),
    .runner_done(runner_done),
    .sram_a_start(top_sram_a_start),
    .sram_a_layer_sel(top_sram_a_layer_sel),
    .sram_a_data_sel(top_sram_a_data_sel),
    .sram_a_done(sram_a_done),
    .preload_wr_valid(preload_wr_valid),
    .preload_wr_data(preload_wr_data),
    .preload_wr_ready(preload_wr_ready),
    .pixel_stream_active(pixel_stream_active),
    .conv_adapter_up_ready(conv_in_adapter_up_ready),
    .conv_frame_rearm(conv_frame_rearm_done),
    .fc_acc0(fc_acc0), .fc_acc1(fc_acc1), .fc_acc2(fc_acc2)
  );

  // --- LayerRunnerFSM ---
  layer_runner_fsm u_runner (
    .clk(core_clk), .rst_n(rst_n),
    .start(runner_start),
    .layer_sel(runner_layer_sel),
    .pass_id(runner_pass_id),
    .is_fc(runner_is_fc),
    .busy(), .done(runner_done),
    .sram_a_start(run_sram_a_start),
    .sram_a_layer_sel(run_sram_a_layer_sel),
    .sram_a_data_sel(run_sram_a_data_sel),
    .sram_a_pass_id(run_sram_a_pass_id),
    .sram_a_done(sram_a_done),
    .sram_b_start(run_sram_b_start),
    .sram_b_layer_sel(run_sram_b_layer_sel),
    .sram_b_data_sel(run_sram_b_data_sel),
    .sram_b_pass_id(run_sram_b_pass_id),
    .sram_b_done(sram_b_done),
    .conv_frame_rearm(conv_frame_rearm_done),
    .fc_done(fc_done)
  );

  // --- SRAM_A (from teammate) ---
  top_sram_A u_sram_a (
    .clk(core_clk), .rst_n(rst_n),
    .layer_sel(sram_a_layer_sel),
    .data_sel(sram_a_data_sel),
    .pass_id(sram_a_pass_id),
    .start(sram_a_start),
    .busy(), .done(sram_a_done),
    .data_ready(sram_a_data_ready),
    .read_data(sram_a_read_data),
    .data_valid(sram_a_data_valid),
    .data_last(sram_a_data_last),
    .pool_ready(sram_a_pool_ready),
    .pool_data(sram_a_pool_data),
    .pool_valid(sram_a_pool_valid)
  );
endmodule
