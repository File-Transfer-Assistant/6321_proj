# Plan B · 子系统与对照实验

| 子系统 | 已消除的模块假设 | 仍有假设 | 断言通过 | 覆盖可达 |
|---|---|---:|---:|---:|
| [控制](control_subsystem/jg.log) | Runner 的 done 对应 Top 的待完成任务 | 0 | 67/67 | 79/79 |
| [SRAM A](sram_A_subsystem/jg.log) | Addr_Gen 的有效长度非零 | 4 | 62/62 | 129/134 |

控制侧比较 Top 发出与 Runner 接受的任务记录。SRAM A 侧通过独立计数比较命令和实际引脚访问。其 5 个不可达项目为单字事务、地址 1023、读写冲突及其断言前置条件、连续两拍写转读。冲突前置条件在 [Wrapper 独立验证](../modules/sram_A_wrapper/jg.log) 中可达。

## 每次只撤掉一项 SRAM A 假设

| 撤掉的条件 | 目标断言及反例 | 深度 |
|---|---|---:|
| 启动命令合法 | [a_valid_length](no_legal/jg.log) | 1 |
| busy 时不重启 | [a_step](no_serial/jg.log) | 3 |
| 事务期间命令保持 | [a_word_address](no_hold/jg.log) | 2 |
| 最后一个读数据返回时命令保持 | [a_read_completion](no_return/jg.log) | 5 |

四组反例均已在 proj_v2 复现。这里只检查各自的目标断言。删除相应条件会允许破坏保证的输入，尚未说明当前约束是最弱条件。[系统证明](../system/README.md) 检查真实控制连线能否满足这四个条件。
