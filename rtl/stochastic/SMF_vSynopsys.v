module SMF_vSynopsys #(
    parameter SNB_LENGTH     =   2**8
) (
    input                        i_rst,
    input                        i_clk,
    //first tag
    input                        in_first_packet,
    output reg                   out_first_packet,
    //stochatic data in
    input                        i_SNB_valid,
    //9 pixels input
    input   [SNB_LENGTH-1:0]     i_SNB_0_data,
    input   [SNB_LENGTH-1:0]     i_SNB_1_data,
    input   [SNB_LENGTH-1:0]     i_SNB_2_data,
    input   [SNB_LENGTH-1:0]     i_SNB_3_data,
    input   [SNB_LENGTH-1:0]     i_SNB_4_data,
    input   [SNB_LENGTH-1:0]     i_SNB_5_data,
    input   [SNB_LENGTH-1:0]     i_SNB_6_data,
    input   [SNB_LENGTH-1:0]     i_SNB_7_data,
    input   [SNB_LENGTH-1:0]     i_SNB_8_data,
    //1 filtered pixel output
    output reg                   o_SNB_MF_valid,
    output reg [SNB_LENGTH-1:0]  o_SNB_MF_data
);

// datapath wires
wire [SNB_LENGTH-1:0]    vectors [0:39-1];
//validity internal wires
localparam NUM_OF_SORTING_UNITS = 19;
localparam NUM_OF_SORTING_LAYERS = 9;
wire sort_level_valid [0:NUM_OF_SORTING_LAYERS-1];

