module sram_A_controller #(
  parameter ADDR_WIDTH = 10
) (
  input [2:0] layer_sel,
  input [1:0] data_sel,
  input       pass_id,

  output reg [ADDR_WIDTH-1:0] base_addr,
  output reg [ADDR_WIDTH-1:0] length,
  output reg                  read_mode,
  output reg                  write_mode
);

  localparam [2:0] LAYER_PRELOAD = 3'd0;
  localparam [2:0] LAYER_L1      = 3'd1;
  localparam [2:0] LAYER_L2      = 3'd2;
  localparam [2:0] LAYER_L3      = 3'd3;
  localparam [2:0] LAYER_FC      = 3'd4;

  localparam [1:0] SEL_CFG       = 2'd0;
  localparam [1:0] SEL_WT        = 2'd1;
  localparam [1:0] SEL_DATA      = 2'd2;

  // Word addresses 0-47 hold CFG, 48-560 hold weights, and 561-952 hold L2 outputs.
  localparam [ADDR_WIDTH-1:0] PRELOAD_CFG_BASE  = 10'h000;
  localparam [ADDR_WIDTH-1:0] PRELOAD_CFG_LEN   = 10'd48;
  localparam [ADDR_WIDTH-1:0] PRELOAD_WT_BASE   = 10'h030;
  localparam [ADDR_WIDTH-1:0] PRELOAD_WT_LEN    = 10'd513;

  // Only CFG and WT have preload commands.
  localparam [ADDR_WIDTH-1:0] PRELOAD_DATA_BASE = 10'h231;
  localparam [ADDR_WIDTH-1:0] PRELOAD_DATA_LEN  = 10'd0;

  localparam [ADDR_WIDTH-1:0] L1_CFG_BASE       = 10'h000;
  localparam [ADDR_WIDTH-1:0] L1_CFG_LEN        = 10'd9;
  localparam [ADDR_WIDTH-1:0] L1_WT_BASE        = 10'h030;
  localparam [ADDR_WIDTH-1:0] L1_WT_LEN         = 10'd9;

  // L1 receives image data directly from the host.
  localparam [ADDR_WIDTH-1:0] L1_DATA_BASE      = 10'h231;
  localparam [ADDR_WIDTH-1:0] L1_DATA_LEN       = 10'd0;

  localparam [ADDR_WIDTH-1:0] L2_PASS0_CFG_BASE = 10'h009;
  localparam [ADDR_WIDTH-1:0] L2_PASS0_CFG_LEN  = 10'd9;
  localparam [ADDR_WIDTH-1:0] L2_PASS1_CFG_BASE = 10'h012;
  localparam [ADDR_WIDTH-1:0] L2_PASS1_CFG_LEN  = 10'd9;
  localparam [ADDR_WIDTH-1:0] L2_PASS0_WT_BASE  = 10'h039;
  localparam [ADDR_WIDTH-1:0] L2_PASS0_WT_LEN   = 10'd36;
  localparam [ADDR_WIDTH-1:0] L2_PASS1_WT_BASE  = 10'h05D;
  localparam [ADDR_WIDTH-1:0] L2_PASS1_WT_LEN   = 10'd36;
  localparam [ADDR_WIDTH-1:0] L2_PASS0_OUT_BASE = 10'h231;
  localparam [ADDR_WIDTH-1:0] L2_PASS0_OUT_LEN  = 10'd196;

  // Both passes use base 561. top_sram_A adds the pass bit to the offset.
  localparam [ADDR_WIDTH-1:0] L2_PASS1_OUT_BASE = 10'h231;
  localparam [ADDR_WIDTH-1:0] L2_PASS1_OUT_LEN  = 10'd196;

  localparam [ADDR_WIDTH-1:0] L3_PASS0_CFG_BASE = 10'h01B;
  localparam [ADDR_WIDTH-1:0] L3_PASS0_CFG_LEN  = 10'd9;
  localparam [ADDR_WIDTH-1:0] L3_PASS1_CFG_BASE = 10'h024;
  localparam [ADDR_WIDTH-1:0] L3_PASS1_CFG_LEN  = 10'd9;
  localparam [ADDR_WIDTH-1:0] L3_PASS0_WT_BASE  = 10'h081;
  localparam [ADDR_WIDTH-1:0] L3_PASS0_WT_LEN   = 10'd72;
  localparam [ADDR_WIDTH-1:0] L3_PASS1_WT_BASE  = 10'h0C9;
  localparam [ADDR_WIDTH-1:0] L3_PASS1_WT_LEN   = 10'd72;
  localparam [ADDR_WIDTH-1:0] L3_DATA_BASE      = 10'h231;
  localparam [ADDR_WIDTH-1:0] L3_DATA_LEN       = 10'd392;

  localparam [ADDR_WIDTH-1:0] FC_CFG_BASE       = 10'h02D;
  localparam [ADDR_WIDTH-1:0] FC_CFG_LEN        = 10'd3;
  localparam [ADDR_WIDTH-1:0] FC_WT_BASE        = 10'h111;
  localparam [ADDR_WIDTH-1:0] FC_WT_LEN         = 10'd288;

  // An unsupported command leaves both modes low and the length at zero.
  always @(*) begin
    base_addr  = {ADDR_WIDTH{1'b0}};
    length     = {ADDR_WIDTH{1'b0}};
    read_mode  = 1'b0;
    write_mode = 1'b0;

    case (layer_sel)
      LAYER_PRELOAD: begin
        write_mode = 1'b1;
        case (data_sel)
          SEL_CFG: begin
            base_addr = PRELOAD_CFG_BASE;
            length    = PRELOAD_CFG_LEN;
          end
          SEL_WT: begin
            base_addr = PRELOAD_WT_BASE;
            length    = PRELOAD_WT_LEN;
          end
          SEL_DATA: begin
            write_mode = 1'b0;
          end
          default: begin
            write_mode = 1'b0;
          end
        endcase
      end

      LAYER_L1: begin
        read_mode = 1'b1;
        case (data_sel)
          SEL_CFG: begin
            base_addr = L1_CFG_BASE;
            length    = L1_CFG_LEN;
          end
          SEL_WT: begin
            base_addr = L1_WT_BASE;
            length    = L1_WT_LEN;
          end
          SEL_DATA: begin
            read_mode = 1'b0;
          end
          default: begin
            read_mode = 1'b0;
          end
        endcase
      end

      LAYER_L2: begin
        case (data_sel)
          SEL_CFG: begin
            read_mode = 1'b1;
            base_addr = pass_id ? L2_PASS1_CFG_BASE : L2_PASS0_CFG_BASE;
            length    = pass_id ? L2_PASS1_CFG_LEN  : L2_PASS0_CFG_LEN;
          end
          SEL_WT: begin
            read_mode = 1'b1;
            base_addr = pass_id ? L2_PASS1_WT_BASE : L2_PASS0_WT_BASE;
            length    = pass_id ? L2_PASS1_WT_LEN  : L2_PASS0_WT_LEN;
          end
          SEL_DATA: begin
            write_mode = 1'b1;
            base_addr  = pass_id ? L2_PASS1_OUT_BASE : L2_PASS0_OUT_BASE;
            length     = pass_id ? L2_PASS1_OUT_LEN  : L2_PASS0_OUT_LEN;
          end
          default: begin end
        endcase
      end

      LAYER_L3: begin
        read_mode = 1'b1;
        case (data_sel)
          SEL_CFG: begin
            base_addr = pass_id ? L3_PASS1_CFG_BASE : L3_PASS0_CFG_BASE;
            length    = pass_id ? L3_PASS1_CFG_LEN  : L3_PASS0_CFG_LEN;
          end
          SEL_WT: begin
            base_addr = pass_id ? L3_PASS1_WT_BASE : L3_PASS0_WT_BASE;
            length    = pass_id ? L3_PASS1_WT_LEN  : L3_PASS0_WT_LEN;
          end
          SEL_DATA: begin
            base_addr = L3_DATA_BASE;
            length    = L3_DATA_LEN;
          end
          default: begin
            read_mode = 1'b0;
          end
        endcase
      end

      LAYER_FC: begin
        case (data_sel)
          SEL_CFG: begin
            read_mode = 1'b1;
            base_addr = FC_CFG_BASE;
            length    = FC_CFG_LEN;
          end
          SEL_WT: begin
            read_mode = 1'b1;
            base_addr = FC_WT_BASE;
            length    = FC_WT_LEN;
          end
          default: begin end
        endcase
      end

      default: begin end
    endcase
  end
endmodule
