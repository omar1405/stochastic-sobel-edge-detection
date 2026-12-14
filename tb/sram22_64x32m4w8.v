// SPDX-License-Identifier: MIT
// Simulation model of the open SKY130 macro sram22_64x32m4w8: 64 words of 32
// bits, one port, byte write mask. The output keeps the last word that was read.
// The output delay is the typical one of the macro at 25 C and 1.80 V.
`timescale 1ns / 1ps
`default_nettype none
`ifdef VERILATOR
  `define SRAM_DELAY
`else
  `define SRAM_DELAY #3.1
`endif
module sram22_64x32m4w8 (
    input  wire        clk, rstb, ce, we,
    input  wire [3:0]  wmask,
    input  wire [5:0]  addr,
    input  wire [31:0] din,
    output reg  [31:0] dout
);
    reg [31:0] mem [0:63];
    integer i;
    always @(posedge clk) if (ce && rstb) begin
        if (we) begin
            for (i = 0; i < 4; i = i + 1)
                if (wmask[i]) mem[addr][8*i +: 8] <= din[8*i +: 8];
        end else
            dout <= `SRAM_DELAY mem[addr];
    end
endmodule
`default_nettype wire
