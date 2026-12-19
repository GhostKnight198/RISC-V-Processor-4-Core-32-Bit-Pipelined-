# Verification Report
## Four-Core 32-bit Pipelined RISC-V Processor

**Project:** Four-Core RISC-V Processor  
**Verification Type:** RTL Functional Verification  
**Simulation Tool:** Xilinx Vivado 2019  
**Simulation Mode:** Behavioral Simulation  
**Testbench:** `tb_riscv_4core`  
**Overall Result:** 7/7 checks passed

---

## 1. Objective

The objective of this verification activity was to evaluate the functional behavior of the implemented four-core, 32-bit pipelined RISC-V processor through RTL behavioral simulation.

The verification focused on:

- Basic arithmetic and logical datapath operation.
- Instruction execution across all four processor cores.
- Shared instruction and data memory access.
- Load and store operations.
- Load-use data dependency handling.
- Jump and control-flow redirection.
- Prevention of incorrect execution following a jump.

The testbench applies instruction sequences to the processor and checks selected register and memory results against predefined expected values.

## 2. Design Under Test

The Design Under Test (DUT) is a four-core processor system consisting of four independent 32-bit processor cores.

Each core implements a five-stage pipeline:

1. Instruction Fetch (IF)
2. Instruction Decode (ID)
3. Execute (EX)
4. Memory Access (MEM)
5. Write Back (WB)

The processor cores share instruction memory and data memory. Each core maintains its own program counter, architectural register state and pipeline state.

### 2.1 Supported Instruction Subset

The implemented instruction subset exercised by the testbench includes:

| Instruction | Function |
|---|---|
| `ADD` | Register-register addition |
| `SUB` | Register-register subtraction |
| `ADDI` | Immediate addition |
| `LW` | Load word from data memory |
| `SW` | Store word to data memory |
| `BEQ` | Conditional branch if equal |
| `JAL` | Jump and link |

This is a limited instruction subset and should not be interpreted as complete RV32I compliance.

### 2.2 Multicore Organization

The four processor cores begin execution from different instruction-memory regions.

| Processor Core | Initial Program Counter |
|---|---:|
| Core 0 | `0x00` |
| Core 1 | `0x40` |
| Core 2 | `0x80` |
| Core 3 | `0xC0` |

The shared-memory organization allows the cores to fetch instructions from a common instruction memory and access a common data memory.

## 3. Verification Environment

### 3.1 Tools and Simulation Setup

| Parameter | Configuration |
|---|---|
| HDL | Verilog |
| Simulation environment | Xilinx Vivado 2019 |
| Simulation type | RTL behavioral simulation |
| DUT top module | `riscv_4core_cpu` |
| Testbench top module | `tb_riscv_4core` |
| Clock generation | 10 ns period |
| Reset | Initially asserted, then deasserted |
| Simulation duration | 45 rising clock edges after reset release |

The testbench generates the clock, applies reset, initializes instruction memory and executes the programmed test sequences.

### 3.2 Testbench Methodology

The testbench performs the following operations:

1. Generates the processor clock.
2. Applies reset to initialize the processor system.
3. Initializes instruction memory with NOP instructions.
4. Loads the test programs into separate instruction-memory regions.
5. Allows the four processor cores to execute their respective instruction sequences.
6. Observes selected register and data-memory values.
7. Compares the observed values against expected results.
8. Prints PASS or FAIL messages in the Vivado Tcl Console.

The testbench uses instruction-encoding helper functions to construct the required machine-code instructions.

## 4. Verification Test Cases

Seven functional checks were performed.

### 4.1 Test Case Summary

| Test ID | Core | Functionality | Expected Result | Observed Result | Status |
|---|---|---|---|---|---|
| TC-01 | Core 0 | ADD operation | 12 | 12 | PASS |
| TC-02 | Core 1 | SW operation | 20 stored | 20 stored | PASS |
| TC-03 | Core 1 | LW followed by ADDI | 42 | 42 | PASS |
| TC-04 | Core 2 | SUB operation | 42 | 42 | PASS |
| TC-05 | Core 0 | JAL link address | 28 | 28 | PASS |
| TC-06 | Core 0 | Wrong-path instruction suppression | Register remains 0 | 0 | PASS |
| TC-07 | Core 3 | ADD operation | 42 | 42 | PASS |

**Result: 7 out of 7 checks passed.**

### 4.2 Individual Test Descriptions

#### TC-01: Arithmetic Addition — Core 0

**Objective:** Verify basic register-register addition.

The test program executes an ADD instruction using operands that produce a result of 12.

- Expected result: 12
- Observed result: 12
- Status: PASS

This confirms the tested addition operation and corresponding result write-back.

#### TC-02: Store Word — Core 1

**Objective:** Verify that the processor can write data into shared data memory.

Core 1 executes a store instruction using a source value of 20.

- Expected result: Data memory contains 20 at the tested location.
- Observed result: 20 stored.
- Status: PASS

This confirms the tested store operation.

#### TC-03: Load Word and Immediate Addition — Core 1

**Objective:** Verify load functionality and handling of a load-use dependency.

Core 1 executes a load instruction followed by an immediate addition using the loaded value.

