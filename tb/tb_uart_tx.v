// Self-checking testbench for uart_tx.
// CLKS_PER_BIT is set to 8 so the simulation is short. The testbench waits for
// the falling edge that begins the start bit, then samples tx in the middle of
// each bit period, the same way a UART receiver samples. It checks the start
// bit, 8 data bits LSB first, the stop bit, and tx_busy. It also checks that a
// tx_start pulse while busy does not disturb the frame in progress.

`timescale 1ns / 1ps

module tb_uart_tx;

    localparam CLK_FREQ     = 800;
    localparam BAUD_RATE    = 100;   // CLKS_PER_BIT = 8
    localparam CLKS_PER_BIT = CLK_FREQ / BAUD_RATE;
    localparam CLK_PERIOD   = 10;    // ns
    localparam BIT_TIME     = CLKS_PER_BIT * CLK_PERIOD;

    reg        clk = 1'b0;
    reg        rst;
    reg        tx_start;
    reg  [7:0] tx_data;
    wire       tx;
    wire       tx_busy;

    integer errors = 0;
    integer checks = 0;
    integer b;
    reg [7:0] received;

    uart_tx #(.CLK_FREQ(CLK_FREQ), .BAUD_RATE(BAUD_RATE)) dut (
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .tx_busy(tx_busy)
    );

    always #(CLK_PERIOD / 2) clk = ~clk;

    task check_bit;
        input exp;
        input [8*32-1:0] name;
        begin
            checks = checks + 1;
            if (tx !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s: tx=%b (expected %b) at %0t", name, tx, exp, $time);
            end
        end
    endtask

    task check_busy;
        input exp;
        input [8*32-1:0] name;
        begin
            checks = checks + 1;
            if (tx_busy !== exp) begin
                errors = errors + 1;
                $display("FAIL %0s: tx_busy=%b (expected %b) at %0t", name, tx_busy, exp, $time);
            end
        end
    endtask

    // Send one byte and decode the frame by sampling mid-bit.
    task send_and_check;
        input [7:0] value;
        input       disturb;  // pulse tx_start again during the frame
        begin
            @(posedge clk); #1;
            tx_start = 1'b1; tx_data = value;
            @(posedge clk); #1;
            tx_start = 1'b0;

            // Start bit begins with the first falling edge of tx.
            @(negedge tx);
            #(BIT_TIME / 2);
            check_bit(1'b0, "start bit");
            check_busy(1'b1, "busy during start bit");

            if (disturb) begin
                // Ask for a different byte while the frame is in progress.
                tx_start = 1'b1; tx_data = 8'h00;
                #(CLK_PERIOD);
                tx_start = 1'b0;
            end

            for (b = 0; b < 8; b = b + 1) begin
                #(BIT_TIME);
                received[b] = tx;
                check_bit(value[b], "data bit");
            end

            #(BIT_TIME);
            check_bit(1'b1, "stop bit");
            check_busy(1'b1, "busy during stop bit");

            // Move past the end of the stop bit.
            #(BIT_TIME / 2 + CLK_PERIOD);
            check_bit(1'b1, "idle after stop");
            check_busy(1'b0, "not busy after frame");

            checks = checks + 1;
            if (received !== value) begin
                errors = errors + 1;
                $display("FAIL decoded %h, expected %h", received, value);
            end else begin
                $display("  sent %h, decoded %h", value, received);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_uart_tx.vcd");
        $dumpvars(0, tb_uart_tx);

        rst = 1'b1; tx_start = 1'b0; tx_data = 8'h00;
        repeat (3) @(posedge clk); #1;
        check_bit(1'b1, "tx idle high during reset");
        rst = 1'b0;
        repeat (2) @(posedge clk); #1;
        check_busy(1'b0, "not busy while idle");

        send_and_check(8'h55, 1'b0);  // alternating bits
        send_and_check(8'hA3, 1'b0);
        send_and_check(8'h00, 1'b0);
        send_and_check(8'hFF, 1'b0);
        send_and_check(8'h4B, 1'b1);  // tx_start pulse during the frame is ignored

        if (errors == 0)
            $display("PASS tb_uart_tx: %0d checks, 0 errors", checks);
        else
            $display("FAIL tb_uart_tx: %0d checks, %0d errors", checks, errors);
        $finish;
    end

    // Safety timeout.
    initial begin
        #100000;
        $display("FAIL tb_uart_tx: timeout");
        $finish;
    end

endmodule
