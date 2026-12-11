// SPDX-License-Identifier: MIT
// Self-checking stream testbench for sc_filter3x3 (MODE 0) and sc_pipeline
// (MODE 1). Streams FRAMES frames from IN_FILE (hex, one pixel per line), one
// pixel every T/P cycles plus random extra gaps, writes every output pixel to
// OUT_FILE and checks the frame markers. scripts/run_sim.py compares the
// pixels with the bit-accurate model in model/sc_model.py.
`timescale 1ns / 1ps
`default_nettype none

module tb_sc;
    parameter integer MODE    = 1;       // 0 sc_filter3x3, 1 sc_pipeline
    parameter integer KERNEL  = 0;
    parameter integer T       = 16;
    parameter integer P       = 4;
    parameter integer RNG     = 0;
    parameter integer THRESH  = 0;
    parameter integer IMG_W   = 16;
    parameter integer IMG_H   = 12;
    parameter integer PAD     = 1;
    parameter integer FRAMES  = 2;
    parameter integer GAP_PCT = 25;      // % chance of one extra idle slot before a pixel
    parameter integer SEED    = 1;
    parameter         IN_FILE  = "build/in.hex";
    parameter         OUT_FILE = "build/out.hex";

    localparam integer N = IMG_W * IMG_H;
    localparam integer K = T / P;
    localparam integer NST = (MODE == 0) ? 1 : 3;

    reg clk = 1'b0, rst_n = 1'b0;
    reg s_valid = 1'b0, s_sof = 1'b0;
    reg [7:0] s_data = 8'd0;
    wire m_valid, m_sof, m_eof;
    wire [7:0] m_data;

    generate
        if (MODE == 0) begin : g_filter
            sc_filter3x3 #(.KERNEL(KERNEL), .T(T), .P(P), .RNG(RNG),
                           .DSEED(KERNEL == 0 ? 8'hC3 : KERNEL == 1 ? 8'h5A : 8'h9E),
                           .SSEED(KERNEL == 0 ? 16'hACE1 : KERNEL == 1 ? 16'h1D2B : 16'h7F31),
                           .THRESH(THRESH), .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD)) dut (
                .clk(clk), .rst_n(rst_n), .s_valid(s_valid), .s_sof(s_sof), .s_data(s_data),
                .m_valid(m_valid), .m_sof(m_sof), .m_eof(m_eof), .m_data(m_data));
        end else begin : g_pipe
            sc_pipeline #(.T(T), .P(P), .RNG(RNG), .THRESH(THRESH),
                          .IMG_W(IMG_W), .IMG_H(IMG_H), .PAD(PAD)) dut (
                .clk(clk), .rst_n(rst_n), .s_valid(s_valid), .s_sof(s_sof), .s_data(s_data),
                .m_valid(m_valid), .m_sof(m_sof), .m_eof(m_eof), .m_data(m_data));
        end
    endgenerate

    always #5 clk = ~clk;

    reg [7:0] img [0:FRAMES*N-1];
    integer seed, f, i, fo, errors, n_out, frame_out;

    initial begin
        errors = 0; n_out = 0; frame_out = 0;
        fo = $fopen(OUT_FILE, "w");
    end
    always @(posedge clk) if (m_valid) begin
        $fwrite(fo, "%h\n", m_data);
        if (m_sof !== ((n_out % N) == 0))     begin errors = errors + 1; $display("ERROR sof at output %0d", n_out); end
        if (m_eof !== ((n_out % N) == N - 1)) begin errors = errors + 1; $display("ERROR eof at output %0d", n_out); end
        if (m_eof) frame_out = frame_out + 1;
        n_out = n_out + 1;
    end

    initial begin
        seed = SEED;
        $readmemh(IN_FILE, img);
        repeat (3) @(posedge clk);
        rst_n <= 1'b1;
        @(posedge clk);
        for (f = 0; f < FRAMES; f = f + 1) begin
            for (i = 0; i < N; i = i + 1) begin
                while (($random(seed) & 32'h7fffffff) % 100 < GAP_PCT)
                    repeat (1 + (($random(seed) & 32'h7fffffff) % K)) @(posedge clk);
                s_valid <= 1'b1;
                s_sof   <= (i == 0);
                s_data  <= img[f*N + i];
                @(posedge clk);
                s_valid <= 1'b0;
                s_sof   <= 1'b0;
                repeat (K - 1) @(posedge clk);
            end
            repeat ((IMG_W + 2) * K + (($random(seed) & 32'h7fffffff) % 8)) @(posedge clk);
        end
        repeat (NST * (IMG_W + 8) * K + 64) @(posedge clk);
        $fclose(fo);
        if (n_out != FRAMES * N) begin
            errors = errors + 1;
            $display("ERROR got %0d outputs, expected %0d", n_out, FRAMES * N);
        end
        if (errors == 0) $display("PASS: %0d frames, %0d outputs", frame_out, n_out);
        else             $display("FAIL: %0d errors", errors);
        $finish;
    end
endmodule

`default_nettype wire
