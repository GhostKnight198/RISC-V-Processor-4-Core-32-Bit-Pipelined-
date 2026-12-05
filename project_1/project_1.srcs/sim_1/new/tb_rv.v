
`timescale 1ns/1ps

// ============================================================
// MODULE: tb_riscv_4core
// PURPOSE: Simulation testbench for the 4-core RISC-V system
//
// The testbench:
// 1. Generates a clock.
// 2. Applies reset.
// 3. Loads test instructions into instruction memory.
// 4. Allows the processor cores to execute.
// 5. Checks expected results in data memory.
// 6. Prints PASS / FAIL messages.
// ============================================================

module tb_riscv_4core;

    reg clk, reset;
    integer i, errors;

    // Device Under Test (DUT): the processor system being tested.
    riscv_4core_cpu dut(.clk(clk),.reset(reset));


    // ========================================================
    // CLOCK GENERATOR
    // 10 ns clock period: 5 ns low + 5 ns high.
    // ========================================================

    always #5 clk=~clk;


    // ========================================================
    // INSTRUCTION ENCODING FUNCTIONS
    //
    // Convert human-readable instruction fields into the
    // corresponding 32-bit RISC-V instruction encoding.
    //
    // These functions are testbench helpers, not CPU hardware.
    // ========================================================

    // Encode ADDI: rd = rs1 + immediate
    function [31:0] addi;
      input [4:0] rd,rs1;
      input integer imm;
      begin
        addi={imm[11:0],rs1,3'b000,rd,7'b0010011};
      end
    endfunction

    // Encode ADD: rd = rs1 + rs2
    function [31:0] add;
      input [4:0] rd,rs1,rs2;
      begin
        add={7'b0,rs2,rs1,3'b000,rd,7'b0110011};
      end
    endfunction

    // Encode SUB: rd = rs1 - rs2
    function [31:0] sub;
      input [4:0] rd,rs1,rs2;
      begin
        sub={7'b0100000,rs2,rs1,3'b000,rd,7'b0110011};
      end
    endfunction

    // Encode LW: rd = memory[rs1 + immediate]
    function [31:0] lw;
      input [4:0] rd,rs1;
      input integer imm;
      begin
        lw={imm[11:0],rs1,3'b010,rd,7'b0000011};
      end
    endfunction

    // Encode SW: memory[rs1 + immediate] = rs2
    function [31:0] sw;
      input [4:0] rs2,rs1;
      input integer imm;
      begin
        sw={imm[11:5],rs2,rs1,3'b010,imm[4:0],7'b0100011};
      end
    endfunction

    // Encode BEQ: if (rs1 == rs2), branch by offset
    function [31:0] beq;
      input [4:0] rs1,rs2;
      input integer offset;
      reg [12:0] imm;
      begin
        imm=offset;
        beq={imm[12],imm[10:5],rs2,rs1,3'b000,
             imm[4:1],imm[11],7'b1100011};
      end
    endfunction

    // Encode JAL: rd = PC+4; PC = PC + offset
    function [31:0] jal;
      input [4:0] rd;
      input integer offset;
      reg [20:0] imm;
      begin
        imm=offset;
        jal={imm[20],imm[10:1],imm[11],imm[19:12],
             rd,7'b1101111};
      end
    endfunction


    // ========================================================
    // RESULT CHECKING TASK
    //
    // idx      - Data memory word index to inspect
    // expected - Expected 32-bit value
    // label    - Description printed with the result
    //
    // Case inequality ( !== ) also detects unknown X values.
    // ========================================================

    task check;
      input integer idx;
      input [31:0] expected;
      input [8*40-1:0] label;
      begin
        if (dut.dmem[idx] !== expected) begin
          $display("FAIL: %0s expected %0d, got %0d",
                   label,expected,dut.dmem[idx]);
          errors=errors+1;
        end else begin
          $display("PASS: %0s = %0d",label,dut.dmem[idx]);
        end
      end
    endtask


    // ========================================================
    // TEST SEQUENCE
    // ========================================================

    initial begin
      clk=0;
      reset=1;
      errors=0;

      // Initialize all instruction memory locations to NOP.
      for (i=0;i<256;i=i+1)
        dut.imem[i]=32'h00000013;


      // ------------------------------------------------------
      // CORE 0 TEST PROGRAM
      // Tests:
      // - ADDI and ADD
      // - Taken BEQ
      // - JAL link address
      // - Flushing of wrong-path instructions
      // ------------------------------------------------------

      dut.imem[0]=addi(1,0,5);
      dut.imem[1]=addi(2,0,7);
      dut.imem[2]=add(3,1,2);
      dut.imem[3]=sw(3,0,0);
      dut.imem[4]=beq(3,3,8);
      dut.imem[5]=addi(4,0,99); // Expected to be flushed
      dut.imem[6]=jal(5,8);
      dut.imem[7]=addi(4,0,88); // Expected to be flushed
      dut.imem[8]=sw(5,0,16);   // x5 = PC+4 = 28
      dut.imem[9]=sw(4,0,20);   // x4 should remain zero


      // ------------------------------------------------------
      // CORE 1 TEST PROGRAM
      // Tests:
      // - Store word
      // - Load word
      // - Load-use dependency / pipeline stall
      // ------------------------------------------------------

      dut.imem[16]=addi(1,0,20);
      dut.imem[17]=sw(1,0,4);
      dut.imem[18]=lw(2,0,4);
      dut.imem[19]=addi(3,2,22);
      dut.imem[20]=sw(3,0,8);


      // ------------------------------------------------------
      // CORE 2 TEST PROGRAM
      // Tests subtraction.
      // ------------------------------------------------------

      dut.imem[32]=addi(1,0,100);
      dut.imem[33]=addi(2,0,58);
      dut.imem[34]=sub(3,1,2);
      dut.imem[35]=sw(3,0,12);


      // ------------------------------------------------------
      // CORE 3 TEST PROGRAM
      // Tests independent addition.
      // ------------------------------------------------------

      dut.imem[48]=addi(1,0,15);
      dut.imem[49]=addi(2,0,27);
      dut.imem[50]=add(3,1,2);
      dut.imem[51]=sw(3,0,24);


      // Hold reset for two rising edges, then release it.
      repeat(2) @(posedge clk);
      #1 reset=0;

      // Allow the cores to execute their programs.
      repeat(45) @(posedge clk);
      #1;


      // ------------------------------------------------------
      // EXPECTED RESULTS
      //
      // dmem[0] = 12 : Core 0 ADD result
      // dmem[1] = 20 : Core 1 stored value
      // dmem[2] = 42 : Core 1 LW followed by ADDI
      // dmem[3] = 42 : Core 2 SUB result
      // dmem[4] = 28 : Core 0 JAL link address
      // dmem[5] = 0  : Core 0 wrong-path register remains zero
      // dmem[6] = 42 : Core 3 ADD result
      // ------------------------------------------------------

      $display("\n--- FOUR-CORE RISC-V TEST RESULTS ---");

      check(0,12,"Core 0 ADD");
      check(1,20,"Core 1 SW source");
      check(2,42,"Core 1 LW + ADDI");
      check(3,42,"Core 2 SUB");
      check(4,28,"Core 0 JAL link");
      check(5,0,"Core 0 flushed instruction");
      check(6,42,"Core 3 ADD");


      // Final testbench summary.
      if(errors==0)
        $display("\nALL TESTS PASSED");
      else
        $display("\nTESTS FAILED: %0d error(s)",errors);

      $finish;
    end

endmodule
