// Run one layer or pass. FC streams its weights instead of loading them up front.

module layer_runner_fsm (
  input  wire        clk,
  input  wire        rst_n,

  input  wire        start,
  input  wire [1:0]  layer_sel,      // 00 for L1, 01 for L2, 10 for L3
  input  wire        pass_id,
  input  wire        is_fc,
  output wire        busy,
  output reg         done,

  output reg         sram_a_start,
  output reg  [2:0]  sram_a_layer_sel,
  output reg  [1:0]  sram_a_data_sel,    // 0 for CFG, 1 for WT, 2 for DATA
  output reg         sram_a_pass_id,
  input  wire        sram_a_done,

  output reg         sram_b_start,
  output reg  [2:0]  sram_b_layer_sel,
  output reg  [1:0]  sram_b_data_sel,
  output reg         sram_b_pass_id,
  input  wire        sram_b_done,

  input  wire        conv_frame_rearm,
  input  wire        fc_done
);

  localparam [2:0] ST_IDLE      = 3'd0,
                   ST_LOAD_CFG  = 3'd1,
                   ST_WAIT_CFG  = 3'd2,
                   ST_LOAD_WT   = 3'd3,
                   ST_WAIT_WT   = 3'd4,
                   ST_STREAM    = 3'd5,
                   ST_WAIT_DONE = 3'd6,
                   ST_DONE      = 3'd7;

  localparam [1:0] SEL_CFG  = 2'd0,
                   SEL_WT   = 2'd1,
                   SEL_DATA = 2'd2;

  localparam [2:0] LSEL_L1 = 3'd1,
                   LSEL_L2 = 3'd2,
                   LSEL_L3 = 3'd3,
                   LSEL_FC = 3'd4;

  reg [2:0] state;

  // The runner uses the live command. The top FSM holds it until done.
  function [2:0] to_lsel;
    input [1:0] ls;
    input       fc;
    begin
      if (fc) to_lsel = LSEL_FC;
      else case (ls)
        2'b00:   to_lsel = LSEL_L1;
        2'b01:   to_lsel = LSEL_L2;
        2'b10:   to_lsel = LSEL_L3;
        default: to_lsel = LSEL_L1;
      endcase
    end
  endfunction

  // The two SRAMs and the convolution engine can finish on different cycles.
  reg sram_a_done_seen, sram_b_done_seen;
  reg frame_rearm_seen;

  assign busy = (state != ST_IDLE);

  always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      state            <= ST_IDLE;
      done             <= 1'b0;
      sram_a_start     <= 1'b0;
      sram_a_layer_sel <= 3'd0;
      sram_a_data_sel  <= 2'd0;
      sram_a_pass_id   <= 1'b0;
      sram_b_start     <= 1'b0;
      sram_b_layer_sel <= 3'd0;
      sram_b_data_sel  <= 2'd0;
      sram_b_pass_id   <= 1'b0;
      sram_a_done_seen <= 1'b0;
      sram_b_done_seen <= 1'b0;
      frame_rearm_seen <= 1'b0;
    end else begin
      sram_a_start <= 1'b0;
      sram_b_start <= 1'b0;
      done         <= 1'b0;

      case (state)
        ST_IDLE: begin
          if (start) begin
            state <= ST_LOAD_CFG;
          end
        end

        ST_LOAD_CFG: begin
          sram_a_start     <= 1'b1;
          sram_a_layer_sel <= to_lsel(layer_sel, is_fc);
          sram_a_data_sel  <= SEL_CFG;
          sram_a_pass_id   <= pass_id;
          state            <= ST_WAIT_CFG;
        end

        ST_WAIT_CFG: begin
          if (sram_a_done) begin
            if (is_fc)
              state <= ST_STREAM;
            else
              state <= ST_LOAD_WT;
          end
        end

        ST_LOAD_WT: begin
          sram_a_start     <= 1'b1;
          sram_a_layer_sel <= to_lsel(layer_sel, 1'b0);
          sram_a_data_sel  <= SEL_WT;
          sram_a_pass_id   <= pass_id;
          state            <= ST_WAIT_WT;
        end

        ST_WAIT_WT: begin
          if (sram_a_done)
            state <= ST_STREAM;
        end

        ST_STREAM: begin
          sram_a_done_seen <= 1'b0;
          sram_b_done_seen <= 1'b0;
          frame_rearm_seen <= 1'b0;

          if (is_fc) begin
            // FC reads weights from A and packed activations from B.
            sram_a_start     <= 1'b1;
            sram_a_layer_sel <= LSEL_FC;
            sram_a_data_sel  <= SEL_WT;
            sram_a_pass_id   <= 1'b0;

            sram_b_start     <= 1'b1;
            sram_b_layer_sel <= LSEL_FC;
            sram_b_data_sel  <= SEL_DATA;
            sram_b_pass_id   <= 1'b0;
          end else begin
            // L1 receives pixels from the host. L2 writes to A and L3 reads them back.
            if (layer_sel != 2'b00) begin
              sram_a_start     <= 1'b1;
              sram_a_layer_sel <= to_lsel(layer_sel, 1'b0);
              sram_a_data_sel  <= SEL_DATA;
              sram_a_pass_id   <= pass_id;
            end

            sram_b_start     <= 1'b1;
            sram_b_layer_sel <= to_lsel(layer_sel, 1'b0);
            sram_b_data_sel  <= SEL_DATA;
            sram_b_pass_id   <= pass_id;
          end

          state <= ST_WAIT_DONE;
        end

        ST_WAIT_DONE: begin
          if (sram_a_done)      sram_a_done_seen <= 1'b1;
          if (sram_b_done)      sram_b_done_seen <= 1'b1;
          if (conv_frame_rearm) frame_rearm_seen <= 1'b1;

          // Count a response arriving on this cycle as well as any earlier pulse.
          if (is_fc) begin
            if (fc_done &&
                (sram_a_done_seen || sram_a_done) &&
                (sram_b_done_seen || sram_b_done))
              state <= ST_DONE;
          end else if (layer_sel == 2'b00) begin
            // L1 only needs the write to B and the end of the frame.
            if ((sram_b_done_seen || sram_b_done) &&
                (frame_rearm_seen || conv_frame_rearm))
              state <= ST_DONE;
          end else begin
            if ((sram_a_done_seen || sram_a_done) &&
                (sram_b_done_seen || sram_b_done) &&
                (frame_rearm_seen || conv_frame_rearm))
              state <= ST_DONE;
          end
        end

        ST_DONE: begin
          done  <= 1'b1;
          state <= ST_IDLE;
        end

        default: state <= ST_IDLE;
      endcase
    end
  end
endmodule