The instruction sequence tests whether the processor correctly handles the dependency between the load and the subsequent arithmetic instruction.

- Expected result: 42
- Observed result: 42
- Status: PASS

This provides evidence of correct behavior for the tested load-use dependency scenario.

#### TC-04: Arithmetic Subtraction — Core 2

**Objective:** Verify register-register subtraction.

Core 2 executes a SUB instruction with operands producing a result of 42.

- Expected result: 42
- Observed result: 42
- Status: PASS

This confirms the tested subtraction operation and result write-back.

#### TC-05: Jump and Link — Core 0

**Objective:** Verify jump redirection and link-address generation.

Core 0 executes a JAL instruction.

The test checks whether the processor generates the expected return-link value, corresponding to the address of the instruction following the jump.

- Expected link address: 28 (`0x1C`)
- Observed link address: 28 (`0x1C`)
- Status: PASS

This confirms the tested JAL link-address behavior.

#### TC-06: Control-Flow Flush — Core 0

**Objective:** Verify that an instruction on the wrong execution path does not produce an architectural register update following the tested jump.

A register-writing instruction is placed along the path that should be discarded after the jump.

The test checks whether the destination register remains unchanged.

- Expected register value: 0
- Observed register value: 0
- Status: PASS

This provides evidence that the tested control-flow redirection and flush behavior prevents the wrong-path instruction from updating the checked register.

#### TC-07: Arithmetic Addition — Core 3

**Objective:** Verify arithmetic execution on the fourth processor core.

Core 3 executes an ADD instruction using operands producing a result of 42.

- Expected result: 42
- Observed result: 42
- Status: PASS

This confirms the tested arithmetic execution path on Core 3.

## 5. Simulation Results

All seven verification checks completed successfully in the reported Vivado behavioral simulation run.

### 5.1 Verification Summary

| Metric | Result |
|---|---:|
| Total checks | 7 |
| Passed checks | 7 |
| Failed checks | 0 |
| Check-level pass rate | 100% |
| Overall testbench result | PASS |

The 100% figure represents the proportion of the seven implemented checks that passed. It is not a measure of total functional coverage or proof of complete processor correctness.

### 5.2 Simulation Console Output

The Vivado Tcl Console output provides evidence of the individual test results and the final testbench status.

**Evidence location:**

`../simulation/logs/simulation_pass_results.png`

![Vivado Tcl Console simulation results](../simulation/logs/simulation_pass_results.png)

*Figure 1. Vivado Tcl Console output showing the verification results.*

### 5.3 Waveform Analysis

The behavioral simulation waveform provides a time-domain view of selected processor signals during execution.

The waveform can be used to inspect:

- Clock and reset behavior.
- Program-counter progression.
- Instruction execution.
- Pipeline activity.
- Data-memory access.
- Register write-back.
- Control-flow redirection.

**Evidence location:**

`../simulation/waveforms/four_core_waveform.png`


The waveform configuration is preserved separately:

`../simulation/waveforms/four_core_simulation.wcfg`

The WCFG file preserves the selected signals and waveform display configuration. It can be reopened in Vivado to inspect the simulation signals again.

## 6. Discussion

The simulation results demonstrate successful execution of the selected functional test cases across all four processor cores.

The arithmetic tests demonstrate the tested ADD and SUB operations. The memory tests demonstrate the tested store and load behavior using shared data memory.

The load-followed-by-immediate-addition test provides evidence of correct handling of one load-use dependency scenario.

The jump and flush tests demonstrate the tested JAL link-address generation and suppression of a wrong-path register update.

Collectively, these results provide an initial functional verification of the implemented processor architecture.

However, passing these tests does not establish exhaustive correctness across all possible instruction sequences, pipeline hazards, memory interactions or multicore execution conditions.

## 7. Verification Limitations

The current verification activity has the following limitations:

1. **Limited instruction coverage:** Only the implemented instruction subset and selected instruction sequences were tested.

2. **Limited hazard coverage:** The testbench exercises a load-use dependency and a jump-related flush scenario. It does not exhaustively test all possible data and control hazards.

3. **Limited multicore interaction coverage:** The tests demonstrate execution across four cores but do not constitute exhaustive simultaneous-access or contention testing.

4. **Shared-memory arbitration:** Simultaneous same-address write behavior and all memory-access collision scenarios were not comprehensively verified.

5. **No exhaustive verification:** No formal verification, exhaustive state-space exploration or comprehensive randomized testing was performed.

6. **No complete system I/O verification:** The implementation does not include a dedicated external I/O bus or peripheral subsystem. The testbench initializes instruction memory and observes selected processor outputs.


## 8. Conclusion

The four-core, 32-bit pipelined RISC-V processor successfully completed all seven functional checks in the reported Vivado behavioral simulation run.

The tests demonstrated the selected arithmetic operations, shared-memory load/store behavior, one load-use dependency scenario, JAL link-address generation and jump-related pipeline flush behavior.

The results provide functional evidence for the implemented design under the tested conditions.

Further verification would be required to establish broader correctness, including expanded instruction testing, additional hazard scenarios, simultaneous multicore memory-access testing and more comprehensive verification methodologies.

---

**End of Verification Report**