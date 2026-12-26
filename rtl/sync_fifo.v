`timescale 1ns / 1ps
// Parameterized synchronous FIFO
//
// Single clock. Reset is synchronous and active high.
// Writes are ignored when the FIFO is full, reads are ignored when it is empty.
// When the FIFO is full and a read and a write arrive together, both happen:
// the read frees a slot in the same cycle, so no data is lost.
//
// dout is updated on the clock edge of a successful read and holds that word
// until the next successful read.

module sync_fifo #(
    parameter WIDTH = 8,
    parameter DEPTH = 8
) (
    input  wire                      clk,
    input  wire                      rst,
    input  wire                      wr_en,
    input  wire                      rd_en,
    input  wire [WIDTH-1:0]          din,
    output reg  [WIDTH-1:0]          dout,
    output wire                      full,
    output wire                      empty,
    output reg  [$clog2(DEPTH):0]    count
);

    localparam PTR_W = (DEPTH <= 2) ? 1 : $clog2(DEPTH);

    reg [WIDTH-1:0] mem [0:DEPTH-1];
    reg [PTR_W-1:0] wr_ptr;
    reg [PTR_W-1:0] rd_ptr;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    wire do_read  = rd_en && !empty;
    wire do_write = wr_en && (!full || do_read);

    // Pointer increment that wraps at DEPTH, so depths that are not powers of two work.
    function [PTR_W-1:0] next_ptr;
        input [PTR_W-1:0] ptr;
        begin
            if (ptr == DEPTH - 1)
                next_ptr = {PTR_W{1'b0}};
            else
                next_ptr = ptr + 1'b1;
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            wr_ptr <= {PTR_W{1'b0}};
            rd_ptr <= {PTR_W{1'b0}};
            count  <= 0;
            dout   <= {WIDTH{1'b0}};
        end else begin
            if (do_write) begin
                mem[wr_ptr] <= din;
                wr_ptr      <= next_ptr(wr_ptr);
            end

            if (do_read) begin
                dout   <= mem[rd_ptr];
                rd_ptr <= next_ptr(rd_ptr);
            end

            case ({do_write, do_read})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;  // both or neither
            endcase
        end
    end

endmodule
