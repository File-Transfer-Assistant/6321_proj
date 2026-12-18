# Verification results

The 18 December 2026 run used Cadence JasperGold 2024.06p002 and Synopsys
VCS U-2023.03-SP2-1_Full64. All 13 formal jobs and the directed simulation
completed. The [project README](../README.md) explains how to repeat them.

## System checks

| Experiment | Result |
| --- | --- |
| [Two-stage safety proof](system/safety/jg.log) | 143 distinct assertions proved without a finite bound |
| [System coverage](system/coverage/jg.log) | 21 of 21 selected goals reached |
| [Directed simulation](system/simulation.log) | 196 + 196 L2 writes to 392 distinct addresses, followed by 392 + 392 L3 reads |

Stage 1 proved 81 control and interface assertions, including the four
contracts used in Stage 2. Stage 2 restored the RTL address counter and
proved 62 SRAM A assertions under those contracts. Each stage lists
properties outside its selected set as unprocessed. The four contracts
count once in the total of 143.

The safety result covers the order and addresses of accesses in the reduced
design. JasperGold treats the SRAM array as a black box in the system proof.
The proof does not check stored values or guarantee eventual completion.

### Coverage witnesses

The 21 goals include 14 assertion preconditions and the seven explicit
scenarios below. The depths describe witnesses under the cover host's
stimulus. They do not measure inference latency.

| Scenario | JasperGold depth |
| --- | ---: |
| `c_preload` | 573 |
| `c_l2_pass0` | 858 |
| `c_l2_pass1` | 1114 |
| `c_l3_first` | 1211 |
| `c_l3_last` | 1603 |
| `c_prediction` | 2399 |
| `c_new_round` | 2402 |

### Fig. 8 waveform

In the [VCS trace](system/Fig8_VCS.vcd), the last L2 write accesses word
952 at 11,175 ns. Both write counts reach 196 and `all_written` rises.
The first L3 read accesses word 561 at 12,145 ns with `all_written` high.
The 970 ns interval is specific to this simulation.

## Module and subsystem checks

| JasperGold log | Assertions proved | Covers reached |
| --- | ---: | ---: |
| [Top FSM](modules/top_fsm/jg.log) | 23/23 | 27/27 |
| [Layer runner FSM](modules/layer_runner_fsm/jg.log) | 28/28 | 35/35 |
| [Address generator](modules/addr_gen/jg.log) | 10/10 | 13/13 |
| [SRAM A controller](modules/sram_A_controller/jg.log) | 17/17 | 81/81 |
| [SRAM A wrapper](modules/sram_A_wrapper/jg.log) | 11/11 | 13/13 |
| [Control subsystem](subsystems/control_subsystem/jg.log) | 67/67 | 79/79 |
| [SRAM A subsystem](subsystems/sram_A_subsystem/jg.log) | 62/62 | 129/134 |

Five covers are unreachable in the connected SRAM A subsystem. They check
a one-word transfer, address 1023, a read/write conflict, the conflict
assertion's precondition, and a write immediately followed by a read.
The conflict assertion therefore holds vacuously in this subsystem.
Its precondition is reachable in the isolated wrapper.

## Expected counterexamples

Each negative test removes one contract from the standalone SRAM A
subsystem. JasperGold found a counterexample to the selected assertion
in all four tests.

| Test log | Omitted contract | Failing assertion | Depth |
| --- | --- | --- | ---: |
| [no_legal](subsystems/no_legal/jg.log) | Legal start | `a_valid_length` | 1 |
| [no_serial](subsystems/no_serial/jg.log) | No restart while busy | `a_step` | 3 |
| [no_hold](subsystems/no_hold/jg.log) | Stable command while busy | `a_word_address` | 2 |
| [no_return](subsystems/no_return/jg.log) | Stable command during the final read return | `a_read_completion` | 5 |
