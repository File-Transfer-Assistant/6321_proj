# Compositional Verification of CNN Control and SRAM A Safety

## Project Overview

In this project, we use JasperGold to verify the control logic and SRAM A accesses of a reduced CNN accelerator.

We check whether L3 can read data before L2 finishes writing its outputs. Each L2 pass writes 196 words. Together, the two passes must cover all 392 word addresses from 561 to 952 in the current inference before any L3 DATA read occurs.

We mainly focus on memory access order, address correctness, and control signals. The actual data values and CNN classification accuracy are not covered in this project.

## 1. How to Run

Environment:

- Linux with Bash
- Cadence JasperGold 2024.06p002
- Synopsys VCS U-2023.03-SP2-1_Full64
- Available EDA tool licenses

First, enter the project directory and check whether JasperGold and VCS are available.

```bash
cd proj_submit
command -v jg
command -v vcs
```

Make sure both commands return the corresponding executable paths.

To run all formal verification tests:

```bash
bash scripts/run.sh all
```

To run the VCS simulation:

```bash
bash scripts/system_sim.sh
```

These two scripts can be run independently. The formal verification script runs 13 JasperGold jobs in batch mode. The simulation stops after the first valid prediction.

All the required RTL files, properties, and test inputs are included in the project directory.

### Other Run Options

If you only want to run part of the experiments, use the following commands.

```bash
# Run all formal verification tests (default)
bash scripts/run.sh all

# Module-level, subsystem-level and negative tests
bash scripts/run.sh base

# Only run the four negative tests
bash scripts/run.sh negative

# System-level safety and coverage
bash scripts/run.sh system

# Directed simulation
bash scripts/system_sim.sh
```

## 2. Verification Results

The [reference results](reports/README.md) link to the logs and the Fig. 8 waveform. After a new run, check the three main results with the following command.

```bash
grep -hE '^(SYSTEM PASS|COVER PASS|PLAN B PASS)' \
  reports/system/safety/jg.log \
  reports/system/coverage/jg.log \
  reports/system/simulation.log
```

Expected output based on our reference run:

```text
SYSTEM PASS: 81 control + 62 SRAM A assertions, 4 discharged assumptions
COVER PASS: 21 system scenarios and antecedents
PLAN B PASS: L2 writes=196+196, unique=392, L3 reads=392+392
```

### Module and Subsystem Results

| Module / Subsystem | Assertions | Covers |
| --- | --- | --- |
| top_fsm | 23/23 | 27/27 |
| layer_runner_fsm | 28/28 | 35/35 |
| addr_gen | 10/10 | 13/13 |
| sram_A_controller | 17/17 | 81/81 |
| sram_A_wrapper | 11/11 | 13/13 |
| control_subsystem | 67/67 | 79/79 |
| sram_A_subsystem | 62/62 | 129/134 |

JasperGold proved all assertions in the seven runs listed above.

There are five unreachable covers in the SRAM A subsystem. These are related to a single-word transfer, address 1023, a read/write conflict, the precondition of the conflict assertion, and a write immediately followed by a read.

These scenarios cannot occur in the connected subsystem.

### System-Level Verification

We divided the system-level proof into two stages using assume-guarantee reasoning.

Stage 1:
- Abstract the address counter.
- Verify the control logic.
- Prove the four SRAM A interface contracts.

Stage 2:
- Restore the original RTL counter.
- Use the four proved contracts as assumptions.
- Verify the actual SRAM A transfers and address sequences.

In total, we proved 143 distinct system-level assertions (81 + 62).

We also reached all 21 system cover goals and checked the memory access sequence using VCS simulation. The simulation uses a 392-bit bitmap to track the written addresses.

## 3. Negative Tests

We also removed the four interface assumptions one at a time to see whether the corresponding assertions would still hold.

The expected result for each of these tests is a counterexample (`cex`).

| Test | Removed Assumption | Failed Assertion | CEX Depth |
| --- | --- | --- | --- |
| no_legal | Legal start command | a_valid_length | 1 |
| no_serial | No restart while busy | a_step | 3 |
| no_hold | Stable command while busy | a_word_address | 2 |
| no_return | Stable command during final read return | a_read_completion | 5 |

All four tests produced counterexamples in our reference run.

## 4. Project Structure

```text
proj_submit/
    rtl/
    properties/
    scripts/
    reports/
```

- `rtl/`: RTL source files, including both FSMs, the SRAM A path, and the reduced system_top.
- `properties/`: SVA properties, bind files, and formal verification harnesses. The shared stimulus and simulation testbench are in `properties/system/`.
- `scripts/`: Bash scripts and JasperGold Tcl scripts.
- `reports/` contains the reference logs, a results summary, and the VCS waveform. The scripts create the output directories as needed.

## 5. Where to Find the Logs

JasperGold logs are saved in:

```text
reports/modules/<job>/
reports/subsystems/<job>/
reports/system/<job>/
```

Each job contains `jg.log` and `console.log`. The negative test results can be found under `reports/subsystems/`.

Previous formal verification results are moved to:

```text
reports/history/
```

For VCS, a new directory is created for each run:

```text
reports/system/sim.*/
```

After a passing simulation, the script copies the log and waveform to the following paths.

```text
reports/system/simulation.log
reports/system/Fig8_VCS.vcd
```

Open the VCD in a waveform viewer to inspect Fig. 8. At a rising edge with `access` high, `is_read` distinguishes an L3 read from an L2 write. Check `addr`, `pass_id`, and `all_written` alongside the per-pass counters.

The submission omits JasperGold working directories, previous runs, and VCS build files. Rerunning the scripts creates fresh working files locally.

## 6. Troubleshooting

If JasperGold exits early, first check the terminal output and the corresponding console file.

For example:

```text
reports/system/safety.console
```

If the VCS simulation fails, check `simulation.log` in the newest `sim.*` directory.
