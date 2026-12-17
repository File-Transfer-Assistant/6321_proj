# E6863 JasperGold 项目

以 ../jasper_tutorial/FPV/FPV_verilog_sva_example.tcl 和其中引用的 Verilog/SVA 示例为模板。

- `rtl/` 存放本项目编译的设计源码和 SRAM 行为模型。
- `properties/<验证目标>/` 存放 SVA checker 和独立的 `bindings.sva`。在 checker 内给 assume、assert、cover 分别命名。
- `scripts/` 存放从 `project/` 启动的 JasperGold Tcl。分别加载 Verilog 和 SVA，再展开顶层、设置时钟和复位、查看设计信息、执行证明和输出报告。
- `reports/` 存放 JasperGold 工程、日志和实验报告。项目运行产生的文件都放在 `project/` 下。
