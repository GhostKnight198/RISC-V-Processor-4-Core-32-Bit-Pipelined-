
`timescale 1ns/1ps

// ============================================================
// MODULE: riscv_5stage_core
// PURPOSE: One 32-bit, 5-stage pipelined RISC-V processor core
//
// Pipeline stages:
// IF  - Instruction Fetch
// ID  - Instruction Decode / Register Read
// EX  - Execute / ALU
// MEM - Memory Access
// WB  - Write Back
//
// RESET_PC allows each core to begin at a different address.
// ============================================================

module riscv_5stage_core #(parameter [31:0] RESET_PC = 32'h0) (
    input wire clk, reset,

    // Instruction memory interface
    output wire [31:0] imem_addr,
    input wire [31:0] imem_rdata,

    // Data memory interface
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire dmem_we,
    input wire [31:0] dmem_rdata
);

    // ========================================================
    // PROGRAM COUNTER (PC)
    // Holds the address of the instruction being fetched.
    // ========================================================

    reg [31:0] pc;
    assign imem_addr = pc;


    // ========================================================
    // IF/ID PIPELINE REGISTER
    // Carries fetched instruction information from IF to ID.
    //
    // ifid_pc    - Address of the fetched instruction
    // ifid_instr - The 32-bit instruction itself
    // ifid_valid - 1 when this pipeline slot contains a valid
    //              instruction; 0 represents a bubble/empty slot
    // ========================================================

    reg [31:0] ifid_pc, ifid_instr;
    reg ifid_valid;


    // ========================================================
    // REGISTER FILE
    // 32 architectural registers, each 32 bits wide.
    // regs[0] is x0, which is permanently zero.
    //
    // Each core has its own independent register file.
    // ========================================================

    reg [31:0] regs [0:31];
    integer r;


    // ========================================================
    // INSTRUCTION FIELD EXTRACTION
    // Break the 32-bit instruction into its encoded fields.
    //
    // opcode - Determines the broad instruction operation
    // rs1    - First source register index
    // rs2    - Second source register index
    // rd     - Destination register index
    // funct3/funct7 - Further distinguish instruction variants
    // ========================================================

    wire [6:0] opcode = ifid_instr[6:0];
    wire [4:0] dec_rs1 = ifid_instr[19:15];
    wire [4:0] dec_rs2 = ifid_instr[24:20];
    wire [4:0] dec_rd  = ifid_instr[11:7];
    wire [2:0] funct3 = ifid_instr[14:12];
    wire [6:0] funct7 = ifid_instr[31:25];


    // ========================================================
    // CONTROL UNIT / INSTRUCTION DECODER
    //
    // Examines opcode and function fields and generates:
    // - Immediate value
    // - ALU operation selection
    // - Register write enable
    // - Memory read/write controls
    // - Branch and jump controls
    // - Source-register usage indicators
    //
    // This is implemented as combinational logic in this module,
    // not as a separate control_unit module.
    // ========================================================

    reg [31:0] dec_imm;
    reg [3:0] dec_alu_ctrl;
    reg dec_alu_src, dec_reg_write, dec_mem_read, dec_mem_write;
    reg dec_mem_to_reg, dec_branch, dec_jal, dec_use_rs1, dec_use_rs2;

    always @* begin
        // Default values correspond to a NOP / inactive controls.
        dec_imm=0; dec_alu_ctrl=0; dec_alu_src=0;
        dec_reg_write=0; dec_mem_read=0; dec_mem_write=0;
        dec_mem_to_reg=0; dec_branch=0; dec_jal=0;
        dec_use_rs1=0; dec_use_rs2=0;

        if (ifid_valid) begin
            case (opcode)

                // R-type: ADD and SUB
                7'b0110011: begin
                    dec_use_rs1=1; dec_use_rs2=1; dec_reg_write=1;
                    if (funct3==0 && funct7==7'b0100000)
                        dec_alu_ctrl=1; // Select subtraction
                end

                // I-type: ADDI
                7'b0010011: begin
                    dec_imm={{20{ifid_instr[31]}},ifid_instr[31:20]};
                    dec_alu_src=1;
                    dec_reg_write=1;
                    dec_use_rs1=1;
                end

                // I-type: LW
                7'b0000011: begin
                    dec_imm={{20{ifid_instr[31]}},ifid_instr[31:20]};
                    dec_alu_src=1;
                    dec_reg_write=1;
                    dec_mem_read=1;
                    dec_mem_to_reg=1;
                    dec_use_rs1=1;
                end

                // S-type: SW
                7'b0100011: begin
                    dec_imm={{20{ifid_instr[31]}},
                             ifid_instr[31:25],ifid_instr[11:7]};
                    dec_alu_src=1;
                    dec_mem_write=1;
                    dec_use_rs1=1;
                    dec_use_rs2=1;
                end

                // B-type: BEQ
                7'b1100011: begin
                    dec_imm={{19{ifid_instr[31]}},ifid_instr[31],
                             ifid_instr[7],ifid_instr[30:25],
                             ifid_instr[11:8],1'b0};
                    dec_branch=(funct3==0);
                    dec_use_rs1=1;
                    dec_use_rs2=1;
                    dec_alu_ctrl=1;
                end

                // J-type: JAL
                7'b1101111: begin
                    dec_imm={{11{ifid_instr[31]}},ifid_instr[31],
                             ifid_instr[19:12],ifid_instr[20],
                             ifid_instr[30:21],1'b0};
                    dec_jal=1;
                    dec_reg_write=1;
                end

                // Unsupported instructions behave as NOPs.
                default: begin end
            endcase
        end
    end


    // ========================================================
    // REGISTER FILE READ PORTS
    // Read the two source registers specified by rs1 and rs2.
    // x0 always reads as zero.
    // ========================================================

    wire [31:0] rf1 = (dec_rs1==0) ? 0 : regs[dec_rs1];
    wire [31:0] rf2 = (dec_rs2==0) ? 0 : regs[dec_rs2];


    // ========================================================
    // ID/EX PIPELINE REGISTER
    // Carries decoded instruction information from ID to EX.
    //
    // idex_pc       - Instruction's original PC
    // idex_v1/v2    - Values read from source registers
    // idex_imm      - Sign-extended immediate
    // idex_rs1/rs2  - Source register indices
    // idex_rd       - Destination register index
    // idex_alu_ctrl - ALU operation selection
    // Remaining bits are control signals for later stages.
    // ========================================================

    reg idex_valid;
    reg [31:0] idex_pc, idex_v1, idex_v2, idex_imm;
    reg [4:0] idex_rs1, idex_rs2, idex_rd;
    reg [3:0] idex_alu_ctrl;
    reg idex_alu_src, idex_reg_write, idex_mem_read, idex_mem_write;
    reg idex_mem_to_reg, idex_branch, idex_jal;


    // ========================================================
    // EX/MEM PIPELINE REGISTER
    // Carries execution results and memory controls from EX to MEM.
    //
    // exmem_result - ALU result / effective memory address
    // exmem_store  - Data to be written by SW
    // exmem_rd     - Destination register number
    // Other fields - Control signals needed by MEM and WB
    // ========================================================

    reg exmem_valid;
    reg [31:0] exmem_result, exmem_store;
    reg [4:0] exmem_rd;
    reg exmem_reg_write, exmem_mem_read, exmem_mem_write, exmem_mem_to_reg;


    // ========================================================
    // MEM/WB PIPELINE REGISTER
    // Carries the final result from MEM to WB.
    //
    // memwb_data       - Value to write into destination register
    // memwb_rd         - Destination register number
    // memwb_reg_write  - Enables register write-back
    // ========================================================

    reg memwb_valid;
    reg [31:0] memwb_data;
    reg [4:0] memwb_rd;
    reg memwb_reg_write;


    // ========================================================
    // DATA FORWARDING UNIT
    //
    // Resolves certain data hazards by selecting a newer result
    // from a later pipeline stage instead of using stale data
    // originally read from the register file.
    //
    // fwd_a - Forwarded value for ALU input A
    // fwd_b - Forwarded value for ALU input B / store data
    // ========================================================

    reg [31:0] fwd_a, fwd_b;

    always @* begin
        fwd_a=idex_v1;
        fwd_b=idex_v2;

        // Forward from EX/MEM when its result is ready.
        // Loads are excluded here because loaded data is not
        // available from exmem_result.
        if (exmem_valid && exmem_reg_write && exmem_rd!=0 &&
            exmem_rd==idex_rs1 && !exmem_mem_to_reg)
            fwd_a=exmem_result;
        else if (memwb_valid && memwb_reg_write && memwb_rd!=0 &&
                 memwb_rd==idex_rs1)
            fwd_a=memwb_data;

        if (exmem_valid && exmem_reg_write && exmem_rd!=0 &&
            exmem_rd==idex_rs2 && !exmem_mem_to_reg)
            fwd_b=exmem_result;
        else if (memwb_valid && memwb_reg_write && memwb_rd!=0 &&
                 memwb_rd==idex_rs2)
            fwd_b=memwb_data;
    end


    // ========================================================
    // ALU (ARITHMETIC LOGIC UNIT)
    //
    // alu_b selects either:
    // - The sign-extended immediate, for ADDI/LW/SW
    // - The forwarded second register operand, for register ops
    //
    // alu_result performs addition or subtraction.
    // This compact ALU is written as combinational expressions,
    // not as a separate alu module.
    // ========================================================

    wire [31:0] alu_b = idex_alu_src ? idex_imm : fwd_b;
    wire [31:0] alu_result =
        idex_alu_ctrl==1 ? fwd_a-alu_b : fwd_a+alu_b;


    // ========================================================
    // BRANCH / JUMP CONTROL
    //
    // redirect becomes true for:
    // - A taken BEQ (both forwarded operands are equal)
    // - A JAL instruction
    //
    // redirect_target - New PC after branch/jump
    // result_to_mem   - Value passed onward; JAL writes PC+4
    // ========================================================

    wire redirect =
        idex_valid && ((idex_branch && fwd_a==fwd_b) || idex_jal);

    wire [31:0] redirect_target = idex_pc + idex_imm;
    wire [31:0] result_to_mem =
        idex_jal ? idex_pc+32'd4 : alu_result;


    // ========================================================
    // LOAD-USE HAZARD DETECTION
    //
    // A load-use hazard occurs when an instruction immediately
    // following LW needs the register that LW will produce.
    // The pipeline inserts a bubble by holding the PC/IF-ID
    // state and clearing ID/EX for one cycle.
    // ========================================================

    wire load_use_stall =
        idex_valid && idex_mem_read && idex_rd!=0 &&
        ifid_valid &&
        ((dec_use_rs1 && dec_rs1==idex_rd) ||
         (dec_use_rs2 && dec_rs2==idex_rd));


    // ========================================================
    // DATA MEMORY OUTPUTS
    // The core presents the effective address, store data,
    // and write-enable signal to the shared data memory.
    // ========================================================

    assign dmem_addr=exmem_result;
    assign dmem_wdata=exmem_store;
    assign dmem_we=exmem_valid && exmem_mem_write;


    // ========================================================
    // SEQUENTIAL PIPELINE OPERATION
    // All pipeline registers and the register file update
    // on the rising edge of the clock.
    // ========================================================

    integer k;

    always @(posedge clk) begin

        // ----------------------------------------------------
        // RESET
        // Initialize PC, pipeline valid bits and registers.
        // ----------------------------------------------------

        if (reset) begin
            pc<=RESET_PC;

            ifid_pc<=0;
            ifid_instr<=32'h00000013; // ADDI x0,x0,0 (NOP)
            ifid_valid<=0;

            idex_valid<=0;
            idex_pc<=0;
            idex_v1<=0;
            idex_v2<=0;
            idex_imm<=0;
            idex_rs1<=0;
            idex_rs2<=0;
            idex_rd<=0;
            idex_alu_ctrl<=0;
            idex_alu_src<=0;
            idex_reg_write<=0;
            idex_mem_read<=0;
            idex_mem_write<=0;
            idex_mem_to_reg<=0;
            idex_branch<=0;
            idex_jal<=0;

            exmem_valid<=0;
            exmem_result<=0;
            exmem_store<=0;
            exmem_rd<=0;
            exmem_reg_write<=0;
            exmem_mem_read<=0;
            exmem_mem_write<=0;
            exmem_mem_to_reg<=0;

            memwb_valid<=0;
            memwb_data<=0;
            memwb_rd<=0;
            memwb_reg_write<=0;

            // Clear all 32 architectural registers.
            for (k=0;k<32;k=k+1)
                regs[k]<=0;

        end else begin

            // ------------------------------------------------
            // WRITE-BACK STAGE
            // Write the completed result into the register file.
            // ------------------------------------------------

            if (memwb_valid && memwb_reg_write && memwb_rd!=0)
                regs[memwb_rd]<=memwb_data;

            regs[0]<=0; // x0 is hardwired to zero.


            // ------------------------------------------------
            // MEM/WB PIPELINE REGISTER UPDATE
            // Select loaded memory data or the prior ALU result.
            // ------------------------------------------------

            memwb_valid<=exmem_valid;
            memwb_rd<=exmem_rd;
            memwb_reg_write<=exmem_reg_write;
            memwb_data<=exmem_mem_to_reg ? dmem_rdata : exmem_result;


            // ------------------------------------------------
            // EX/MEM PIPELINE REGISTER UPDATE
            // Pass ALU result, store data and controls forward.
            // ------------------------------------------------

            exmem_valid<=idex_valid;
            exmem_result<=result_to_mem;
            exmem_store<=fwd_b;
            exmem_rd<=idex_rd;
            exmem_reg_write<=idex_reg_write;
            exmem_mem_read<=idex_mem_read;
            exmem_mem_write<=idex_mem_write;
            exmem_mem_to_reg<=idex_mem_to_reg;


            // ------------------------------------------------
            // CONTROL FLOW REDIRECT
            // A taken branch or JAL changes the PC and flushes
            // younger instructions from the pipeline.
            // ------------------------------------------------

            if (redirect) begin
                pc<=redirect_target;
                ifid_valid<=0;
                ifid_instr<=32'h00000013;
                idex_valid<=0;


            // ------------------------------------------------
            // LOAD-USE STALL
            // Hold the fetch PC and IF/ID instruction for one
            // cycle; insert a bubble into ID/EX.
            // ------------------------------------------------

            end else if (load_use_stall) begin
                pc<=pc;
                ifid_pc<=ifid_pc;
                ifid_instr<=ifid_instr;
                ifid_valid<=ifid_valid;
                idex_valid<=0;


            // ------------------------------------------------
            // NORMAL PIPELINE ADVANCE
            // Fetch next instruction and transfer decoded
            // information into the ID/EX pipeline register.
            // ------------------------------------------------

            end else begin
                pc<=pc+32'd4;

                // IF stage: capture fetched instruction.
                ifid_pc<=pc;
                ifid_instr<=imem_rdata;
                ifid_valid<=1;

                // ID stage: transfer decoded values/control.
                idex_valid<=ifid_valid;
                idex_pc<=ifid_pc;

                // Read-after-write bypass from MEM/WB to ID.
                // This handles a value being written back in
                // the same cycle that ID reads that register.
                idex_v1 <= (dec_rs1==0) ? 0 :
                    ((memwb_valid && memwb_reg_write && memwb_rd!=0 &&
                      memwb_rd==dec_rs1) ? memwb_data : rf1);

                idex_v2 <= (dec_rs2==0) ? 0 :
                    ((memwb_valid && memwb_reg_write && memwb_rd!=0 &&
                      memwb_rd==dec_rs2) ? memwb_data : rf2);

                idex_imm<=dec_imm;
                idex_rs1<=dec_rs1;
                idex_rs2<=dec_rs2;
                idex_rd<=dec_rd;

                idex_alu_ctrl<=dec_alu_ctrl;
                idex_alu_src<=dec_alu_src;
                idex_reg_write<=dec_reg_write;
                idex_mem_read<=dec_mem_read;
                idex_mem_write<=dec_mem_write;
                idex_mem_to_reg<=dec_mem_to_reg;
                idex_branch<=dec_branch;
                idex_jal<=dec_jal;
            end
        end
    end

endmodule
