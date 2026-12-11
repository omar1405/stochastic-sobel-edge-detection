// SPDX-License-Identifier: MIT
// -----------------------------------------------------------------------------
// sc_core3x3
//   Stochastic-computing (SC) 3x3 kernel: median, Gaussian or Sobel.
//
//   For every 3x3 window of 8-bit pixels the core
//     1. turns the nine pixels into T-bit unipolar bitstreams (B2S): bit = (r < x)
//        with one random number r shared by all nine pixels, so the nine
//        streams are maximally correlated;
//     2. runs the SC kernel on P stream bits per cycle (P parallel lanes);
//     3. counts the ones of the output stream over T/P cycles (S2B) and scales
//        the count back to an 8-bit pixel.
//   A window therefore takes K = T/P cycles, and the core accepts a new window
//   every K cycles. The result does not depend on P, only the speed does.
//
//   Kernels (lane-level logic, b[i] = stream bit of window pixel i):
//     KERNEL 0  median   : 19 compare-exchange sorting network, min = AND,
//                          max = OR. With correlated streams this equals a
//                          9-input majority, so the output stream is the B2S of
//                          the exact median.
//     KERNEL 1  Gaussian : 16:1 MUX over the nine streams with the slot counts
//                          1 2 1 / 2 4 2 / 1 2 1 and a 4-bit uniform select,
//                          i.e. sum(w*x)/16.
//     KERNEL 2  Sobel    : |Gx| and |Gy| with XOR of correlated streams on the
//                          (1,2,1)-weighted column/row pairs, added by a 2:1
//                          MUX: (SADx + SADy) / 8, where SADx =
//                          |x2-x0| + 2|x5-x3| + |x8-x6| (same for rows).
//
//   Random numbers:
//     data r  : RNG = 0  8-bit maximal LFSR (parallel_lfsr, P words per cycle):
//                        consecutive states, which share 7 of their 8 bits
//               RNG = 1  van der Corput sequence (bit-reversed counter), a
//                        low-discrepancy source: the T values of a window are
//                        exactly the T levels k*256/T.
//               RNG = 2  the same LFSR, leap-forward: every 8th state, so
//                        successive numbers share no bits (gcd(8, 255) = 1
//                        keeps the full period). Costs 8x the XOR unrolling.
//               RNG = 3  deterministic: van der Corput data and a counter
//                        select (below). No random source at all.
//     select s: RNG 0..2  16-bit maximal LFSR, P words per cycle, independent of r.
//               RNG 3     the top bits of the in-window index t (Gaussian: t
//                         >> (L-4), Sobel: t >> (L-3)). Each select value then
//                         covers a block of T/16 (T/8) consecutive t, whose van
//                         der Corput values are an evenly spaced grid over the
//                         full range: every MUX input is sampled at every level.
//                         Needs T >= 16 (Gaussian) or T >= 8 (Sobel).
//
//   Window order (row-major): in_window[k*8 +: 8] = wk,  w4 = centre.
//
//   Author : Omar Elsayed. First version 2023 (BEng FYP, UTM); rewritten 2026.
// -----------------------------------------------------------------------------
`timescale 1ns / 1ps
`default_nettype none

