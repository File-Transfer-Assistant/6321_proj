# Plan B · 控制逻辑与 SRAM A 存储安全验证

**核心结论**　对任意允许的外部反馈，若 L3 在本轮发起 SRAM A DATA 读取，则 L2 的两个 pass 已分别完成 196 次有效写入，覆盖地址 561–952 共 392 个字。

[模块级](../modules/README.md) → [子系统及四组反例](../subsystems/README.md) → [系统断言](../../properties/system/v_system.sva) → [证明结果](safety/jg.log#L1821)

## 范围

[精简顶层](../../rtl/system_top.v) 从 32 位主机接口开始，保留两个真实 FSM、SRAM A 启动延迟、选择器、写端口和完整的 A 控制通路。系统脚本仅读取 proj_v2 的文件。SRAM B 只保留请求及完成接口，卷积、池化和 FC 的反馈可自由变化。完整 CNN 和 SRAM B 内部验证保存在原 project。

| 实验 | 结果 |
|---|---|
| [控制与接口](safety/jg.log#L635) | 81/81 无界证明，含控制子系统 67 条与新增 14 条。第一阶段外部假设为 0 |
| [存储安全](safety/jg.log#L1391) | 62/62 无界证明，仅使用已经证明的 4 项接口条件 |
| [系统覆盖](coverage/jg.log#L294) | 新增的 7 个场景及 14 个前置条件全部可达 |
| [VCS 仿真](simulation.log#L58) | 392 个不同地址均写入一次，L3 两个 pass 各顺序读取 392 个字 |

两阶段合计 143 条不同的断言，已包含复用的模块和子系统性质。每阶段报告中其他阶段的目标显示为 unprocessed。覆盖只选取系统新增的 21 项，继承的覆盖目标在前两层另行检查。

## Assume-Guarantee 推导

1. [第一阶段](../../scripts/system.tcl) 暂时允许 Addr_Gen 的计数输出任意变化。由此扩大访问时长和计数的可能取值，保留真实的启动、选择及完成逻辑。证明 [合法启动、禁止重启、事务保持、读返回保持](safety/jg.log#L1016)，同时证明 [L3 读取前两个末地址写入标志都已置位](safety/jg.log#L1038)。标志在每轮 L1 启动时清零。仅凭末地址标志还不能确认中间所有字都写过。
2. 脚本逐名确认四条断言已通过，恢复真实计数器，开放 A 的外部命令与握手。通过 assume -from_assert 直接复用这 [四条已证明的保证](safety/jg.log#L1809)，避免重复手写假设。[存储检查器](../../properties/sram_A_subsystem/v_sram_A_subsystem.sva) 独立计数，核对实际写引脚、步长、末地址和 done。
3. 两个 pass 的地址为 561 + 2i 和 562 + 2i，i 从 0 到 195，末地址分别为 951、952。两组互不重叠，并集恰好为 561–952。因此第一阶段的两个末次写入标志配合第二阶段的传输证明，可以推出完整的地址覆盖。

[覆盖主机](../../properties/system/cover_host.sv) 只用于覆盖及仿真。它提供一组连续握手和简化的外部反馈。在 [选定轨迹](coverage/jg.log#L703) 中，预测有效和下一轮记录清零分别在深度 2399 和 2402 可达。这些数字不代表完整 CNN 的推理延迟。仿真使用 [392 位写入记录](../../properties/system/tb_system.sv) 逐地址核对同一案例。

JasperGold 将 SRAM 数组黑盒化。结论涵盖地址、控制、握手和访问顺序。未证明数据值、分类精度、SRAM B 内部行为或任意停顿下推理最终完成。

## 复现

从 ee6863/proj_v2 启动。旧 Jasper 报告会移入 reports/history。

```bash
bash scripts/run.sh all         # 所有正式验证和四个对照实验
bash scripts/system_sim.sh      # 单独运行 VCS 仿真
```

快速复跑可把 all 改为 system（系统安全与覆盖）、base（模块、子系统和对照）或 negative（仅对照）。
