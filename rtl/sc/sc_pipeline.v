// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// sc_pipeline
//   Stochastic-computing Sobel edge detector: median -> Gaussian -> Sobel, each
//   stage an sc_filter3x3 with its own line buffer, B2S and S2B. Between stages
//   the pixels are binary, as in the 2023 design.
//
//   m_data is the Sobel magnitude (SADx + SADy) / 8, or a 0/255 edge map when
//   THRESH > 0. Input rate: one pixel every T/P cycles at most; leave at least
//   3*(IMG_W+1)*T/P idle cycles between frames.
//
//   Author : Omar Elsayed. First version 2023 (BEng FYP, UTM); rewritten 2026.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps
`default_nettype none

module sc_pipeline #(
    parameter integer T      = 64,
    parameter integer P      = 8,
    parameter integer RNG    = 0,
    parameter integer THRESH = 0,
    parameter integer IMG_W  = 256,
    parameter integer IMG_H  = 256,
    parameter integer PAD    = 1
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
    wire       v1, f1, v2, f2;
    wire [7:0] d1, d2;
    /* verilator lint_off PINCONNECTEMPTY */
    sc_filter3x3 #(.KERNEL(0), .T(T), .P(P), .RNG(RNG), .DSEED(8'hC3), .SSEED(16'hACE1),
                   .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD)) u_median (
        .clk(clk), .rst_n(rst_n), .s_valid(s_valid), .s_sof(s_sof), .s_data(s_data),
        .m_valid(v1), .m_sof(f1), .m_eof(), .m_data(d1));

    sc_filter3x3 #(.KERNEL(1), .T(T), .P(P), .RNG(RNG), .DSEED(8'h5A), .SSEED(16'h1D2B),
                   .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD)) u_gauss (
        .clk(clk), .rst_n(rst_n), .s_valid(v1), .s_sof(f1), .s_data(d1),
        .m_valid(v2), .m_sof(f2), .m_eof(), .m_data(d2));
    /* verilator lint_on PINCONNECTEMPTY */

    sc_filter3x3 #(.KERNEL(2), .T(T), .P(P), .RNG(RNG), .DSEED(8'h9E), .SSEED(16'h7F31),
                   .THRESH(THRESH), .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD)) u_sobel (
        .clk(clk), .rst_n(rst_n), .s_valid(v2), .s_sof(f2), .s_data(d2),
        .m_valid(m_valid), .m_sof(m_sof), .m_eof(m_eof), .m_data(m_data));
endmodule

`default_nettype wire