//L0 - the input received
assign sort_level_valid[0] = i_SNB_valid;
assign vectors[00] = i_SNB_0_data;
assign vectors[01] = i_SNB_1_data;
assign vectors[02] = i_SNB_2_data;
assign vectors[03] = i_SNB_3_data;
assign vectors[04] = i_SNB_4_data;
assign vectors[05] = i_SNB_5_data;
assign vectors[06] = i_SNB_6_data;
assign vectors[07] = i_SNB_7_data;
assign vectors[08] = i_SNB_8_data;
//L1
assign sort_level_valid[1] = sort_level_valid[0];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s00 (.i_SNB_A(vectors[00]),.i_SNB_B(vectors[01]),.o_SNB_MIN(vectors[09]),.o_SNB_MAX(vectors[10]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s01 (.i_SNB_A(vectors[02]),.i_SNB_B(vectors[03]),.o_SNB_MIN(vectors[11]),.o_SNB_MAX(vectors[12]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s02 (.i_SNB_A(vectors[04]),.i_SNB_B(vectors[05]),.o_SNB_MIN(vectors[13]),.o_SNB_MAX(vectors[14]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s03 (.i_SNB_A(vectors[06]),.i_SNB_B(vectors[07]),.o_SNB_MIN(vectors[15]),.o_SNB_MAX(vectors[16]));
//L2
assign sort_level_valid[2] = sort_level_valid[1];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s04 (.i_SNB_A(vectors[09]),.i_SNB_B(vectors[11]),.o_SNB_MIN(vectors[17]),.o_SNB_MAX(vectors[19]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s05 (.i_SNB_A(vectors[10]),.i_SNB_B(vectors[12]),.o_SNB_MIN(vectors[18]),.o_SNB_MAX(vectors[20]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s06 (.i_SNB_A(vectors[13]),.i_SNB_B(vectors[15]),.o_SNB_MIN(vectors[21]),.o_SNB_MAX(vectors[23]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s07 (.i_SNB_A(vectors[14]),.i_SNB_B(vectors[16]),.o_SNB_MIN(vectors[22]),.o_SNB_MAX(vectors[24]));
//L3
assign sort_level_valid[3] = sort_level_valid[2];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s08 (.i_SNB_A(vectors[17]),.i_SNB_B(vectors[21]),.o_SNB_MIN(           ),.o_SNB_MAX(vectors[28]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s09 (.i_SNB_A(vectors[18]),.i_SNB_B(vectors[19]),.o_SNB_MIN(vectors[25]),.o_SNB_MAX(vectors[26]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s10 (.i_SNB_A(vectors[20]),.i_SNB_B(vectors[24]),.o_SNB_MIN(vectors[27]),.o_SNB_MAX(           ));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s11 (.i_SNB_A(vectors[22]),.i_SNB_B(vectors[23]),.o_SNB_MIN(vectors[29]),.o_SNB_MAX(vectors[30]));
//L4
assign sort_level_valid[4] = sort_level_valid[3];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s12 (.i_SNB_A(vectors[25]),.i_SNB_B(vectors[29]),.o_SNB_MIN(           ),.o_SNB_MAX(vectors[32]));
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s13 (.i_SNB_A(vectors[26]),.i_SNB_B(vectors[30]),.o_SNB_MIN(vectors[31]),.o_SNB_MAX(           ));
//L5
assign sort_level_valid[5] = sort_level_valid[4];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s14 (.i_SNB_A(vectors[31]),.i_SNB_B(vectors[28]),.o_SNB_MIN(           ),.o_SNB_MAX(vectors[34]));//PREVIOUSLY WITH DELAY-28pipel
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s15 (.i_SNB_A(vectors[27]),.i_SNB_B(vectors[32]),.o_SNB_MIN(vectors[33]),.o_SNB_MAX(           ));//PREVIOUSLY WITH DELAY-27pipel
//L6
assign sort_level_valid[6] = sort_level_valid[5];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s16 (.i_SNB_A(vectors[33]),.i_SNB_B(vectors[34]),.o_SNB_MIN(vectors[35]),.o_SNB_MAX(vectors[36]));
//L7
assign sort_level_valid[7] = sort_level_valid[6];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s17 (.i_SNB_A(vectors[35]),.i_SNB_B(vectors[08]),.o_SNB_MIN(           ),.o_SNB_MAX(vectors[37]));//PREVIOUSLY WITH DELAY-08pipel
//L8
assign sort_level_valid[8] = sort_level_valid[7];
sorter_21_v3#(.SNB_LENGTH(SNB_LENGTH)) sort_s18 (.i_SNB_A(vectors[36]),.i_SNB_B(vectors[37]),.o_SNB_MIN(vectors[38]),.o_SNB_MAX(           ));//PREVIOUSLY WITH DELAY-36pipel
//Lout
always @(posedge i_clk ) begin
    if (i_rst) begin
        o_SNB_MF_data <= 'd0;
        o_SNB_MF_valid   <= 1'b0;
        out_first_packet    <=  in_first_packet;
    end else begin
        o_SNB_MF_data <= vectors[38];
        o_SNB_MF_valid <= sort_level_valid[8];
        out_first_packet    <=  in_first_packet;
    end
end

endmodule
/*
SMF_v3#(
    .SNB_LENGTH     ( 2**8 )
)u_SMF_v3(
    .i_rst          ( i_rst          ),
    .i_clk          ( i_clk          ),
    .i_SNB_valid    ( i_SNB_valid    ),
    .i_SNB_0_data   ( i_SNB_0_data   ),
    .i_SNB_1_data   ( i_SNB_1_data   ),
    .i_SNB_2_data   ( i_SNB_2_data   ),
    .i_SNB_3_data   ( i_SNB_3_data   ),
    .i_SNB_4_data   ( i_SNB_4_data   ),
    .i_SNB_5_data   ( i_SNB_5_data   ),
    .i_SNB_6_data   ( i_SNB_6_data   ),
    .i_SNB_7_data   ( i_SNB_7_data   ),
    .i_SNB_8_data   ( i_SNB_8_data   ),
    .o_SNB_MF_valid ( o_SNB_MF_valid ),
    .o_SNB_MF_data  ( o_SNB_MF_data  )
);
*/