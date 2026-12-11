// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// sc_filter3x3
//   Streaming stochastic-computing 3x3 filter: line_buffer_3x3 + sc_core3x3.
//   Same pixel-stream interface as the binary filters (median3x3, ...), so SC
//   and binary stages can be chained in any order.
//
//   Rate: one pixel every K = T/P cycles at most. Keep s_valid low for at
//   least K-1 cycles after each accepted pixel, and leave at least
//   (IMG_W+1)*K idle cycles between frames (the line buffer flushes the last
//   row at the same pace). The output stream follows the same rule, so the
//   next SC stage can take it directly.
//
//   Latency: the window centred on pixel n starts after pixel n+IMG_W+1 has
//   arrived; its result appears K+3 cycles later.
//
//   Author : Omar Elsayed. First version 2023 (BEng FYP, UTM); rewritten 2026.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps
`default_nettype none

module sc_filter3x3 #(
    parameter integer KERNEL = 0,         // 0 median, 1 Gaussian, 2 Sobel
    parameter integer T      = 64,        // bitstream length (power of 2, 2..256)
    parameter integer P      = 8,         // bits per cycle (power of 2, 1..T)
    parameter integer RNG    = 0,         // 0 LFSR, 1 van der Corput, 2 LFSR stride 8, 3 deterministic
    parameter [7:0]   DSEED  = 8'hC3,
    parameter [15:0]  SSEED  = 16'hACE1,
    parameter integer THRESH = 0,         // Sobel only: > 0 gives a binary edge map
    parameter integer IMG_W  = 256,
    parameter integer IMG_H  = 256,
    parameter integer PAD    = 1          // 0 zero, 1 replicate, 2 reflect-101
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       s_valid,
    input  wire       s_sof,
    input  wire [7:0] s_data,
    output wire       m_valid,
    output wire       m_sof,
    output wire       m_eof,
    output wire [7:0] m_data
);
    wire        w_valid, w_sof, w_eof;
    wire [71:0] w_window;

    line_buffer_3x3 #(.DW(8), .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD),
                      .FLUSH_GAP(T / P - 1)) u_lb (
        .clk(clk), .rst_n(rst_n),
        .s_valid(s_valid), .s_sof(s_sof), .s_data(s_data),
        .m_valid(w_valid), .m_sof(w_sof), .m_eof(w_eof), .m_window(w_window)
    );

    sc_core3x3 #(.KERNEL(KERNEL), .T(T), .P(P), .RNG(RNG), .DSEED(DSEED),
                 .SSEED(SSEED), .THRESH(THRESH)) u_core (
        .clk(clk), .rst_n(rst_n),
        .in_valid(w_valid), .in_sof(w_sof), .in_eof(w_eof), .in_window(w_window),
        .out_valid(m_valid), .out_sof(m_sof), .out_eof(m_eof), .out_pixel(m_data)
    );
endmodule

`default_nettype wire
