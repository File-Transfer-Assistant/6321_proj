# Plan B · 独立模块验证

五个模块在 proj_v2 内独立运行 JasperGold，89 条断言全部无界证明。覆盖数量包含工具生成的前置条件。

| 模块及日志 | 接口假设 | 断言通过 | 覆盖可达 |
|---|---|---:|---:|
| [Top FSM](top_fsm/jg.log) | done 对应未完成的请求 | 23/23 | 27/27 |
| [Runner FSM](layer_runner_fsm/jg.log) | 无 | 28/28 | 35/35 |
| [Addr_Gen](addr_gen/jg.log) | 启动或运行时 length 大于 0 | 10/10 | 13/13 |
| [SRAM A Controller](sram_A_controller/jg.log) | 无 | 17/17 | 81/81 |
| [SRAM A Wrapper](sram_A_wrapper/jg.log) | 无 | 11/11 | 13/13 |

[子系统验证](../subsystems/README.md) 将上述两项模块假设转换为断言。Wrapper 的独立检查包括控制引脚、写数据传递和读有效时序，未对存储内容进行全地址形式证明。
