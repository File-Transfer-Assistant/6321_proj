// Projection of sram_behav.v for same-word write/read pairs only.
// On write, the selected word becomes D. Until another write, reading that
// address must return D. Other reads are outside the checked observation
// window; this model must not be used for arbitrary memory contents.
module sram_A (
  input wire CLK, CEN, WEN, RETN,
  input wire [2:0] EMA,
  input wire [9:0] A,
  input wire [31:0] D,
  output reg [31:0] Q
);
  reg [9:0] tag;
  reg [31:0] value;
  always @(posedge CLK) begin
    if (!CEN && !WEN) begin
      tag <= A;
      value <= D;
    end
    if (!CEN && WEN)
      Q <= (A == tag) ? value : 32'bx;
  end
endmodule
