# Experiment Reproduction Guide
This is a detailed guide on how to reproduce the experiment and test it for yourself.

# Reproduction Guide
## Four-Core, 32-bit Pipelined RISC-V Processor

---

## 1. Purpose

This document provides instructions for reproducing the functional simulation of the four-core, 32-bit pipelined RISC-V processor supplied with this project.

The complete Vivado project is provided as a ZIP archive. It includes the Vivado project file (`.xpr`), Verilog RTL source files, testbench, and associated project configuration.

The purpose of this guide is to explain how to extract the project, open it in Vivado, execute the supplied testbench, and inspect the resulting simulation evidence.

The instructions are intended to allow another user to reproduce the reported simulation results without manually creating a new Vivado project or adding the source files individually.

---

## 2. Software Requirements

The following software is required:

| Software | Version / Purpose |
|---|---|
| Xilinx Vivado Design Suite | 2019 |
| Vivado Simulator (XSim) | Included with Vivado |
| Verilog HDL support | Required for RTL compilation and simulation |

The project was developed and simulated using Xilinx Vivado 2019.

Using the same Vivado version is recommended to maintain consistency with the original project environment.

---

## 3. Project Contents

The complete project is supplied as a ZIP archive.

After extraction, the project directory contains the Vivado project file and the associated source and simulation files.

The relevant files and directories are organized as follows:

```text
RISC-V-Processor/
│
├── RISC_V_4Core.xpr
│
├── rtl/
│   ├── riscv_5stage_core.v
│   └── riscv_4core_cpu.v
│
├── testbench/
│   └── tb_riscv_4core.v
│
├── simulation/
│   ├── waveforms/
│   ├── logs/
│   └── schematics/
│
└── docs/
    ├── reproduction_guide.md
    ├── architecture.md
    └── verification_report.md
```

*Note: The directory and filename listing above is illustrative. Refer to the actual supplied archive for the exact project structure.*

### Important Files

**Vivado Project File (`.xpr`)**

Contains the Vivado project configuration, including references to the design sources and simulation sources.

**RTL Source Files**

Contain the Verilog implementation of the processor cores and the four-core processor system.

**Testbench**

Contains the stimulus generation, instruction-memory initialization, clock and reset control, and result-checking logic used during simulation.

**Simulation Evidence**

Contains the preserved waveform configuration, waveform data where included, simulation logs, and generated schematics.

---

## 4. Extracting and Opening the Project

### Step 1: Extract the Archive

1. Download the supplied project ZIP archive.
2. Extract its contents into a suitable working directory.
3. Locate the extracted Vivado project file (`.xpr`).

Do not attempt to open the `.xpr` directly from within the compressed ZIP archive.

### Step 2: Launch Vivado

1. Launch Xilinx Vivado Design Suite 2019.
2. From the Vivado welcome screen, select **Open Project**.
3. Navigate to the extracted project directory.
4. Select the supplied `.xpr` file.
5. Open the project.

Vivado should load the existing project configuration, including its registered design sources and simulation sources.

### Step 3: Verify the Project Sources

After opening the project, inspect the Sources window.

Confirm that:

- The processor RTL files appear under Design Sources.
- The testbench appears under Simulation Sources.
- The expected testbench module is available.

The simulation top module should be:

`tb_riscv_4core`

The testbench is the simulation entry point and instantiates the four-core processor design.

No manual project creation or source-file addition should be necessary.

---

## 5. Running the Simulation

### Step 1: Launch Behavioral Simulation

In the Flow Navigator, select:

**Simulation → Run Simulation → Run Behavioral Simulation**

Vivado will compile and elaborate the existing RTL design and testbench before launching the simulator.

Wait for the simulation environment to initialize.

If compilation or elaboration errors occur, inspect the Messages and Tcl Console windows.

### Step 2: Execute the Testbench

Once the simulator opens:

1. Allow the testbench to execute.
2. If simulation does not advance automatically, use the Run controls.
3. Allow sufficient simulation time for all programmed instruction sequences to complete.
4. Inspect the Tcl Console for the final test results.

The supplied testbench automatically handles:

- Clock generation.
- Reset application and release.
- Instruction-memory initialization.
- Processor execution.
- Result checking.
- PASS/FAIL reporting.

The simulation should be allowed to reach the end of the testbench execution before its results are evaluated.

### Step 3: Verify the Console Output

The testbench checks selected results and reports whether the observed values match the expected values.

A successful simulation is expected to produce output similar to:

```text
--- FOUR-CORE RISC-V TEST RESULTS ---

PASS: Core 0 ADD = 12
PASS: Core 1 SW source = 20
PASS: Core 1 LW + ADDI = 42
PASS: Core 2 SUB = 42
PASS: Core 0 JAL link = 28
PASS: Core 0 flushed instruction = 0
PASS: Core 3 ADD = 42

ALL TESTS PASSED
```

The exact formatting may vary slightly depending on the testbench version.

A successful run should report all seven checks as passed and terminate with:

`ALL TESTS PASSED`

If any test reports a failure, inspect the corresponding expected and actual values before concluding that the simulation was successful.

---

## 6. Understanding the Test Cases

The supplied testbench performs seven checks covering selected processor functionalities.

| Test ID | Core | Functionality | Expected Result |
|---|---|---|---|
| T01 | Core 0 | ADD operation | 12 |
| T02 | Core 1 | SW operation | 20 |
| T03 | Core 1 | LW followed by ADDI | 42 |
| T04 | Core 2 | SUB operation | 42 |
| T05 | Core 0 | JAL link address | 28 |
| T06 | Core 0 | Wrong-path instruction flushing | 0 |
| T07 | Core 3 | ADD operation | 42 |

