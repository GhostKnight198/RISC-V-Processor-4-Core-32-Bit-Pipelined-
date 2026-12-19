# Four-Core 32-bit Pipelined RISC-V Processor

## 1. Overview

This project implements a four-core, 32-bit RISC-V processor system using Verilog HDL. Each processor core employs a classical five-stage instruction pipeline, allowing instruction execution to be distributed across four independent processing units.

The system uses shared instruction and data memories, while maintaining independent program counters, register files and pipeline state for each core.

The design is intended to demonstrate fundamental multicore processor architecture, pipelined instruction execution, basic hazard handling and shared-memory interaction.

**Implementation environment:** Xilinx Vivado 2019  
**Hardware description language:** Verilog HDL  
**Architecture:** 32-bit RISC-V subset (RV32I)
**Processor organisation:** Four independent pipelined cores

## 2. System Architecture

The processor consists of four instances of a common five-stage processor core, connected to shared instruction and data memories.



### 2.1 Major Components

- Four independent 32-bit processor cores.
- Five-stage instruction pipeline in each core.
- Independent program counter for each core.
- Independent 32-register architectural register file per core.
- Shared instruction memory.
- Shared data memory.
- Pipeline control, forwarding and hazard-handling logic within each core.

Each core executes its own instruction stream, beginning at a designated reset address.

| Core | Initial PC |
|---|---|
| Core 0 | 0x00000000 |
| Core 1 | 0x00000040 |
| Core 2 | 0x00000080 |
| Core 3 | 0x000000C0 |

These addresses provide separate starting regions within the shared instruction memory.

### 2.2 Memory Organisation

**Instruction Memory**

The instruction memory is shared among all four cores. Each core accesses it using its own program counter.

The implemented memory contains 256 words of 32 bits each.

**Data Memory**

The data memory is also shared among all four cores. It contains 64 words of 32 bits each and supports load and store operations.

Memory reads are implemented combinationally, while memory writes occur on the active clock edge.

The current implementation uses direct memory connections rather than a general-purpose bus protocol.

When multiple cores attempt to write to the same memory location during the same clock cycle, the procedural write logic establishes a fixed priority:

Core 3 > Core 2 > Core 1 > Core 0.

This is an implementation-specific limitation rather than a general multicore arbitration mechanism.

## 3. Five-Stage Pipeline Architecture

Each processor core implements a classical five-stage instruction pipeline.

### 3.1 Instruction Fetch (IF)

The instruction fetch stage retrieves an instruction from shared instruction memory using the core's program counter.

Under normal sequential execution, the program counter advances by four bytes because the implemented instruction subset uses fixed-width 32-bit instructions.

Branch and jump instructions can redirect the program counter to a target address.

### 3.2 Instruction Decode (ID)

The decode stage interprets the fetched instruction and generates the corresponding control signals.

It identifies instruction fields such as:

- Opcode
- Source register addresses (rs1 and rs2)
- Destination register address (rd)
- Function fields
- Immediate value

The required source operands are read from the core's independent register file.

### 3.3 Execute (EX)

The execute stage performs arithmetic, logical and address-generation operations.

Its responsibilities include:

- Arithmetic operations such as addition and subtraction.
- Effective address calculation for memory instructions.
- Branch condition evaluation.
- Jump target calculation.
- Forwarding of recently produced operands where required.

### 3.4 Memory Access (MEM)

The memory stage handles data memory operations.

Load instructions obtain data from shared data memory, while store instructions write the specified register value to the calculated memory address.

Instructions that do not access memory pass their execution results through this stage.

### 3.5 Write Back (WB)

The write-back stage writes the final result into the destination register of the corresponding core's register file.

The result may originate from an arithmetic operation, a load instruction or a jump-link operation.

Register x0 retains the architectural zero-register behaviour.

## 4. Pipeline Registers

Pipeline registers preserve instruction information and intermediate results between consecutive stages.

The implementation uses the following pipeline register groups:

