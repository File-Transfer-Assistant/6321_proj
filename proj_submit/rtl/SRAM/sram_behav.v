// Synchronous 1024 x 32 SRAM A model.
// Adapted from ee6350/Lic-lab/input/TB/sram_behav.v.

`timescale 1ns/1ps

module sram_A (
  input         CLK,
  input         CEN,   // chip enable, active low
  input         WEN,   // write enable, active low
  input  [9:0]  A,
  input  [31:0] D,
  input  [2:0]  EMA,
  input         RETN,
  output reg [31:0] Q
);
  reg [31:0] mem [0:1023];

  always @(posedge CLK) begin
    if (!CEN) begin
      if (!WEN)
        mem[A] <= D;
      else
        Q <= mem[A];
    end
  end
endmodule
