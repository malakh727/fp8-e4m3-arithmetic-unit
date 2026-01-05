// fp8_addsub.v
// FP8 E4M3 adder/subtractor

module fp8_addsub (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        start,
    input  wire        op,          // 0:add, 1:sub
    input  wire [7:0]  a_fp8,
    input  wire [7:0]  b_fp8,
    output reg  [7:0]  result_fp8,
    output reg         done,
    output reg         flag_zero,
    output reg         flag_overflow,
    output reg         flag_underflow,
    output reg         flag_inexact
);

    // ---------------- Internal signals ----------------
    reg sign_a, sign_b, sign_res;
    reg [3:0] exp_a, exp_b, exp_big;
    reg [4:0] man_a, man_b;          // includes hidden bit
    reg [8:0] sig_a, sig_b;          // aligned significands
    reg [9:0] sum;                   // extra bit for carry
    reg [4:0] res_exp;               // INCREASED TO 5 BITS to detect overflow
    reg [4:0] res_man;
    integer i;

    // ---------------- Bitwise adder ----------------
    task add10;
        input  [9:0] x, y;
        output [9:0] s;
        reg c;
        integer k;
        begin
            c = 0;
            for (k = 0; k < 10; k = k + 1) begin
                s[k] = x[k] ^ y[k] ^ c;
                c = (x[k] & y[k]) | (x[k] & c) | (y[k] & c);
            end
        end
    endtask

    // ---------------- Bitwise subtractor ----------------
    task sub10;
        input  [9:0] x, y;
        output [9:0] d;
        reg b;
        integer k;
        begin
            b = 0;
            for (k = 0; k < 10; k = k + 1) begin
                d[k] = x[k] ^ y[k] ^ b;
                b = (~x[k] & (y[k] | b)) | (y[k] & b);
            end
        end
    endtask

    // ---------------- Main Logic ----------------
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            result_fp8    <= 8'b0;
            done           <= 1'b0;
            flag_zero      <= 1'b0;
            flag_overflow  <= 1'b0;
            flag_underflow <= 1'b0;
            flag_inexact   <= 1'b0;
        end else begin
            done           <= 1'b0;
            flag_zero      <= 1'b0;
            flag_overflow  <= 1'b0;
            flag_underflow <= 1'b0;
            flag_inexact   <= 1'b0;

            if (start) begin
                // ---------- Field extraction ----------
                sign_a = a_fp8[7];
                sign_b = b_fp8[7] ^ op;
                exp_a  = a_fp8[6:3];
                exp_b  = b_fp8[6:3];

                man_a = (exp_a == 0) ? {1'b0, a_fp8[2:0]} : {1'b1, a_fp8[2:0]};
                man_b = (exp_b == 0) ? {1'b0, b_fp8[2:0]} : {1'b1, b_fp8[2:0]};

                // ---------- Zero shortcuts ----------
                if (a_fp8[6:0] == 7'b0 && b_fp8[6:0] == 7'b0) begin
                    result_fp8 <= {sign_a & sign_b, 7'b0};
                    flag_zero <= 1'b1;
                    done <= 1'b1;
                end else if (a_fp8[6:0] == 7'b0) begin
                    result_fp8 <= {sign_b, b_fp8[6:0]};
                    done <= 1'b1;
                end else if (b_fp8[6:0] == 7'b0) begin
                    result_fp8 <= {sign_a, a_fp8[6:0]};
                    done <= 1'b1;
                end else begin
                    // ---------- Exponent alignment ----------
                    if (exp_a >= exp_b) begin
                        exp_big = exp_a;
                        sig_a = {man_a, 5'b0};
                        sig_b = {man_b, 5'b0} >> (exp_a - exp_b);
                        sign_res = sign_a;
                    end else begin
                        exp_big = exp_b;
                        sig_a = {man_a, 5'b0} >> (exp_b - exp_a);
                        sig_b = {man_b, 5'b0};
                        sign_res = sign_b;
                    end

                    // ---------- Add / Sub ----------
                    if (sign_a == sign_b) begin
                        add10({1'b0,sig_a},{1'b0,sig_b},sum);
                    end else begin
                        if (sig_a >= sig_b) begin
                            sub10({1'b0,sig_a},{1'b0,sig_b},sum);
                        end else begin
                            sub10({1'b0,sig_b},{1'b0,sig_a},sum);
                            sign_res = ~sign_res;
                        end
                    end

                    // ---------- Post-calculation Processing ----------
                    if (sum == 10'b0) begin
                        result_fp8 <= 8'b0;
                        flag_zero <= 1'b1;
                    end else begin
                        // ---------- Normalization ----------
                        if (sum[9]) begin // Carry out
                            res_man = sum[9:5];
                            res_exp = {1'b0, exp_big} + 5'd1;
                        end else begin
                            res_man = sum[8:4];
                            res_exp = {1'b0, exp_big};
                            // Normalize left
                            while (res_man[4] == 1'b0 && res_exp > 0) begin
                                res_man = res_man << 1;
                                res_exp = res_exp - 5'd1;
                            end
                        end

                        // ---------- Packing and Saturation Logic ----------
                        if (res_exp >= 5'd15) begin 
                            // OVERFLOW: Saturate to Max E4M3 (1110 exponent)
                            result_fp8 <= {sign_res, 4'b1110, 3'b111}; 
                            flag_overflow <= 1'b1;
                        end else if (res_exp == 0 && res_man[4] == 0) begin
                            // UNDERFLOW: Result is smaller than min denormal
                            result_fp8 <= {sign_res, 7'b0};
                            flag_underflow <= 1'b1;
                            flag_zero <= 1'b1;
                        end else begin
                            // NORMAL or DENORMAL result
                            result_fp8 <= {sign_res, res_exp[3:0], res_man[3:1]};
                        end
                    end
                    done <= 1'b1;
                end
            end
        end
    end
endmodule