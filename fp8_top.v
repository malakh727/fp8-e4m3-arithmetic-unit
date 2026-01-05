// fp8_top.v
// Top-level integration for FP8 arithmetic unit
// FP8 format: [7] sign | [6:3] exponent (bias=7) | [2:0] mantissa

module fp8_top (
    // Clock and reset
    input wire clk,
    input wire reset_n,           // Active-low reset
    
    // Control signals
    input wire start,             // Start operation (pulse or level)
    output reg done,              // Operation complete
    
    // Input operands
    input wire [7:0] a_fp8,       // Operand A (FP8 format)
    input wire [7:0] b_fp8,       // Operand B (FP8 format)
    input wire op,                // Operation: 0=add, 1=sub
    
    // Output result
    output reg [7:0] result_fp8,  // Result in FP8 format
    
    // Status flags
    output reg flag_zero,         // Result is zero
    output reg flag_overflow,     // Exponent overflow (result clamped)
    output reg flag_underflow,    // Exponent underflow (denorm or flush-to-zero)
    output reg flag_inexact       // Rounding occurred
);

    // Internal wires to connect to fp8_addsub
    wire [7:0] addsub_result;
    wire addsub_done;
    wire addsub_zero;
    wire addsub_overflow;
    wire addsub_underflow;
    wire addsub_inexact;
    
    // CRITICAL: Ensure outputs are properly driven as 'reg' type
    // The assignment specification requires 'output reg' for all outputs

    // Instantiate the FP8 add/sub unit
    fp8_addsub u_addsub (
        .clk(clk),
        .reset_n(reset_n),
        .start(start),
        .a_fp8(a_fp8),
        .b_fp8(b_fp8),
        .op(op),
        .result_fp8(addsub_result),
        .done(addsub_done),
        .flag_zero(addsub_zero),
        .flag_overflow(addsub_overflow),
        .flag_underflow(addsub_underflow),
        .flag_inexact(addsub_inexact)
    );

    // Pass through outputs from addsub module
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            result_fp8 <= 8'b0;
            done <= 1'b0;
            flag_zero <= 1'b0;
            flag_overflow <= 1'b0;
            flag_underflow <= 1'b0;
            flag_inexact <= 1'b0;
        end else begin
            // Register outputs for better timing
            result_fp8 <= addsub_result;
            done <= addsub_done;
            flag_zero <= addsub_zero;
            flag_overflow <= addsub_overflow;
            flag_underflow <= addsub_underflow;
            flag_inexact <= addsub_inexact;
        end
    end

endmodule