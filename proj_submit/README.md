# Compositional Verification of CNN Control and SRAM A Safety

## Project Overview

We use JasperGold to verify the control logic and SRAM A accesses of a reduced CNN accelerator. Before any L3 DATA read, the two L2 passes must each write 196 words and together cover all 392 word addresses from 561 to 952 in the current inference.

The system proof treats the SRAM array as a black box. It checks control signals, access order, and addresses. Stored values and classification accuracy are outside its scope. External inputs can stall indefinitely, so the proof does not guarantee that inference will finish.

## 1. How to Run

The reference run used Linux, Bash, Cadence JasperGold 2024.06p002, and Synopsys VCS U-2023.03-SP2-1_Full64. Each tool requires a license. From the directory containing `proj_submit/`, check that both executables are on your `PATH`.

```bash
cd proj_submit
command -v jg
command -v vcs
```

Run the following commands from `proj_submit/`. The first runs 13 JasperGold jobs, including four expected counterexamples. The second runs a directed VCS simulation through the first valid prediction. The two scripts can run independently.

```bash
bash scripts/run.sh all
bash scripts/system_sim.sh
```

| Optional command | Checks |
| --- | --- |
| `bash scripts/run.sh base` | Five modules, two subsystems, and four negative tests |
| `bash scripts/run.sh negative` | Four negative tests only |
| `bash scripts/run.sh system` | System safety and coverage |

## 2. Verification Results

The submission includes the [system safety log](reports/system/safety/jg.log), [coverage log](reports/system/coverage/jg.log), [simulation log](reports/system/simulation.log), and [Fig. 8 waveform](reports/system/Fig8_VCS.vcd). To check the recorded results or a fresh run, use the following command.

```bash
grep -hE '^(SYSTEM PASS|COVER PASS|PLAN B PASS)' \
  reports/system/safety/jg.log \
  reports/system/coverage/jg.log \
  reports/system/simulation.log
```

The 18 December 2026 reference run produced these three lines.

```text
SYSTEM PASS: 81 control + 62 SRAM A assertions, 4 discharged assumptions
COVER PASS: 21 system scenarios and antecedents
PLAN B PASS: L2 writes=196+196, unique=392, L3 reads=392+392
```

### Module and Subsystem Results

| Module or subsystem log | Assertions proved | Covers reached |
| --- | ---: | ---: |
| [top_fsm](reports/modules/top_fsm/jg.log) | 23/23 | 27/27 |
| [layer_runner_fsm](reports/modules/layer_runner_fsm/jg.log) | 28/28 | 35/35 |
| [addr_gen](reports/modules/addr_gen/jg.log) | 10/10 | 13/13 |
| [sram_A_controller](reports/modules/sram_A_controller/jg.log) | 17/17 | 81/81 |
| [sram_A_wrapper](reports/modules/sram_A_wrapper/jg.log) | 11/11 | 13/13 |
| [control_subsystem](reports/subsystems/control_subsystem/jg.log) | 67/67 | 79/79 |
| [sram_A_subsystem](reports/subsystems/sram_A_subsystem/jg.log) | 62/62 | 129/134 |

Five covers are unreachable in the connected SRAM A subsystem. They target a one-word transfer, address 1023, a read/write conflict, the conflict assertion's precondition, and a write immediately followed by a read. The conflict assertion holds vacuously in this subsystem. Its precondition is reachable in the isolated wrapper.

### System-Level Verification

1. With the address counter abstracted, Stage 1 proved 81 control and interface assertions, including the four SRAM A contracts.
2. Stage 2 restored the RTL counter and reused those contracts as assumptions to prove 62 SRAM A transfer and address assertions.

JasperGold proved 143 distinct assertions without a finite bound. The four contracts count once. Each stage marks properties outside its selected set as `unprocessed`. The separate coverage run reached seven explicit scenarios and 14 assertion preconditions.

The VCS testbench uses a 392-bit bitmap to track writes on one execution. In Fig. 8, the last L2 write accesses word 952 at 11,175 ns and sets `all_written`. The first L3 read accesses word 561 at 12,145 ns. These times apply to the recorded simulation.

## 3. Negative Tests

Each negative test removes one interface assumption from the standalone SRAM A subsystem. A counterexample (`cex`) for the selected assertion is the expected outcome.

| Test log | Removed assumption | Failing assertion | CEX depth |
| --- | --- | --- | --- |
| [no_legal](reports/subsystems/no_legal/jg.log) | Legal start command | `a_valid_length` | 1 |
| [no_serial](reports/subsystems/no_serial/jg.log) | No restart while busy | `a_step` | 3 |
| [no_hold](reports/subsystems/no_hold/jg.log) | Stable command while busy | `a_word_address` | 2 |
| [no_return](reports/subsystems/no_return/jg.log) | Stable command during final read return | `a_read_completion` | 5 |

## 4. Project Structure

- `rtl/` contains both FSMs, the SRAM A path, and the reduced `system_top`.
- `properties/` contains the assertions, bindings, and verification harnesses. The shared stimulus and simulation testbench are in `properties/system/`.
- `scripts/` contains the Bash and JasperGold Tcl scripts.
- `reports/` contains the reference logs and VCS waveform.

## 5. Where to Find the Logs

Each JasperGold job has a `jg.log` and a `console.log` under `reports/modules/`, `reports/subsystems/`, or `reports/system/`. Before rerunning a job, the script moves its previous directory to `reports/history/`.

VCS builds each run in a new `reports/system/sim.*` directory. After a passing run, the script replaces `reports/system/simulation.log` and `reports/system/Fig8_VCS.vcd` with the latest outputs.

## 6. Troubleshooting

If JasperGold exits early, check the terminal output and the job's `.console` file, such as `reports/system/safety.console`. If VCS fails, check `simulation.log` in the newest `sim.*` directory. The copy in `reports/system/` may still describe an earlier passing run.
