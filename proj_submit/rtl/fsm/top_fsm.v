// Write CFG and WT to SRAM A before accepting an image.
// Each image runs L1, both L2 passes, both L3 passes, then FC and argmax.

module top_fsm #(
  parameter integer ACC_W = 32   // FC accumulator width
) (
  input  wire        clk,
  input  wire        rst_n,

  input  wire        load_sel,       // 0 for model words, 1 for pixels
  input  wire        load_valid,
  input  wire [31:0] load_data,
  input  wire        load_last,
  output wire        load_ready,

  output wire        busy,
  output reg         predict_valid,
  output reg  [1:0]  predict_class,  // 00 paper, 01 rock, 10 scissors

  // Issue one task per start pulse.
  output reg         runner_start,
  output reg  [1:0]  runner_layer_sel,
  output reg         runner_pass_id,
  output reg         runner_is_fc,
  input  wire        runner_done,

  // The top FSM owns SRAM A during preload. The runner takes over for inference.
  output reg         sram_a_start,
  output reg  [2:0]  sram_a_layer_sel,
  output reg  [1:0]  sram_a_data_sel,   // 0 for CFG, 1 for WT
  input  wire        sram_a_done,

  output wire        preload_wr_valid,
  output wire [31:0] preload_wr_data,
  input  wire        preload_wr_ready,  // SRAM A write backpressure

  // L1 takes pixels directly from the host.
  output reg         pixel_stream_active,
  input  wire        conv_adapter_up_ready, // From the convolution input adapter
  input  wire        conv_frame_rearm,      // End of frame

  input  wire signed [ACC_W-1:0] fc_acc0,
  input  wire signed [ACC_W-1:0] fc_acc1,
  input  wire signed [ACC_W-1:0] fc_acc2
);

  localparam [3:0] ST_IDLE      = 4'd0,
                   ST_PL_CFG   = 4'd1,
                   ST_PL_CFG_W = 4'd2,
                   ST_PL_WT    = 4'd3,
                   ST_PL_WT_W  = 4'd4,
                   ST_READY    = 4'd5,
                   ST_L1       = 4'd6,
                   ST_L2_P0    = 4'd7,
                   ST_L2_P1    = 4'd8,
                   ST_L3_P0    = 4'd9,
                   ST_L3_P1    = 4'd10,
                   ST_FC       = 4'd11,
                   ST_ARGMAX   = 4'd12;

  // Layer zero selects the preload address range.
  localparam [2:0] LSEL_LAYER0 = 3'b000;
  localparam [1:0] SEL_CFG  = 2'd0,
                   SEL_WT   = 2'd1,
                   SEL_DATA = 2'd2;

  reg [3:0] state;
  reg       preload_active;
  reg       load_last_seen;
  reg       model_loaded;      // Cleared on reset or model reload
  reg       preload_sram_done;
  reg       runner_started;    // Blocks a second start while waiting for done

  // Only the selected destination can acknowledge a host word.
  assign preload_wr_valid = preload_active && load_valid;
  assign preload_wr_data  = load_data;
  assign load_ready       = (preload_active      && preload_wr_ready)
                          | (pixel_stream_active && conv_adapter_up_ready);

  assign busy = (state != ST_IDLE) && (state != ST_READY);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state               <= ST_IDLE;
      predict_valid       <= 1'b0;
      predict_class       <= 2'b00;
      runner_start        <= 1'b0;
      runner_layer_sel    <= 2'b00;
      runner_pass_id      <= 1'b0;
      runner_is_fc        <= 1'b0;
      sram_a_start        <= 1'b0;
      sram_a_layer_sel    <= 3'd0;
      sram_a_data_sel     <= 2'b00;
      preload_active      <= 1'b0;
      load_last_seen      <= 1'b0;
      model_loaded        <= 1'b0;
      preload_sram_done   <= 1'b0;
      runner_started      <= 1'b0;
      pixel_stream_active <= 1'b0;
    end else begin
      sram_a_start  <= 1'b0;
      runner_start  <= 1'b0;
      predict_valid <= 1'b0;

      // The host and SRAM can finish on different cycles. Remember both events.
      if (preload_active && load_valid && load_last)
        load_last_seen <= 1'b1;
      if (preload_active && sram_a_done)
        preload_sram_done <= 1'b1;

      case (state)
        ST_IDLE: begin
          preload_active <= 1'b0;
          if (load_valid && load_sel == 1'b0) begin
            state <= ST_PL_CFG;
          end
        end

        // Each segment gets a separate SRAM A transaction.
        ST_PL_CFG: begin
          sram_a_start      <= 1'b1;
          sram_a_layer_sel  <= LSEL_LAYER0;
          sram_a_data_sel   <= SEL_CFG;
          preload_active    <= 1'b1;
          load_last_seen    <= 1'b0;
          preload_sram_done <= 1'b0;
          state             <= ST_PL_CFG_W;
        end

        ST_PL_CFG_W: begin
          if (load_last_seen && (sram_a_done || preload_sram_done)) begin
            preload_active <= 1'b0;
            load_last_seen <= 1'b0;
            state          <= ST_PL_WT;
          end
        end

        ST_PL_WT: begin
          sram_a_start      <= 1'b1;
          sram_a_layer_sel  <= LSEL_LAYER0;
          sram_a_data_sel   <= SEL_WT;
          preload_active    <= 1'b1;
          load_last_seen    <= 1'b0;
          preload_sram_done <= 1'b0;
          state             <= ST_PL_WT_W;
        end

        ST_PL_WT_W: begin
          if (load_last_seen && (sram_a_done || preload_sram_done)) begin
            preload_active <= 1'b0;
            load_last_seen <= 1'b0;
            model_loaded   <= 1'b1;
            state          <= ST_READY;
          end
        end

        ST_READY: begin
          preload_active <= 1'b0;
          if (load_valid && load_sel == 1'b1 && model_loaded) begin
            state <= ST_L1;
          end else if (load_valid && load_sel == 1'b0) begin
            model_loaded <= 1'b0;
            state        <= ST_PL_CFG;
          end
        end

        // Keep the command stable until the runner finishes this task.
        ST_L1: begin
          if (!runner_started) begin
            runner_start        <= 1'b1;
            runner_started      <= 1'b1;
            runner_layer_sel    <= 2'b00;
            runner_pass_id      <= 1'b0;
            runner_is_fc        <= 1'b0;
            pixel_stream_active <= 1'b1;
          end
          if (runner_done) begin
            state               <= ST_L2_P0;
            runner_started      <= 1'b0;
            pixel_stream_active <= 1'b0;
          end
        end

        ST_L2_P0: begin
          if (!runner_started) begin
            runner_start     <= 1'b1;
            runner_started   <= 1'b1;
            runner_layer_sel <= 2'b01;
            runner_pass_id   <= 1'b0;
            runner_is_fc     <= 1'b0;
          end
          if (runner_done) begin
            state          <= ST_L2_P1;
            runner_started <= 1'b0;
          end
        end

        ST_L2_P1: begin
          if (!runner_started) begin
            runner_start     <= 1'b1;
            runner_started   <= 1'b1;
            runner_layer_sel <= 2'b01;
            runner_pass_id   <= 1'b1;
            runner_is_fc     <= 1'b0;
          end
          if (runner_done) begin
            state          <= ST_L3_P0;
            runner_started <= 1'b0;
          end
        end

        ST_L3_P0: begin
          if (!runner_started) begin
            runner_start     <= 1'b1;
            runner_started   <= 1'b1;
            runner_layer_sel <= 2'b10;
            runner_pass_id   <= 1'b0;
            runner_is_fc     <= 1'b0;
          end
          if (runner_done) begin
            state          <= ST_L3_P1;
            runner_started <= 1'b0;
          end
        end

        ST_L3_P1: begin
          if (!runner_started) begin
            runner_start     <= 1'b1;
            runner_started   <= 1'b1;
            runner_layer_sel <= 2'b10;
            runner_pass_id   <= 1'b1;
            runner_is_fc     <= 1'b0;
          end
          if (runner_done) begin
            state          <= ST_FC;
            runner_started <= 1'b0;
          end
        end

        ST_FC: begin
          if (!runner_started) begin
            runner_start     <= 1'b1;
            runner_started   <= 1'b1;
            runner_layer_sel <= 2'b00;
            runner_pass_id   <= 1'b0;
            runner_is_fc     <= 1'b1;
          end
          if (runner_done) begin
            state          <= ST_ARGMAX;
            runner_started <= 1'b0;
          end
        end

        ST_ARGMAX: begin
          // For equal scores, the lowest class index wins.
          if ($signed(fc_acc0) >= $signed(fc_acc1) &&
              $signed(fc_acc0) >= $signed(fc_acc2))
            predict_class <= 2'b00;  // paper
          else if ($signed(fc_acc1) >= $signed(fc_acc2))
            predict_class <= 2'b01;  // rock
          else
            predict_class <= 2'b10;  // scissors

          predict_valid <= 1'b1;
          state         <= ST_READY;
        end

        default: begin
          // An invalid state forces a fresh preload.
          state          <= ST_IDLE;
          model_loaded   <= 1'b0;
          runner_started <= 1'b0;
        end
      endcase
    end
  end
endmodule
