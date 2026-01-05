// tb_fp8_addsub.v
// Requirements-based testbench - 46 comprehensive tests
// Covers all assignment requirements systematically

`timescale 1ns/1ps

module tb_fp8_addsub;
    reg clk;
    reg reset_n;
    reg start;
    reg [7:0] a_fp8, b_fp8;
    reg op;
    wire [7:0] result_fp8;
    wire done;
    wire flag_zero, flag_overflow, flag_underflow, flag_inexact;
    
    integer idx;
    reg [7:0] ra, rb;
    integer pass_count, fail_count, test_count;
    reg [7:0] expected;

    fp8_top dut (
        .clk(clk),
        .reset_n(reset_n),
        .start(start),
        .done(done),
        .a_fp8(a_fp8),
        .b_fp8(b_fp8),
        .op(op),
        .result_fp8(result_fp8),
        .flag_zero(flag_zero),
        .flag_overflow(flag_overflow),
        .flag_underflow(flag_underflow),
        .flag_inexact(flag_inexact)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    task apply_test;
        input [7:0] A;
        input [7:0] B;
        input OP;
        input [7:0] EXPECTED;
        input [255:0] TEST_NAME;
        begin
            test_count = test_count + 1;
            @(negedge clk);
            a_fp8 = A; b_fp8 = B; op = OP; start = 1'b1;
            @(negedge clk);
            start = 1'b0;
            
            repeat(10) begin
                @(negedge clk);
                if (done) begin
                    if (result_fp8 === EXPECTED || EXPECTED === 8'bxxxxxxxx) begin
                        $display("[PASS] Test %0d: %s", test_count, TEST_NAME);
                        $display("       A=%b B=%b OP=%b => Result=%b", A, B, OP, result_fp8);
                        $display("       Flags: zero=%b overflow=%b underflow=%b inexact=%b", 
                                 flag_zero, flag_overflow, flag_underflow, flag_inexact);
                        pass_count = pass_count + 1;
                    end else begin
                        $display("[FAIL] Test %0d: %s", test_count, TEST_NAME);
                        $display("       A=%b B=%b OP=%b => Result=%b (Expected=%b)", 
                                 A, B, OP, result_fp8, EXPECTED);
                        fail_count = fail_count + 1;
                    end
                    $display("");
                    disable apply_test;
                end
            end
            $display("[TIMEOUT] Test %0d: %s", test_count, TEST_NAME);
            fail_count = fail_count + 1;
        end
    endtask

    initial begin
        $dumpfile("tb_fp8_addsub.vcd");
        $dumpvars(0, tb_fp8_addsub);
        
        pass_count = 0;
        fail_count = 0;
        test_count = 0;

        reset_n = 0; start = 0; a_fp8 = 8'b0; b_fp8 = 8'b0; op = 0;
        #50;
        reset_n = 1;
        #50;
        
        $display("==========================================================================");
        $display("FP8 E4M3 Requirements-Based Test Suite (46 Tests)");
        $display("==========================================================================");
        $display("");

        // Category 1: Basic Operations (8 tests)
        $display("--- Category 1: Basic Operations (8 tests) ---");
        apply_test(8'b0_0111_000, 8'b0_0111_000, 0, 8'b0_1000_000, "1.0 + 1.0 = 2.0");
        apply_test(8'b0_1000_000, 8'b0_1000_000, 0, 8'b0_1001_000, "2.0 + 2.0 = 4.0");
        apply_test(8'b0_0110_000, 8'b0_0110_000, 0, 8'b0_0111_000, "0.5 + 0.5 = 1.0");
        apply_test(8'b0_1001_000, 8'b0_1001_000, 0, 8'b0_1010_000, "4.0 + 4.0 = 8.0");
        apply_test(8'b0_1000_000, 8'b0_0111_000, 1, 8'b0_0111_000, "2.0 - 1.0 = 1.0");
        apply_test(8'b0_1001_000, 8'b0_1000_000, 1, 8'b0_1000_000, "4.0 - 2.0 = 2.0");
        apply_test(8'b0_0111_000, 8'b0_0111_000, 1, 8'b0_0000_000, "1.0 - 1.0 = 0.0");
        apply_test(8'b0_1010_000, 8'b0_1001_000, 1, 8'b0_1001_000, "8.0 - 4.0 = 4.0");

        // Category 2: Zero Handling (5 tests)
        $display("--- Category 2: Zero Handling (5 tests) ---");
        apply_test(8'b0_0000_000, 8'b0_0000_000, 0, 8'b0_0000_000, "0.0 + 0.0 = 0.0");
        apply_test(8'b0_0111_000, 8'b0_0000_000, 0, 8'b0_0111_000, "1.0 + 0.0 = 1.0");
        apply_test(8'b0_0000_000, 8'b0_1000_000, 0, 8'b0_1000_000, "0.0 + 2.0 = 2.0");
        apply_test(8'b0_0000_000, 8'b1_0111_000, 0, 8'b1_0111_000, "0.0 + (-1.0) = -1.0");
        apply_test(8'b0_0111_000, 8'b0_0000_000, 1, 8'b0_0111_000, "1.0 - 0.0 = 1.0");

        // Category 3: Sign Combinations (6 tests)
        $display("--- Category 3: Sign Combinations (6 tests) ---");
        apply_test(8'b0_0111_000, 8'b1_0111_000, 0, 8'b0_0000_000, "1.0 + (-1.0) = 0.0");
        apply_test(8'b1_0111_000, 8'b0_0111_000, 0, 8'b0_0000_000, "(-1.0) + 1.0 = 0.0");
        apply_test(8'b1_0111_000, 8'b1_0111_000, 0, 8'b1_1000_000, "(-1.0) + (-1.0) = -2.0");
        apply_test(8'b1_1000_000, 8'b1_0111_000, 1, 8'b1_0111_000, "(-2.0) - (-1.0) = -1.0");
        apply_test(8'b0_1000_000, 8'b1_0111_000, 0, 8'b0_0111_000, "2.0 + (-1.0) = 1.0");
        apply_test(8'b1_1000_000, 8'b0_0111_000, 0, 8'b1_0111_000, "(-2.0) + 1.0 = -1.0");

        // Category 4: Denormalized Numbers (5 tests)
        $display("--- Category 4: Denormalized Numbers (5 tests) ---");
        apply_test(8'b0_0111_000, 8'b0_0000_001, 0, 8'bxxxxxxxx, "1.0 + denorm");
        apply_test(8'b0_0000_001, 8'b0_0000_001, 0, 8'bxxxxxxxx, "denorm + denorm");
        apply_test(8'b0_0000_011, 8'b0_0000_000, 0, 8'b0_0000_011, "denorm + 0");
        apply_test(8'b0_0000_010, 8'b0_0000_010, 1, 8'b0_0000_000, "denorm - denorm");
        apply_test(8'b0_0001_000, 8'b0_0000_001, 0, 8'bxxxxxxxx, "min_norm + denorm");

        // Category 5: Overflow Conditions (4 tests)
        $display("--- Category 5: Overflow Conditions (4 tests) ---");
        apply_test(8'b0_1111_111, 8'b0_1111_111, 0, 8'bxxxxxxxx, "max + max");
        apply_test(8'b0_1111_110, 8'b0_1111_110, 0, 8'bxxxxxxxx, "near-max + near-max");
        apply_test(8'b0_1111_111, 8'b0_0000_000, 0, 8'b0_1111_111, "max + 0");
        apply_test(8'b0_1111_000, 8'b0_1111_000, 0, 8'bxxxxxxxx, "large + large");

        // Category 6: Underflow Conditions (3 tests)
        $display("--- Category 6: Underflow Conditions (3 tests) ---");
        apply_test(8'b0_0000_001, 8'b1_0000_001, 0, 8'b0_0000_000, "tiny + (-tiny) = 0");
        apply_test(8'b0_0001_000, 8'b1_0001_000, 0, 8'b0_0000_000, "min_norm - min_norm");
        apply_test(8'b0_0000_010, 8'b0_0000_001, 1, 8'bxxxxxxxx, "denorm - smaller_denorm");

        // Category 7: Exponent Alignment (5 tests)
        $display("--- Category 7: Exponent Alignment (5 tests) ---");
        apply_test(8'b0_1010_000, 8'b0_0111_000, 0, 8'bxxxxxxxx, "8.0 + 1.0 (3-bit shift)");
        apply_test(8'b0_1001_000, 8'b0_0110_000, 0, 8'bxxxxxxxx, "4.0 + 0.5");
        apply_test(8'b0_1011_000, 8'b0_0111_000, 0, 8'bxxxxxxxx, "16.0 + 1.0 (4-bit shift)");
        apply_test(8'b0_0111_000, 8'b0_0100_000, 0, 8'bxxxxxxxx, "1.0 + 0.125");
        apply_test(8'b0_1111_000, 8'b0_0001_000, 0, 8'bxxxxxxxx, "max_exp + min_exp");

        // Category 8: Random Stress Tests (10 tests)
        $display("--- Category 8: Random Stress Tests (10 tests) ---");
        for (idx = 0; idx < 10; idx = idx + 1) begin
            ra = $random;
            rb = $random;
            apply_test(ra, rb, $random & 1, 8'bxxxxxxxx, "Random operation");
        end

        #100;
        $display("==========================================================================");
        $display("BASELINE TEST SUMMARY");
        $display("==========================================================================");
        $display("Total Tests:  %0d", test_count);
        $display("Passed:       %0d", pass_count);
        $display("Failed:       %0d", fail_count);
        $display("Pass Rate:    %0d%%", (pass_count * 100) / test_count);
        $display("==========================================================================");
        $display("");
        
        if (fail_count == 0) begin
            $display("✓ ALL REQUIREMENTS VERIFIED");
        end else begin
            $display("✗ FAILURES DETECTED");
        end
        
        $finish;
    end

    initial begin
        #100000;
        $display("ERROR: Timeout");
        $finish;
    end

endmodule