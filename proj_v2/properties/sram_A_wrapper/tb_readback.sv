`timescale 1ns/1ps
// Exercise the original, unabstracted SRAM including the wrapper's #1 delays.
module tb_readback;
  reg clk=0, rst_n=0, read_en=0, write_en=0;
  reg [9:0] addr;
  reg [31:0] write_data;
  wire [31:0] read_data;
  wire read_valid;
  sram_A_wrapper dut (.*);
  always #5 clk = !clk;

  function automatic [31:0] pattern(input [9:0] index);
    pattern = 32'h9e3779b9 * (index + 32'd1);
  endfunction

  initial begin
    repeat (2) @(negedge clk);
    rst_n = 1;
    for (int i=0; i<1024; i++) begin
      addr = i;
      write_data = pattern(addr);
      write_en = 1;
      read_en = 0;
      @(negedge clk);
      if (read_valid !== 0) $fatal(1, "Unexpected valid after write %0d",i);
      write_en = 0;
      read_en = 1;
      @(negedge clk);
      if (read_valid !== 1 || read_data !== pattern(addr))
        $fatal(1, "Immediate read failed at %0d",i);
    end
    // A second, reverse sweep detects address aliasing between writes.
    for (int i=1023; i>=0; i--) begin
      addr = i;
      @(negedge clk);
      if (read_valid !== 1 || read_data !== pattern(addr))
        $fatal(1, "Reverse sweep failed at %0d",i);
    end
    $display("PASS: 1024 writes and 2048 readbacks");
    $finish;
  end
endmodule
