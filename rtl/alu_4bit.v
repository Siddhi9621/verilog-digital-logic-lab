`timescale 1ns / 1ps
// 4-bit ALU (combinational)
//
// opcode | operation
// -------+----------------
//  000   | result = a + b
//  001   | result = a - b
//  010   | result = a & b
//  011   | result = a | b
//  100   | result = a ^ b
//  101   | result = ~a
//  110   | result = a << 1
//  111   | result = a >> 1
//
// carry    : carry-out for ADD, borrow for SUB, bit shifted out for SHL/SHR
// overflow : signed (two's complement) overflow, only meaningful for ADD/SUB
// zero     : high when result is 4'b0000

module alu_4bit (
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire [2:0] opcode,
    output reg  [3:0] result,
    output reg        carry,
    output reg        overflow,
    output wire       zero
);

    localparam OP_ADD = 3'b000;
    localparam OP_SUB = 3'b001;
    localparam OP_AND = 3'b010;
    localparam OP_OR  = 3'b011;
    localparam OP_XOR = 3'b100;
    localparam OP_NOT = 3'b101;
    localparam OP_SHL = 3'b110;
    localparam OP_SHR = 3'b111;

    // 5-bit temporaries hold the carry or borrow bit.
    reg [4:0] sum;
    reg [4:0] diff;

    always @(*) begin
        // Defaults so every output is assigned on every path (no latches).
        result   = 4'b0000;
        carry    = 1'b0;
        overflow = 1'b0;
        sum      = {1'b0, a} + {1'b0, b};
        diff     = {1'b0, a} - {1'b0, b};

        case (opcode)
            OP_ADD: begin
                result   = sum[3:0];
                carry    = sum[4];
                // Overflow when both inputs have the same sign but the result does not.
                overflow = (a[3] == b[3]) && (sum[3] != a[3]);
            end
            OP_SUB: begin
                result   = diff[3:0];
                carry    = diff[4];  // borrow
                // Overflow when inputs have different signs and the result sign differs from a.
                overflow = (a[3] != b[3]) && (diff[3] != a[3]);
            end
            OP_AND: result = a & b;
            OP_OR:  result = a | b;
            OP_XOR: result = a ^ b;
            OP_NOT: result = ~a;
            OP_SHL: begin
                result = a << 1;
                carry  = a[3];
            end
            OP_SHR: begin
                result = a >> 1;
                carry  = a[0];
            end
            default: result = 4'b0000;
        endcase
    end

    assign zero = (result == 4'b0000);

endmodule