module sc_core3x3 #(
    parameter integer KERNEL = 0,         // 0 median, 1 Gaussian, 2 Sobel
    parameter integer T      = 64,        // bitstream length: power of 2, 2..256
    parameter integer P      = 8,         // bits per cycle: power of 2, 1..T
    parameter integer RNG    = 0,         // 0 LFSR, 1 van der Corput, 2 LFSR stride 8, 3 deterministic
    parameter [7:0]   DSEED  = 8'hC3,     // data LFSR seed (non-zero)
    parameter [15:0]  SSEED  = 16'hACE1,  // select LFSR seed (non-zero)
    parameter integer THRESH = 0          // > 0: output 255 if pixel >= THRESH, else 0
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        in_valid,
    input  wire        in_sof,
    input  wire        in_eof,
    input  wire [71:0] in_window,
    output reg         out_valid,
    output reg         out_sof,
    output reg         out_eof,
    output reg  [7:0]  out_pixel
);
    localparam integer K  = T / P;                       // cycles per window
    localparam integer L  = $clog2(T);                   // bits of a stream index
    localparam integer KW = (K > 1) ? $clog2(K) : 1;
    localparam integer KM = K - 1;
    localparam integer TH = (THRESH > 255) ? 255 : THRESH;

    // ------------------------------------------------------------------------
    // Window register and cycle counter.
    // ------------------------------------------------------------------------
    reg          busy;
    reg [KW-1:0] k;
    reg [71:0]   win;
    reg          w_sof, w_eof;
    wire         last = busy && (k == KM[KW-1:0]);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            busy <= 1'b0;
            k    <= {KW{1'b0}};
        end else if (in_valid) begin
            busy <= 1'b1;
            k    <= {KW{1'b0}};
        end else if (last) begin
            busy <= 1'b0;
        end else if (busy) begin
            k    <= k + 1'b1;
        end
    end

    always @(posedge clk) begin
        if (in_valid) begin
            win   <= in_window;
            w_sof <= in_sof;
            w_eof <= in_eof;
        end
    end

    // ------------------------------------------------------------------------
    // Random number sources. Both advance P states on every busy cycle.
    // ------------------------------------------------------------------------
    wire [8*P-1:0]  r;     // data random numbers, lane j = r[8*j +: 8]
    /* verilator lint_off UNUSEDSIGNAL */
    wire [16*P-1:0] s;     // select random numbers, lane j = s[16*j +: 16]
    /* verilator lint_on UNUSEDSIGNAL */

    /* verilator lint_off UNUSEDSIGNAL */
    function [7:0] vdc;    // bit-reverse the low L bits of idx, left-aligned to 8 bits
        input [15:0] idx;
        integer b;
        begin
            vdc = 8'd0;
            for (b = 0; b < L; b = b + 1)
                vdc[7 - b] = idx[b];
        end
    endfunction
    /* verilator lint_on UNUSEDSIGNAL */

    genvar j;
    generate
        if (RNG == 0) begin : g_lfsr
            parallel_lfsr #(.WIDTH(8), .WORDS(P), .TAPS(8'hB8), .SEED(DSEED)) u_drng (
                .clk(clk), .rst_n(rst_n), .en(busy), .load(1'b0), .seed(8'h00), .rnd(r));
        end else if (RNG == 2) begin : g_lfsr8
            /* verilator lint_off UNUSEDSIGNAL */
            wire [64*P-1:0] r8;          // 8 states per lane, keep the last of each 8
            /* verilator lint_on UNUSEDSIGNAL */
            parallel_lfsr #(.WIDTH(8), .WORDS(8 * P), .TAPS(8'hB8), .SEED(DSEED)) u_drng (
                .clk(clk), .rst_n(rst_n), .en(busy), .load(1'b0), .seed(8'h00), .rnd(r8));
            for (j = 0; j < P; j = j + 1) begin : g_lane
                assign r[8*j +: 8] = r8[64*j + 56 +: 8];
            end
        end else begin : g_vdc
            for (j = 0; j < P; j = j + 1) begin : g_lane
                /* verilator lint_off UNUSEDSIGNAL */
                wire [31:0] idx32 = k * P + j;     // in-window sample index
                /* verilator lint_on UNUSEDSIGNAL */
                wire [15:0] idx   = idx32[15:0];
                assign r[8*j +: 8] = vdc(idx);
            end
        end
    endgenerate

    localparam integer QSEL = (KERNEL == 1) ? 4 : 3;   // select bits used by the kernel

    generate
        if (KERNEL != 0 && RNG == 3) begin : g_csel     // deterministic counter select
            for (j = 0; j < P; j = j + 1) begin : g_lane
                /* verilator lint_off UNUSEDSIGNAL */
                wire [31:0] tt = k * P + j;            // in-window index, < T
                wire [31:0] tq = (tt << 4) >> L;       // top 4 bits of tt
                /* verilator lint_on UNUSEDSIGNAL */
                assign s[16*j +: 16] = {12'd0, tq[3:0] >> (4 - QSEL)};
            end
        end else if (KERNEL != 0) begin : g_srng   // the median needs no select
            parallel_lfsr #(.WIDTH(16), .WORDS(P), .TAPS(16'hD008), .SEED(SSEED)) u_srng (
                .clk(clk), .rst_n(rst_n), .en(busy), .load(1'b0), .seed(16'h0000), .rnd(s));
        end else begin : g_no_srng
            assign s = {16*P{1'b0}};
        end
    endgenerate

    // ------------------------------------------------------------------------
    // Lane logic: B2S of the nine pixels, then the SC kernel.
    // ------------------------------------------------------------------------
    // Median-of-9 network (19 compare-exchange steps, Paeth / Devillard), one
    // pair per byte: {x, y} -> p[x] = min = AND, p[y] = max = OR.
    localparam [8*19-1:0] NET = {
        8'h42, 8'h64, 8'h42, 8'h47, 8'h25, 8'h14, 8'h36, 8'h47, 8'h58,
        8'h03, 8'h78, 8'h45, 8'h12, 8'h67, 8'h34, 8'h01, 8'h78, 8'h45, 8'h12};

    function med9;
        input [8:0] b;
        reg   [8:0] p;
        reg         lo, hi;
        reg   [3:0] x, y;
        integer     n;
        begin
            p = b;
            for (n = 0; n < 19; n = n + 1) begin
                x = NET[8*n+4 +: 4];
                y = NET[8*n   +: 4];
                lo = p[x] & p[y];
                hi = p[x] | p[y];
                p[x] = lo;
                p[y] = hi;
            end
            med9 = p[4];
        end
    endfunction

    function [3:0] gslot;              // Gaussian select slot -> window index
        input [3:0] sel;               // slots: w0 | w1 w1 | w2 | w3 w3 | w4 w4 w4 w4 | w5 w5 | w6 | w7 w7 | w8
        begin
            case (sel)
                4'd0:                    gslot = 4'd0;
                4'd1, 4'd2:              gslot = 4'd1;
                4'd3:                    gslot = 4'd2;
                4'd4, 4'd5:              gslot = 4'd3;
                4'd6, 4'd7, 4'd8, 4'd9:  gslot = 4'd4;
                4'd10, 4'd11:            gslot = 4'd5;
                4'd12:                   gslot = 4'd6;
                4'd13, 4'd14:            gslot = 4'd7;
                default:                 gslot = 4'd8;
            endcase
        end
    endfunction

    /* verilator lint_off UNUSEDSIGNAL */   // the centre pixel b[4] is not used
    function sobel_bit;                // sel[1:0]: weight 1,2,1 slot; sel[2]: Gx or Gy
        input [8:0] b;
        input [2:0] sel;
        reg         gx, gy;
        begin
            case (sel[1:0])
                2'd0:          begin gx = b[2] ^ b[0]; gy = b[6] ^ b[0]; end
                2'd1, 2'd2:    begin gx = b[5] ^ b[3]; gy = b[7] ^ b[1]; end
                default:       begin gx = b[8] ^ b[6]; gy = b[8] ^ b[2]; end
            endcase
            sobel_bit = sel[2] ? gy : gx;
        end
    endfunction
    /* verilator lint_on UNUSEDSIGNAL */

    wire [P-1:0] bits;
    generate
        for (j = 0; j < P; j = j + 1) begin : g_b2s
            wire [7:0]  rj = r[8*j +: 8];
            /* verilator lint_off UNUSEDSIGNAL */  // the median uses no select
            wire [3:0]  sj = s[16*j +: 4];      // select bits of this lane
            /* verilator lint_on UNUSEDSIGNAL */
            wire [8:0]  b;
            genvar i;
            for (i = 0; i < 9; i = i + 1) begin : g_cmp
                assign b[i] = (rj < win[8*i +: 8]);
            end
            if (KERNEL == 0) begin : g_med
                assign bits[j] = med9(b);
            end else if (KERNEL == 1) begin : g_gauss
                assign bits[j] = b[gslot(sj[3:0])];
            end else begin : g_sobel
                assign bits[j] = sobel_bit(b, sj[2:0]);
            end
        end
    endgenerate

    // ------------------------------------------------------------------------
    // S2B: register the lane bits, count the ones and accumulate over K cycles.
    // ------------------------------------------------------------------------
    function [L:0] popcount;
        input [P-1:0] v;
        integer n;
        begin
            popcount = {(L+1){1'b0}};
            for (n = 0; n < P; n = n + 1)
                popcount = popcount + {{L{1'b0}}, v[n]};
        end
    endfunction

    function [7:0] to_pixel;           // count 0..T -> 0..255
        input [L:0] c;
        reg   [15:0] w;
        begin
            w = {{(15-L){1'b0}}, c} << (8 - L);
            to_pixel = (w > 16'd255) ? 8'd255 : w[7:0];
        end
    endfunction

    reg [P-1:0] bits_q;
    reg         v_q, first_q, last_q, sof_q, eof_q;
    reg [L:0]   acc;
    wire [L:0]  sum = (first_q ? {(L+1){1'b0}} : acc) + popcount(bits_q);
    wire [7:0]  pix = to_pixel(sum);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            v_q     <= 1'b0;
            first_q <= 1'b0;
            last_q  <= 1'b0;
        end else begin
            v_q     <= busy;
            first_q <= busy && (k == {KW{1'b0}});
            last_q  <= last;
        end
    end

    always @(posedge clk) begin
        bits_q <= bits;
        sof_q  <= w_sof;
        eof_q  <= w_eof;
        if (v_q) acc <= sum;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_valid <= 1'b0;
            out_sof   <= 1'b0;
            out_eof   <= 1'b0;
            out_pixel <= 8'd0;
        end else begin
            out_valid <= v_q && last_q;
            if (v_q && last_q) begin
                out_sof   <= sof_q;
                out_eof   <= eof_q;
                out_pixel <= (TH > 0) ? ((pix >= TH[7:0]) ? 8'd255 : 8'd0) : pix;
            end
        end
    end

    `ifndef SYNTHESIS  // simulation-only checks
    initial begin
        if (T < 2 || T > 256 || (T & (T - 1)) != 0) $display("sc_core3x3: ERROR T must be a power of 2 in 2..256");
        if (P < 1 || P > T   || (P & (P - 1)) != 0) $display("sc_core3x3: ERROR P must be a power of 2 in 1..T");
        if (RNG < 0 || RNG > 3) $display("sc_core3x3: ERROR RNG must be 0..3");
        if (RNG == 3 && KERNEL != 0 && L < QSEL)
            $display("sc_core3x3: ERROR RNG = 3 needs T >= %0d for this kernel", 1 << QSEL);
    end
    always @(posedge clk)
        if (in_valid && busy && !last)
            $display("sc_core3x3: ERROR %0t window arrived before the previous one finished (one window per T/P cycles)", $time);
    `endif
endmodule

`default_nettype wire
