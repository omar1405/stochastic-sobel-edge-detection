// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// row_memory_sram: the two row delays of line_buffer_3x3, in single-port SRAM.
//
// Same behaviour as the two register arrays it replaces: a_out after a shift is
// the a_in of DEPTH shifts earlier, and likewise for b.
//
// A register array is read and written in every shift. A single-port macro can
// do one of the two, so a word holds two pixels of each row. Even shifts read a
// word and odd shifts write one:
//
//   shift 2k+1      write {a[2k], a[2k+1], b[2k], b[2k+1]} to word k
//   shift 2k+D-3    read word k
//   shift 2k+D-1    copy the macro output to a register
//   shift 2k+D      a_out <= a[2k];  shift 2k+D+1: a_out <= a[2k+1]
//
// with D = DEPTH, which must be odd. The memory needs (D-3)/2 words: 125 for
// 256-pixel rows, which is two 64 x 32 macros. The macro output goes straight to
// a register because it takes about 3 ns of the 4 ns clock.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps
`default_nettype none

module row_memory_sram #(
    parameter integer DW    = 8,         // pixel width, 1..8
    parameter integer DEPTH = 253        // delay in shifts: odd, 5..259
) (
    input  wire          clk,
    input  wire          rst_n,
    input  wire          shift,
    input  wire [DW-1:0] a_in,
    input  wire [DW-1:0] b_in,
    output reg  [DW-1:0] a_out,
    output reg  [DW-1:0] b_out
);
    localparam integer WORDS = (DEPTH - 3) / 2;
    localparam [6:0]   LAST  = WORDS[6:0] - 7'd1;

    reg           odd;                   // 0 read, 1 write
    reg  [6:0]    word;
    reg  [DW-1:0] a_hold, b_hold;        // first pixel of the pair being written
    reg           bank_q;                // macro that was read last
    reg  [31:0]   line [0:1];            // copies of the macro outputs
    reg           line_bank;

    wire [31:0]   din = {{(8-DW){1'b0}}, b_in, {(8-DW){1'b0}}, b_hold,
                         {(8-DW){1'b0}}, a_in, {(8-DW){1'b0}}, a_hold};
    wire [31:0]   dout [0:1];
    /* verilator lint_off UNUSEDSIGNAL */   // the upper bits of a byte when DW < 8
    wire [31:0]   pair = line[line_bank];
    /* verilator lint_on UNUSEDSIGNAL */

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            odd  <= 1'b0;
            word <= 7'd0;
        end else if (shift) begin
            odd <= !odd;
            if (odd) word <= (word == LAST) ? 7'd0 : word + 7'd1;
        end
    end

    always @(posedge clk) begin
        if (shift && !odd) begin
            a_hold    <= a_in;
            b_hold    <= b_in;
            bank_q    <= word[6];
            line_bank <= bank_q;
            a_out     <= pair[8 +: DW];
            b_out     <= pair[24 +: DW];
        end
        if (shift && odd) begin
            a_out <= pair[0 +: DW];
            b_out <= pair[16 +: DW];
        end
    end

    genvar g;
    generate
        for (g = 0; g < 2; g = g + 1) begin : g_bank
            if (g == 0 || WORDS > 64) begin : g_macro
                always @(posedge clk)
                    if (shift && !odd && bank_q == g) line[g] <= dout[g];
                sram22_64x32m4w8 u_sram (
                    .clk(clk), .rstb(1'b1), .ce(shift && word[6] == g), .we(odd), .wmask(4'hf),
                    .addr(word[5:0]), .din(din), .dout(dout[g]));
            end else begin : g_none
                assign dout[g] = 32'd0;
                always @(posedge clk) line[g] <= dout[g];
            end
        end
    endgenerate
endmodule

`default_nettype wire