| Pipeline register | Information transferred |
|---|---|
| IF/ID | Fetched instruction, associated PC and validity |
| ID/EX | Decoded operands, immediate, destination and control information |
| EX/MEM | Execution result, store data and memory/write-back controls |
| MEM/WB | Final result and register write-back controls |

These registers allow multiple instructions to occupy different stages of the same core simultaneously.

Validity information is used to distinguish active instructions from invalidated pipeline entries.

## 5. Instruction Set Subset

The implementation supports a selected subset of the RISC-V RV32I base instruction set.

| Instruction | Type | Function |
|---|---|---|
| ADD | R-type | Register addition |
| SUB | R-type | Register subtraction |
| ADDI | I-type | Addition with immediate |
| LW | I-type | Load word from memory |
| SW | S-type | Store word to memory |
| BEQ | B-type | Branch if equal |
| JAL | J-type | Jump and link |

This subset provides basic arithmetic, memory access and control-flow functionality.

The implementation should be regarded as a RISC-V instruction subset rather than a complete RV32I-compliant processor.

## 6. Hazard Handling and Pipeline Control

Pipelined execution introduces dependencies and control-flow conflicts that must be handled to preserve correct instruction execution.

### 6.1 Data Hazards

A data hazard occurs when an instruction requires a value that has not yet been written back by an earlier instruction.

The implementation includes forwarding logic that selects available results from later pipeline stages instead of always waiting for register-file write-back.

A load-use hazard is also detected. When an instruction immediately depends on a preceding load operation, the pipeline introduces a stall to allow the loaded value to become available.

### 6.2 Control Hazards

Branch and jump instructions can change the sequential instruction flow.

When a branch is taken or a jump is executed, the processor redirects the program counter to the calculated target address.

Instructions belonging to the incorrect sequential execution path are invalidated through pipeline flushing.

The JAL instruction also writes the return address (PC + 4) into its destination register.

## 7. Multicore Operation

The system contains four independent processor cores executing separate instruction streams.

Each core maintains its own:

- Program counter.
- Register file.
- Pipeline registers.
- Instruction execution state.

The cores share the instruction and data memories.

This organisation allows multiple instruction streams to execute concurrently while providing a common memory space.

However, the shared data memory is a simplified implementation. It does not include a cache hierarchy, coherence protocol, general-purpose memory arbitration mechanism or a fully specified multicore consistency model.

The fixed-priority behaviour for simultaneous writes is an important limitation when considering more complex concurrent workloads.

## 8. Implementation and Verification Scope

The design is implemented using synthesizable-style Verilog RTL, with behavioral simulation performed in Xilinx Vivado 2019.

The supplied testbench evaluates selected processor operations, including:

1. Arithmetic execution using ADD.
2. Store operation using SW.
3. Load operation using LW.
4. Load-use dependency handling.
5. Subtraction using SUB.
6. Jump-link behaviour using JAL.
7. Pipeline flushing following a jump.

The testbench also evaluates execution across the four processor cores.

All seven implemented testbench checks passed in the reported Vivado behavioral simulation.

These results establish the expected behaviour for the tested scenarios. They do not establish exhaustive functional correctness or full RISC-V compliance.

## 9. Design Limitations and Future Extensions

The current implementation focuses on fundamental multicore pipelined execution. Several advanced processor features are outside its scope.

Potential extensions include:

- General-purpose shared-memory arbitration.
- More comprehensive hazard and dependency verification.
- Cache hierarchy and cache-coherence mechanisms.
- Interrupt and exception handling.
- Control and Status Registers (CSRs).
- Privilege and protection mechanisms.
- Additional RV32I instructions.
- Multiply and divide extensions.
- More extensive multicore workload testing.

These extensions would move the design towards a more complete and robust multicore processor architecture.

## 10. Conclusion

The project demonstrates the implementation of a four-core, 32-bit pipelined RISC-V processor system using Verilog HDL.

By combining independent five-stage processor pipelines with shared instruction and data memories, the design illustrates fundamental concepts in processor architecture, instruction-level pipelining, data dependency handling, control-flow management and multicore execution.

The implementation and its behavioral verification provide a foundation for further exploration of processor architecture and hardware system design.