### Test Descriptions

**T01 — Arithmetic Addition**

Verifies that Core 0 correctly executes an ADD instruction and produces the expected result of 12.

**T02 — Store Operation**

Verifies that Core 1 executes an SW instruction and stores the expected value of 20 into shared data memory.

**T03 — Load and Dependent Arithmetic Operation**

Verifies that Core 1 loads a value from data memory and subsequently performs an ADDI operation using the loaded value.

The expected final result is 42.

This test exercises the load-use dependency handling implemented in the processor.

**T04 — Arithmetic Subtraction**

Verifies that Core 2 correctly executes a SUB instruction and produces the expected result of 42.

**T05 — Jump and Link**

Verifies that Core 0 generates and stores the expected return address through a JAL instruction.

The expected link address is 28.

**T06 — Pipeline Flushing**

Verifies that an instruction on the incorrect sequential execution path does not produce an architectural register update after the JAL redirect.

The checked observation is expected to remain zero.

**T07 — Independent Core Execution**

Verifies that Core 3 correctly executes its assigned ADD instruction and produces the expected result of 42.

---

## 7. Inspecting the Simulation Waveform

The supplied project includes simulation waveform evidence generated during the original simulation.

To inspect the waveform:

1. Open the relevant simulation run in Vivado.
2. If necessary, open the supplied waveform configuration file (`.wcfg`) using the waveform window.
3. Ensure that the corresponding waveform database is available.
4. Adjust the displayed time range to inspect the relevant simulation events.
5. Use the zoom controls to examine individual clock cycles and signal transitions.

Useful signals include:

- Clock and reset.
- Individual core program counters.
- Instruction-fetch signals.
- Pipeline valid signals.
- Pipeline registers.
- Forwarding control signals.
- Load-use stall signal.
- Branch and jump redirect signals.
- Data-memory write enables.
- Data-memory addresses and write data.

The exact hierarchical signal names depend on the module structure.

### Important Events to Examine

**Pipeline Progression**

Observe instructions progressing through the five pipeline stages: IF, ID, EX, MEM and WB.

**Load-Use Hazard Handling**

Observe the load-use stall mechanism when a dependent instruction requires data that is not yet available.

**JAL and Pipeline Flushing**

Observe the control-flow redirect and invalidation of incorrect in-flight instructions.

**Shared Memory Activity**

Observe data-memory write-enable signals and their associated addresses and write data.

The waveform should be interpreted alongside the testbench console output and the verification report.

---

## 8. Simulation Evidence

The project archive also contains selected evidence generated during the development and simulation process.

| Evidence | Description |
|---|---|
| Simulation waveform | Visual representation of signal activity during the testbench execution |
| Waveform configuration (`.wcfg`) | Preserves the selected waveform layout and signal arrangement |
| Simulation console output | Records the testbench PASS/FAIL results |
| Processor schematics | Illustrate the generated structural representation of the respective designs |

A waveform configuration file does not contain the complete simulation history. The corresponding waveform database must also be available to reopen the recorded signal activity without rerunning the simulation.

The supplied schematics should be interpreted according to their generation stage (RTL or synthesized), as indicated by their filenames or captions.

---

## 9. Troubleshooting

### Issue 1: Vivado Cannot Open the Project

- Ensure that the ZIP archive has been fully extracted.
- Open the `.xpr` file from the extracted directory.
- Check that the project files have not been moved or renamed independently of the project.

### Issue 2: Testbench Is Not Selected as the Simulation Top

Inspect the Simulation Sources hierarchy.

Ensure that `tb_riscv_4core` is selected as the simulation top module.

### Issue 3: Compilation or Elaboration Errors

Inspect the Messages and Tcl Console windows.

Check for:
- Missing source files.
- Incorrect module or port names.
- Syntax errors.
- Incorrect simulation top-module selection.

### Issue 4: Simulation Runs but Tests Fail

Check:
- Whether the correct testbench is being executed.
- Whether the complete testbench execution time has elapsed.
- Whether the loaded project sources correspond to the supplied archive.
- Whether the reset and instruction-memory initialization execute correctly.

Do not modify the expected values simply to make the testbench pass. Investigate the cause of the discrepancy.

### Issue 5: Waveform Cannot Be Reopened

Check whether the corresponding waveform database is included in the archive.

The `.wcfg` file preserves the waveform configuration, not necessarily the recorded signal data.

If the waveform database is unavailable, rerun the simulation and recreate the waveform as needed.

---

## 10. Reproducibility Notes

For meaningful reproduction, retain the complete supplied project archive, including:

- Vivado project file.
- RTL source files.
- Testbench source.
- Simulation configuration.
- Relevant waveform data and configuration.
- Simulation logs.
- Supporting documentation.

The simulation results are associated with the specific RTL and testbench versions included in the supplied project.

If either the RTL or testbench is modified, the simulation should be rerun and the resulting evidence should be associated with the modified source revision.

---

## 11. Expected Outcome

Upon successful reproduction, Vivado Simulator should complete the supplied testbench and report that all seven verification checks have passed.

This establishes the expected behaviour for the specific instruction sequences and conditions exercised by the testbench.

For further information regarding the processor architecture, implementation details, verification methodology, results, and design limitations, refer to the corresponding documents in the `docs/` directory.

---

**End of Reproduction Guide**