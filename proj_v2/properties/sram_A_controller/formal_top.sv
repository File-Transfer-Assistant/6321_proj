// The DUT is combinational. clk only samples the unconstrained input tuple.
module controller_formal (
  input wire clk, pass_id,
  input wire [2:0] layer_sel,
  input wire [1:0] data_sel
);
  wire [9:0] base_addr, length;
  wire read_mode, write_mode;
  sram_A_controller dut (.*);
endmodule
