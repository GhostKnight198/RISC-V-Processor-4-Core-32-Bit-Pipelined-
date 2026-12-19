# RISC-V-Processor-4-Core-32-Bit-Pipelined-
A 4-core, 32-bit RISC-V processor implemented in Verilog HDL, featuring a classic 5-stage instruction pipeline. 
Includes RTL design, testbench-based simulation, and architectural documentation. 
Implemented based on RV32I ISA. Demonstrates some of the core instructions from RV32I

# Four-Core 32-bit Pipelined RISC-V Processor

## 1. Overview

This project implements a four-core, 32-bit RISC-V processor system using Verilog HDL.

Each processor core employs a classic five-stage pipeline consisting of Instruction Fetch (IF), Instruction Decode (ID), Execute (EX), Memory Access (MEM), and Write Back (WB).

The four cores operate independently, with individual program counters and architectural register files, while sharing instruction and data memories.

The design implements a selected subset of the RV32I base integer instruction set.

## 2. Objectives

- Design a four-core processor architecture using Verilog HDL.
- Implement a five-stage pipelined processor core.
- Support selected RV32I instructions.
- Implement basic data hazard handling through forwarding and stalling.
- Implement control-flow handling, including branch and jump redirection and pipeline flushing.
- Verify processor functionality through simulation and a dedicated testbench.

## 3. Architecture

**Processor configuration:**
- Number of cores: 4
- Data width: 32 bits
- Pipeline depth: 5 stages
- Instruction memory: Shared
- Data memory: Shared
- Architectural register files: Independent per core

**Pipeline stages:**

| Stage | Function |
|---    |---       |
| IF    | Instruction Fetch |
| ID    | Instruction Decode and Register Read |
| EX    | Arithmetic, Logic and Address Calculation |
| MEM   | Data Memory Access |
| WB    | Register Write Back |

The ALU, instruction decoder, register file, forwarding logic and hazard detection logic are integrated within each processor-core module rather being declared as separate modules.

## 4. Supported Instructions

The implemented instruction subset includes:

| Instruction | Operation |
|---|---|
| ADD | Register addition |
| SUB | Register subtraction |
| ADDI | Addition with immediate |
| LW | Load word |
| SW | Store word |
| BEQ | Branch if equal |
| JAL | Jump and link |

**Note:** This is a subset implementation of RV32I, not a complete RV32I-compliant processor.

## 5. Repository Structure

```text
4_Core_RISC_V_Processor/
│
├── README.md
├── rtl/
├── testbench/
├── simulation/
│   ├── logs/
│   ├── waveforms/
│   └── results/
├── documentation/
│   ├── architecture.md
│   ├── design_documentation.md
│   ├── verification_report.md
│   └── figures/
```

## 6. Tools and Requirements

- Verilog HDL
- Xilinx Vivado Design Suite (2019)
- Vivado Simulator (XSim)

## 7. Simulation and Verification

The design is verified using a Verilog testbench that initializes instruction memory, applies clock and reset signals, executes independent instruction sequences on all four cores, and checks the resulting memory values.

The current testbench covers:

- Arithmetic operations across multiple cores.
- Store and load operations.
- Load-use dependency handling.
- JAL link-address generation.
- Control-flow flushing.

**Reported simulation outcome:** All seven implemented testbench checks passed in Vivado.

Refer to `documentation/verification_report.md` for the test methodology, detailed results and supporting evidence.

## 8. Limitations

- Only a selected subset of RV32I instructions is implemented.
- The design does not implement the complete RV32I specification.
- Instruction and data memories are simplified shared simulation memories.
- There is no cache hierarchy.
- Shared-memory access does not implement a general-purpose arbitration or bus protocol.
- Verification coverage is limited to the test cases currently implemented.

## 9. Future Work

Potential extensions include:

- Broader RV32I instruction support.
- More extensive hazard and forwarding verification.
- Improved shared-memory arbitration.
- Cache implementation.
- Performance analysis and pipeline optimisation.

## 10. References

- RISC-V Instruction Set Manual: https://riscv.org/technical/specifications/
- RISC-V International: https://riscv.org/
- Xilinx Vivado Design Suite documentation: https://docs.amd.com/
- Computer Organization & Design - Patterson & Henessey (RISC V Edition - Textbook )

---


