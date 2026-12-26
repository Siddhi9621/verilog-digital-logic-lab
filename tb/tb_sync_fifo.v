// Self-checking testbench for sync_fifo.
// Uses DEPTH = 5 (not a power of two) to exercise pointer wrap-around.
// Checks reset state, fill to full, overflow protection, drain order (FIFO),
// underflow protection, simultaneous read/write, and wrap-around ordering.

`timescale 1ns / 1ps

module tb_sync_fifo;

    localparam WIDTH = 8;
    localparam DEPTH = 5;

    reg              clk = 1'b0;
    reg              rst;
    reg              wr_en;
    reg              rd_en;
    reg  [WIDTH-1:0] din;
    wire [WIDTH-1:0] dout;
    wire             full, empty;
    wire [$clog2(DEPTH):0] count;

    integer errors = 0;
    integer checks = 0;
    integer k;

    sync_fifo #(.WIDTH(WIDTH), .DEPTH(DEPTH)) dut (
        .clk(clk), .rst(rst), .wr_en(wr_en), .rd_en(rd_en),
        .din(din), .dout(dout), .full(full), .empty(empty), .count(count)
    );

    always #5 clk = ~clk;  // 100 MHz clock

    task expect_flags;
        input exp_full;
        input exp_empty;
        input integer exp_count;
        input [8*32-1:0] name;
        begin
            checks = checks + 1;
            if (full !== exp_full || empty !== exp_empty || count !== exp_count) begin
                errors = errors + 1;
                $display("FAIL %0s: full=%b empty=%b count=%0d (expected full=%b empty=%b count=%0d)",
                         name, full, empty, count, exp_full, exp_empty, exp_count);
            end
        end
    endtask

    task expect_dout;
        input [WIDTH-1:0] exp;
        input [8*32-1:0] name;
        begin
            checks = checks + 1;
            if (dout !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s: dout=%h (expected %h)", name, dout, exp);
            end
        end
    endtask

    // Drive inputs just after a rising edge, so they are stable before the next one.
    task write_word;
        input [WIDTH-1:0] value;
        begin
            @(posedge clk); #1;
            wr_en = 1'b1; rd_en = 1'b0; din = value;
            @(posedge clk); #1;
            wr_en = 1'b0;
        end
    endtask

    task read_word;
        begin
            @(posedge clk); #1;
            rd_en = 1'b1; wr_en = 1'b0;
            @(posedge clk); #1;
            rd_en = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("tb_sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        rst = 1'b1; wr_en = 1'b0; rd_en = 1'b0; din = 0;
        repeat (2) @(posedge clk); #1;
        expect_flags(1'b0, 1'b1, 0, "after reset");
        rst = 1'b0;

        // Fill the FIFO: A0 .. A4
        for (k = 0; k < DEPTH; k = k + 1)
            write_word(8'hA0 + k[7:0]);
        expect_flags(1'b1, 1'b0, DEPTH, "full after 5 writes");

        // Write while full must be ignored.
        write_word(8'hFF);
        expect_flags(1'b1, 1'b0, DEPTH, "write while full ignored");

        // Drain in order.
        for (k = 0; k < DEPTH; k = k + 1) begin
            read_word;
            expect_dout(8'hA0 + k[7:0], "drain order");
        end
        expect_flags(1'b0, 1'b1, 0, "empty after drain");
        expect_dout(8'hA4, "last word stays on dout");

        // Read while empty must not change state or dout.
        read_word;
        expect_flags(1'b0, 1'b1, 0, "read while empty ignored");
        expect_dout(8'hA4, "dout unchanged on underflow");

        // Simultaneous read and write on an empty FIFO behaves as a write.
        @(posedge clk); #1;
        wr_en = 1'b1; rd_en = 1'b1; din = 8'h11;
        @(posedge clk); #1;
        wr_en = 1'b0; rd_en = 1'b0;
        expect_flags(1'b0, 1'b0, 1, "simultaneous on empty writes");

        // Fill again, then simultaneous read and write while full: both happen.
        for (k = 0; k < DEPTH - 1; k = k + 1)
            write_word(8'h20 + k[7:0]);
        expect_flags(1'b1, 1'b0, DEPTH, "full again");

        @(posedge clk); #1;
        wr_en = 1'b1; rd_en = 1'b1; din = 8'h55;
        @(posedge clk); #1;
        wr_en = 1'b0; rd_en = 1'b0;
        expect_flags(1'b1, 1'b0, DEPTH, "simultaneous on full keeps count");
        expect_dout(8'h11, "simultaneous read returns oldest word");

        // Drain: 20..23 then 55, which proves the write during full was kept.
        for (k = 0; k < DEPTH - 1; k = k + 1) begin
            read_word;
            expect_dout(8'h20 + k[7:0], "wrap drain order");
        end
        read_word;
        expect_dout(8'h55, "word written while full is kept");
        expect_flags(1'b0, 1'b1, 0, "empty at end");

        // Synchronous reset clears the FIFO.
        write_word(8'h77);
        @(posedge clk); #1; rst = 1'b1;
        @(posedge clk); #1; rst = 1'b0;
        expect_flags(1'b0, 1'b1, 0, "reset clears fifo");

        if (errors == 0)
            $display("PASS tb_sync_fifo: %0d checks, 0 errors", checks);
        else
            $display("FAIL tb_sync_fifo: %0d checks, %0d errors", checks, errors);
        $finish;
    end

endmodule
