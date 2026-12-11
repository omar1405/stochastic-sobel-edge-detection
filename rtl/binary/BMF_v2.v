`timescale 1ns / 1ps

module BMF_v2 #(
    parameter PX_WIDTH = 8,
    parameter KERNEL_SIZE = 9
) (
    input                                   i_clk,
    input                                   i_rst,
    input                                   ii_active_out_frame,
    //frame tag
    output                                  oo_active_out_frame,
    input [ PX_WIDTH - 1 : 0]  i_px_data0,
    input [ PX_WIDTH - 1 : 0]  i_px_data1,
    input [ PX_WIDTH - 1 : 0]  i_px_data2,
    input [ PX_WIDTH - 1 : 0]  i_px_data3,
    input [ PX_WIDTH - 1 : 0]  i_px_data4,
    input [ PX_WIDTH - 1 : 0]  i_px_data5,
    input [ PX_WIDTH - 1 : 0]  i_px_data6,
    input [ PX_WIDTH - 1 : 0]  i_px_data7,
    input [ PX_WIDTH - 1 : 0]  i_px_data8,
    input                                   i_px_valid,
    output reg [PX_WIDTH-1:0]               o_px_MF_data,
    output reg                              o_px_MF_valid
);

genvar i;
// wires
wire [PX_WIDTH-1:0] vectors [0:39-1];
wire w_valid [0:25];
// level 0
// generate
// for ( i = 0; i < 9; i = i + 1) begin: LOOP
assign vectors[0] = i_px_data0;
assign vectors[1] = i_px_data1;
assign vectors[2] = i_px_data2;
assign vectors[3] = i_px_data3;
assign vectors[4] = i_px_data4;
assign vectors[5] = i_px_data5;
assign vectors[6] = i_px_data6;
assign vectors[7] = i_px_data7;
assign vectors[8] = i_px_data8;
// end    
// endgenerate

//NOTE:
// Each comparison takes 1 cycle by design to be able to pipeline.
// Therefore, each comparison cycle/'level' of parallelism compares the output from its previous levels.
// Example:
//    - inst sort_05 compares vector[10] that is ready since level 1, and vector[12] from level 1.
// In reality, there is an exception for vectors[8,27,28].
// Specifically:
//    - inst sort_14 of level 5 compares vector[31] that is ready since level 4, and vector[28] from level 3.
//    - inst sort_15 of level 5 compares vector[32] that is ready since level 4, and vector[27] from level 3.
//    - inst sort_17 of level 7 compares vector[35] that is ready since level 6, and vector[ 8] from level 0.
//    - inst sort_18 of level 8 compares vector[37] that is ready since level 7, and vector[36] from level 6.
// Therefore, we add SISO's to have that value ready when its time comes.
wire [PX_WIDTH-1:0] v08_pipel;
wire [PX_WIDTH-1:0] v27_pipel;
wire [PX_WIDTH-1:0] v28_pipel;
wire [PX_WIDTH-1:0] v36_pipel;
//wire                interconnect_active_out_frame;

pxBuffer #(.DELAY(5)) vector08buffer (.i_clk(i_clk),.i_data(vectors[ 8]),.o_data(v08_pipel));
pxBuffer #(.DELAY(0)) vector27buffer (.i_clk(i_clk),.i_data(vectors[27]),.o_data(v27_pipel));
pxBuffer #(.DELAY(0)) vector28buffer (.i_clk(i_clk),.i_data(vectors[28]),.o_data(v28_pipel));
pxBuffer #(.DELAY(0)) vector36buffer (.i_clk(i_clk),.i_data(vectors[36]),.o_data(v36_pipel));
pxBuffer #(.DELAY(8)) frametagbuffer (.i_clk(i_clk),.i_data(ii_active_out_frame),.o_data(oo_active_out_frame));
// level 1
B_minmax sort_00   (.i_valid(i_px_valid),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[ 0]),.i_px2(vectors[ 1]),.o_px_min(vectors[ 9]),.o_px_max(vectors[10]),.o_valid(w_valid[00]));
B_minmax sort_01   (.i_valid(i_px_valid),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[ 2]),.i_px2(vectors[ 3]),.o_px_min(vectors[11]),.o_px_max(vectors[12]),.o_valid(w_valid[01]));
B_minmax sort_02   (.i_valid(i_px_valid),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[ 4]),.i_px2(vectors[ 5]),.o_px_min(vectors[13]),.o_px_max(vectors[14]),.o_valid(w_valid[02]));
B_minmax sort_03   (.i_valid(i_px_valid),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[ 6]),.i_px2(vectors[ 7]),.o_px_min(vectors[15]),.o_px_max(vectors[16]),.o_valid(w_valid[03]));
assign w_valid[04] = w_valid[01] & w_valid[02] & w_valid[03] * w_valid[00];
// level 2
B_minmax sort_04   (.i_valid(w_valid[04]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[ 9]),.i_px2(vectors[11]),.o_px_min(vectors[17]),.o_px_max(vectors[19]),.o_valid(w_valid[05]));
B_minmax sort_05   (.i_valid(w_valid[04]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[10]),.i_px2(vectors[12]),.o_px_min(vectors[18]),.o_px_max(vectors[20]),.o_valid(w_valid[06]));
B_minmax sort_06   (.i_valid(w_valid[04]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[13]),.i_px2(vectors[15]),.o_px_min(vectors[21]),.o_px_max(vectors[23]),.o_valid(w_valid[07]));
B_minmax sort_07   (.i_valid(w_valid[04]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[14]),.i_px2(vectors[16]),.o_px_min(vectors[22]),.o_px_max(vectors[24]),.o_valid(w_valid[08]));
assign w_valid[09] = w_valid[05] & w_valid[06] & w_valid[07] * w_valid[08];
// level 3
B_minmax sort_08   (.i_valid(w_valid[09]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[17]),.i_px2(vectors[21]),.o_px_min(/*notused*/),.o_px_max(vectors[28]),.o_valid(w_valid[10]));
B_minmax sort_09   (.i_valid(w_valid[09]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[18]),.i_px2(vectors[19]),.o_px_min(vectors[25]),.o_px_max(vectors[26]),.o_valid(w_valid[11]));
B_minmax sort_10   (.i_valid(w_valid[09]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[20]),.i_px2(vectors[24]),.o_px_min(vectors[27]),.o_px_max(/*notused*/),.o_valid(w_valid[12]));
B_minmax sort_11   (.i_valid(w_valid[09]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[22]),.i_px2(vectors[23]),.o_px_min(vectors[29]),.o_px_max(vectors[30]),.o_valid(w_valid[13]));
// level 4
assign w_valid[14] = w_valid[10] & w_valid[11] & w_valid[12] * w_valid[13];
B_minmax sort_12   (.i_valid(w_valid[14]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[25]),.i_px2(vectors[29]),.o_px_min(/*notused*/),.o_px_max(vectors[32]),.o_valid(w_valid[15]));
B_minmax sort_13   (.i_valid(w_valid[14]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[26]),.i_px2(vectors[30]),.o_px_min(vectors[31]),.o_px_max(/*notused*/),.o_valid(w_valid[16]));
// level 5
assign w_valid[17] = w_valid[15] & w_valid[16];
B_minmax sort_14   (.i_valid(w_valid[17]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[31]),.i_px2( v28_pipel ),.o_px_min(/*notused*/),.o_px_max(vectors[34]),.o_valid(w_valid[18]));//
B_minmax sort_15   (.i_valid(w_valid[17]),.i_rst(i_rst),.i_clk(i_clk),.i_px1( v27_pipel ),.i_px2(vectors[32]),.o_px_min(vectors[33]),.o_px_max(/*notused*/),.o_valid(w_valid[19]));//
// level 6
assign w_valid[20] = w_valid[18] & w_valid[19];
B_minmax sort_16   (.i_valid(w_valid[20]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[33]),.i_px2(vectors[34]),.o_px_min(vectors[35]),.o_px_max(vectors[36]),.o_valid(w_valid[21]));
// level 7
assign w_valid[22] = w_valid[21];
B_minmax sort_17   (.i_valid(w_valid[22]),.i_rst(i_rst),.i_clk(i_clk),.i_px1(vectors[35]),.i_px2( v08_pipel ),.o_px_min(/*notused*/),.o_px_max(vectors[37]),.o_valid(w_valid[23]));//
// level 8
assign w_valid[24] = w_valid[23];
B_minmax sort_18   (.i_valid(w_valid[24]),.i_rst(i_rst),.i_clk(i_clk),.i_px1( v36_pipel ),.i_px2(vectors[37]),.o_px_min(vectors[38]),.o_px_max(/*notused*/),.o_valid(w_valid[25]));//
// level Output
always @(posedge i_clk ) begin
    if (i_rst) begin
        o_px_MF_data <= 'd0;
        o_px_MF_valid   <= 1'b0;
    end else begin
        o_px_MF_data <= vectors[38];
        o_px_MF_valid <= w_valid[25];
//        oo_active_out_frame <= interconnect_active_out_frame;
    end
end

endmodule
