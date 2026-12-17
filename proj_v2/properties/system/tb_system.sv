`timescale 1ns/1ps
// 复用覆盖主机，仅在仿真中用 392 位位图逐地址检查 L2 写入及 L3 读取。
module tb_system;
  bit clk, rst_n;
  cover_host h(.core_clk(clk), .rst_n(rst_n));
  always #5 clk = !clk;
  initial begin
    repeat (4) @(negedge clk);
    rst_n = 1;
    repeat (10000) @(posedge clk);
    $fatal(1,"No prediction before timeout");
  end

  wire [9:0] addr = h.dut.u_sram_a.u_sram_A_wrapper.addr_delayed;
  wire access = !h.dut.u_sram_a.u_sram_A_wrapper.CEN && h.dut.sram_a_data_sel==2;
  wire is_read = h.dut.u_sram_a.u_sram_A_wrapper.WEN;
  wire pass_id = h.dut.sram_a_pass_id;
  bit [391:0] written;
  int writes[0:1], reads[0:1];
  always @(posedge clk) if (rst_n) begin
    if (access) begin
      if ($isunknown({addr,is_read,pass_id}) || addr<561 || addr>952) $fatal(1,"Invalid DATA address");
      if (!is_read) begin
        if (h.dut.sram_a_layer_sel!=2 || written[addr-561] || addr!=561+2*writes[pass_id]+pass_id)
          $fatal(1,"Unexpected L2 write at %0d",addr);
        written[addr-561]=1;
        writes[pass_id]++;
      end else begin
        if (h.dut.sram_a_layer_sel!=3 || !(&written) || addr!=561+reads[pass_id])
          $fatal(1,"Early or incorrect L3 read at %0d",addr);
        reads[pass_id]++;
      end
    end
    if (h.dut.predict_valid) begin
      if (!(&written) || writes[0]!=196 || writes[1]!=196 || reads[0]!=392 || reads[1]!=392)
        $fatal(1,"Incomplete transfer");
      $display("PLAN B PASS: L2 writes=%0d+%0d, unique=%0d, L3 reads=%0d+%0d",writes[0],writes[1],$countones(written),reads[0],reads[1]);
      $finish;
    end
  end
endmodule
