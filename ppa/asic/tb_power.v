// SPDX-License-Identifier: MIT
// Workload for the power runs: streams the first ROWS rows of a frame into a
// routed netlist at its full pixel rate and records the switching activity of
// the rows WARM..ROWS-1. Every output pixel goes to gate_out.hex, which
// scripts/asic_activity.py compares with the Python model.
//
// Compiled by run_asic.sh, which defines TOP, CLK_NS and PARAM_<name>.
`timescale 1ns / 1ps
`default_nettype none
`ifndef PARAM_DW
  `define PARAM_DW 8
`endif
`ifdef PARAM_T
  `define CLOCKS (`PARAM_T / `PARAM_P)
`else
  `define CLOCKS 1
`endif

module tb_power;
    localparam integer W    = `PARAM_IMG_W;
    localparam integer K    = `CLOCKS;          // clocks per pixel
    localparam integer ROWS = 16;
    localparam integer WARM = 8;

    reg clk = 1'b0, rst_n = 1'b0, s_valid = 1'b0, s_sof = 1'b0;
    reg  [`PARAM_DW-1:0] s_data = 0;
    wire m_valid, m_sof, m_eof;
    wire [`PARAM_DW-1:0] m_data;
    reg  [7:0] image [0:ROWS*W-1];
    reg  [8*256-1:0] file;
    integer i, out;

    `TOP dut (.clk(clk), .rst_n(rst_n), .s_valid(s_valid), .s_sof(s_sof), .s_data(s_data),
              .m_valid(m_valid), .m_sof(m_sof), .m_eof(m_eof), .m_data(m_data));
`ifndef RTL
    initial $sdf_annotate("route.sdf", dut);
`endif
    always #(`CLK_NS / 2.0) clk = ~clk;

    always @(posedge clk) if (m_valid) $fwrite(out, "%h\n", m_data);

    // Inputs change 20 % of a period after the clock edge, as in the constraints.
    initial begin
        if (!$value$plusargs("image=%s", file)) $finish;
        $readmemh(file, image);
        out = $fopen("gate_out.hex", "w");
        #(8 * `CLK_NS) rst_n = 1'b1;
        @(posedge clk);
        for (i = 0; i < ROWS * W; i = i + 1) begin
            @(posedge clk);
            #(0.2 * `CLK_NS);
            if (i == WARM * W) begin
                $dumpfile("activity.vcd");
                $dumpvars(0, dut);
            end
            s_valid = 1'b1;
            s_sof   = (i == 0);
            s_data  = image[i] >> (8 - `PARAM_DW);
            if (K > 1) begin
                @(posedge clk);
                #(0.2 * `CLK_NS) s_valid = 1'b0;
                s_sof = 1'b0;
                repeat (K - 2) @(posedge clk);
            end
        end
        $dumpoff;
        $fclose(out);
        $finish;
    end
endmodule

`default_nettype wire
