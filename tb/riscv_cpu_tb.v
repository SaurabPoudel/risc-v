// ============================================================================
// Testbench: riscv_cpu_tb
// Description: Comprehensive testbench for the single-cycle RISC-V CPU.
//              - Generates clock and reset
//              - Loads test program via program.hex
//              - Monitors key signals each cycle
//              - After execution, checks register and memory values
//              - Reports PASS/FAIL for each test
//              - Dumps VCD for GTKWave viewing
//
// Test program exercises:
//   ADDI, ADD, SUB, AND, OR, XOR, SLT, LUI, SW, LW, BEQ, BNE, JAL
// ============================================================================

`timescale 1ns / 1ps

module riscv_cpu_tb;

    // ---- Clock and Reset ----
    reg clk;
    reg reset;

    // Instantiate the CPU
    riscv_cpu uut (
        .clk  (clk),
        .reset(reset)
    );

    // ---- Clock Generation: 10 ns period (100 MHz) ----
    initial clk = 0;
    always #5 clk = ~clk;

    // ---- Test counters ----
    integer pass_count;
    integer fail_count;
    integer total_tests;

    // ---- Task: Check register value ----
    task check_reg;
        input [4:0]  reg_num;
        input [31:0] expected;
        input [255:0] test_name;  // Wide string for test description
        begin
            total_tests = total_tests + 1;
            if (uut.u_regfile.registers[reg_num] === expected) begin
                $display("[PASS] %0s: x%0d = 0x%08h (expected 0x%08h)",
                         test_name, reg_num, uut.u_regfile.registers[reg_num], expected);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s: x%0d = 0x%08h (expected 0x%08h)",
                         test_name, reg_num, uut.u_regfile.registers[reg_num], expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ---- Task: Check memory value ----
    task check_mem;
        input [31:0] word_addr;
        input [31:0] expected;
        input [255:0] test_name;
        begin
            total_tests = total_tests + 1;
            if (uut.u_dmem.mem[word_addr] === expected) begin
                $display("[PASS] %0s: mem[%0d] = 0x%08h (expected 0x%08h)",
                         test_name, word_addr, uut.u_dmem.mem[word_addr], expected);
                pass_count = pass_count + 1;
            end else begin
                $display("[FAIL] %0s: mem[%0d] = 0x%08h (expected 0x%08h)",
                         test_name, word_addr, uut.u_dmem.mem[word_addr], expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ---- Main test sequence ----
    initial begin
        // VCD dump for GTKWave
        $dumpfile("riscv_cpu.vcd");
        $dumpvars(0, riscv_cpu_tb);

        // Initialize counters
        pass_count  = 0;
        fail_count  = 0;
        total_tests = 0;

        $display("============================================================");
        $display("  RISC-V Single-Cycle CPU Testbench");
        $display("============================================================");

        // ---- Apply reset ----
        reset = 1;
        #20;
        reset = 0;

        $display("\n--- Cycle-by-cycle execution ---");

        // ---- Run the CPU for enough cycles ----
        // Our test program has ~18 instructions; run 25 cycles to be safe
        repeat (25) begin
            @(posedge clk);
            #1; // Small delay to let combinational logic settle
            $display("  PC=0x%08h  Inst=0x%08h  ALU=0x%08h  Zero=%b",
                     uut.pc_current, uut.instruction, uut.alu_result, uut.zero);
        end

        $display("\n--- Register File State ---");
        // Display first 16 registers for inspection
        begin : reg_dump
            integer i;
            for (i = 0; i < 16; i = i + 1) begin
                $display("  x%02d = 0x%08h", i, uut.u_regfile.registers[i]);
            end
        end

        // ================================================================
        // Verification checks
        // ================================================================
        $display("\n============================================================");
        $display("  Verification Results");
        $display("============================================================");

        // Test program expected results (see program.hex and assembly listing):
        //
        //  Addr  Instruction          Operation                Expected Result
        //  0x00  ADDI x1, x0, 10      x1 = 0 + 10             x1 = 10
        //  0x04  ADDI x2, x0, 20      x2 = 0 + 20             x2 = 20
        //  0x08  ADD  x3, x1, x2      x3 = 10 + 20            x3 = 30
        //  0x0C  SUB  x4, x2, x1      x4 = 20 - 10            x4 = 10
        //  0x10  AND  x5, x1, x2      x5 = 10 & 20            x5 = 0  (0b01010 & 0b10100 = 0)
        //  0x14  OR   x6, x1, x2      x6 = 10 | 20            x6 = 30 (0b01010 | 0b10100 = 0b11110)
        //  0x18  XOR  x7, x1, x2      x7 = 10 ^ 20            x7 = 30 (0b01010 ^ 0b10100 = 0b11110)
        //  0x1C  SLT  x8, x1, x2      x8 = (10 < 20) ? 1 : 0  x8 = 1
        //  0x20  LUI  x9, 0x12345     x9 = 0x12345000         x9 = 0x12345000
        //  0x24  ADDI x10, x0, -1     x10 = 0xFFFFFFFF        x10 = 0xFFFFFFFF
        //  0x28  SLTI x11, x10, 0     x11 = (-1 < 0) ? 1 : 0  x11 = 1
        //  0x2C  SW   x3, 0(x0)       mem[0] = 30             mem[0] = 30
        //  0x30  SW   x4, 4(x0)       mem[1] = 10             mem[1] = 10
        //  0x34  LW   x12, 0(x0)      x12 = mem[0]            x12 = 30
        //  0x38  LW   x13, 4(x0)      x13 = mem[1]            x13 = 10
        //  0x3C  BEQ  x12, x3, +8     12==3 (30==30) → skip 1 instruction (jump to 0x44)
        //  0x40  ADDI x14, x0, 99     SKIPPED (branch taken)
        //  0x44  ADDI x15, x0, 42     x15 = 42
        //  0x48  BNE  x1, x2, +8      1!=2 (10!=20) → taken → jump to 0x50
        //  0x4C  ADDI x14, x0, 88     SKIPPED (branch taken)
        //  0x50  ADDI x14, x0, 77     x14 = 77
        //  0x54  JAL  x20, +8         x20 = PC+4 = 0x58, jump to 0x5C
        //  0x58  ADDI x21, x0, 111    SKIPPED (jumped over)
        //  0x5C  ADDI x22, x0, 55     x22 = 55

        // --- Arithmetic ---
        check_reg(5'd1,  32'd10,        "ADDI x1, x0, 10");
        check_reg(5'd2,  32'd20,        "ADDI x2, x0, 20");
        check_reg(5'd3,  32'd30,        "ADD  x3, x1, x2");
        check_reg(5'd4,  32'd10,        "SUB  x4, x2, x1");
        check_reg(5'd5,  32'd0,         "AND  x5, x1, x2");
        check_reg(5'd6,  32'd30,        "OR   x6, x1, x2");
        check_reg(5'd7,  32'd30,        "XOR  x7, x1, x2");
        check_reg(5'd8,  32'd1,         "SLT  x8, x1, x2");

        // --- LUI ---
        check_reg(5'd9,  32'h12345000,  "LUI  x9, 0x12345");

        // --- Negative immediate ---
        check_reg(5'd10, 32'hFFFFFFFF,  "ADDI x10, x0, -1");

        // --- SLTI with negative ---
        check_reg(5'd11, 32'd1,         "SLTI x11, x10, 0");

        // --- Memory ---
        check_mem(0,  32'd30,           "SW x3, 0(x0)");
        check_mem(1,  32'd10,           "SW x4, 4(x0)");
        check_reg(5'd12, 32'd30,        "LW x12, 0(x0)");
        check_reg(5'd13, 32'd10,        "LW x13, 4(x0)");

        // --- BEQ (taken: skip x14=99) ---
        check_reg(5'd15, 32'd42,        "BEQ taken, ADDI x15");

        // --- BNE (taken: skip x14=88) ---
        check_reg(5'd14, 32'd77,        "BNE taken, ADDI x14=77");

        // --- JAL ---
        check_reg(5'd20, 32'h00000058,  "JAL x20 link addr");
        check_reg(5'd22, 32'd55,        "JAL target ADDI x22");

        // --- x0 must be zero ---
        check_reg(5'd0, 32'd0,          "x0 always zero");

        // --- x21 should NOT have been written (JAL skipped over it) ---
        check_reg(5'd21, 32'd0,         "x21 not written (JAL skip)");

        // ================================================================
        // Summary
        // ================================================================
        $display("\n============================================================");
        $display("  Test Summary: %0d PASSED, %0d FAILED out of %0d tests",
                 pass_count, fail_count, total_tests);
        $display("============================================================");

        if (fail_count == 0)
            $display("  >>> ALL TESTS PASSED <<<");
        else
            $display("  >>> SOME TESTS FAILED <<<");

        $display("");
        #100;
        $finish;
    end

endmodule
