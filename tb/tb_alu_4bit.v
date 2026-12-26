// Self-checking testbench for alu_4bit.
// Directed cases cover each operation, carry, borrow, signed overflow,
// and the zero flag. A sweep then checks ADD and the logic operations
// for every combination of a and b against a reference computed in the testbench.

`timescale 1ns / 1ps

module tb_alu_4bit;

    reg  [3:0] a, b;
    reg  [2:0] opcode;
    wire [3:0] result;
    wire       carry, overflow, zero;

    integer errors = 0;
    integer checks = 0;
    integer i, j;
    reg [4:0] expected;

    alu_4bit dut (
        .a(a), .b(b), .opcode(opcode),
        .result(result), .carry(carry), .overflow(overflow), .zero(zero)
    );

    task check;
        input [3:0] exp_result;
        input       exp_carry;
        input       exp_overflow;
        input [8*32-1:0] name;
        begin
            #1;
            checks = checks + 1;
            if (result !== exp_result || carry !== exp_carry ||
                overflow !== exp_overflow || zero !== (exp_result == 4'b0000)) begin
                errors = errors + 1;
                $display("FAIL %0s: a=%b b=%b op=%b -> result=%b carry=%b ovf=%b zero=%b (expected result=%b carry=%b ovf=%b)",
                         name, a, b, opcode, result, carry, overflow, zero,
                         exp_result, exp_carry, exp_overflow);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_alu_4bit.vcd");
        $dumpvars(0, tb_alu_4bit);

        // ADD
        a = 4'd3;  b = 4'd4;  opcode = 3'b000; check(4'd7,  1'b0, 1'b0, "add 3+4");
        a = 4'd15; b = 4'd1;  opcode = 3'b000; check(4'd0,  1'b1, 1'b0, "add 15+1 carry");
        a = 4'd7;  b = 4'd1;  opcode = 3'b000; check(4'd8,  1'b0, 1'b1, "add 7+1 signed overflow");
        a = 4'd8;  b = 4'd8;  opcode = 3'b000; check(4'd0,  1'b1, 1'b1, "add -8+-8 overflow");

        // SUB
        a = 4'd9;  b = 4'd4;  opcode = 3'b001; check(4'd5,  1'b0, 1'b1, "sub 9-4 signed overflow");
        a = 4'd5;  b = 4'd5;  opcode = 3'b001; check(4'd0,  1'b0, 1'b0, "sub 5-5 zero");
        a = 4'd3;  b = 4'd5;  opcode = 3'b001; check(4'b1110, 1'b1, 1'b0, "sub 3-5 borrow");
        a = 4'd8;  b = 4'd1;  opcode = 3'b001; check(4'd7,  1'b0, 1'b1, "sub -8-1 overflow");

        // Logic
        a = 4'b1100; b = 4'b1010; opcode = 3'b010; check(4'b1000, 1'b0, 1'b0, "and");
        a = 4'b1100; b = 4'b1010; opcode = 3'b011; check(4'b1110, 1'b0, 1'b0, "or");
        a = 4'b1100; b = 4'b1010; opcode = 3'b100; check(4'b0110, 1'b0, 1'b0, "xor");
        a = 4'b1100; b = 4'b0000; opcode = 3'b101; check(4'b0011, 1'b0, 1'b0, "not");
        a = 4'b1111; b = 4'b0000; opcode = 3'b101; check(4'b0000, 1'b0, 1'b0, "not zero");

        // Shifts
        a = 4'b1011; b = 4'b0000; opcode = 3'b110; check(4'b0110, 1'b1, 1'b0, "shl");
        a = 4'b0011; b = 4'b0000; opcode = 3'b110; check(4'b0110, 1'b0, 1'b0, "shl no carry");
        a = 4'b1011; b = 4'b0000; opcode = 3'b111; check(4'b0101, 1'b1, 1'b0, "shr");

        // Exhaustive sweep of ADD, AND, OR, XOR over all 256 input pairs.
        for (i = 0; i < 16; i = i + 1) begin
            for (j = 0; j < 16; j = j + 1) begin
                a = i[3:0]; b = j[3:0];

                opcode = 3'b000; expected = i + j;
                check(expected[3:0], expected[4],
                      (a[3] == b[3]) && (expected[3] != a[3]), "sweep add");

                opcode = 3'b010; check(a & b, 1'b0, 1'b0, "sweep and");
                opcode = 3'b011; check(a | b, 1'b0, 1'b0, "sweep or");
                opcode = 3'b100; check(a ^ b, 1'b0, 1'b0, "sweep xor");
            end
        end

        if (errors == 0)
            $display("PASS tb_alu_4bit: %0d checks, 0 errors", checks);
        else
            $display("FAIL tb_alu_4bit: %0d checks, %0d errors", checks, errors);
        $finish;
    end

endmodule
