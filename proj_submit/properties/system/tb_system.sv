`timescale 1ns/1ps

module tb_system;
  bit clk, rst_n;
  cover_host h (.core_clk(clk), .rst_n(rst_n));

  always #5 clk = !clk;

  initial begin
    repeat (4) @(negedge clk);
    rst_n = 1;
    repeat (10000) @(posedge clk);
    $fatal(1, "No prediction before timeout");
  end

  // Sample DATA transfers at the SRAM pins. WEN is low for a write.
  wire [9:0] addr = h.dut.u_sram_a.u_sram_A_wrapper.addr_delayed;
  wire access  = !h.dut.u_sram_a.u_sram_A_wrapper.CEN && h.dut.sram_a_data_sel == 2;
  wire is_read = h.dut.u_sram_a.u_sram_A_wrapper.WEN;
  wire pass_id = h.dut.sram_a_pass_id;

  // Bit 0 corresponds to word 561. Both L2 passes fill the same bitmap.
  bit [391:0] written;
  int writes[0:1], reads[0:1];

  // Expose the per-pass counters and bitmap status in the VCD for Fig. 8.
  wire [2:0]  sram_a_layer_sel = h.dut.sram_a_layer_sel;
  wire [1:0]  sram_a_data_sel  = h.dut.sram_a_data_sel;
  wire [31:0] writes_0         = writes[0];
  wire [31:0] writes_1         = writes[1];
  wire [31:0] reads_0          = reads[0];
  wire [31:0] reads_1          = reads[1];
  wire        all_written      = &written;
  wire        predict_valid    = h.dut.predict_valid;

  initial begin
    $dumpfile("Fig8_VCS.vcd");
    $dumpvars(1, tb_system);
  end

  always @(posedge clk)
    if (rst_n) begin
      if (access) begin
        if ($isunknown({addr, is_read, pass_id}) || addr < 561 || addr > 952)
          $fatal(1, "Invalid DATA address");

        if (!is_read) begin
          if (h.dut.sram_a_layer_sel != 2 || written[addr - 561] ||
              addr != 561 + 2 * writes[pass_id] + pass_id)
            $fatal(1, "Unexpected L2 write at %0d", addr);
          written[addr - 561] = 1;
          writes[pass_id]++;
        end else begin
          if (h.dut.sram_a_layer_sel != 3 || !(&written) || addr != 561 + reads[pass_id])
            $fatal(1, "Early or incorrect L3 read at %0d", addr);
          reads[pass_id]++;
        end
      end

      if (h.dut.predict_valid) begin
        if (!(&written) || writes[0] != 196 || writes[1] != 196 ||
            reads[0] != 392 || reads[1] != 392)
          $fatal(1, "Incomplete transfer");
        $display("PLAN B PASS: L2 writes=%0d+%0d, unique=%0d, L3 reads=%0d+%0d",
                 writes[0], writes[1], $countones(written), reads[0], reads[1]);
        $finish;
      end
    end
endmodule
