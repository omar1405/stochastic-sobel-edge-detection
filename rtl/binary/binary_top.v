module binary_top #(
//image
    parameter IMAGE_WIDTH  = 256,
    parameter IMAGE_LENGTH = 256,
//binary
    parameter DSIZE = 8
//total
) (
//BASIC
    input               clk,    //BUFFERING CLOCK
    input               rst_n,    //ACTIVE-LOW RESET
//BINARY IN 
    input               frame_start,
    input               valid_in, 
    input [DSIZE-1:0]   data_in,
//BINARY OUT
    output              data_out_valid,
    output[DSIZE-1:0]   data_out,
//tap out
    output [DSIZE-1:0]   dout0,dout1,dout2,
    output               vout0,vout1,vout2
);
//=============================================================
//stage IDs
localparam MF = 0;
localparam GF = 1;
localparam SF = 2;
//=============================================================
//INTERCONNECTS
wire [DSIZE-1:0]    i_data  [0:3-1];
wire                i_valid [0:3-1];
wire [DSIZE-1:0]    o_data  [0:3-1];
wire                o_valid [0:3-1];
//=============================================================
//Debugging
assign dout0 = o_data [MF];
assign vout0 = o_valid[MF];
assign dout1 = o_data [GF];
assign vout1 = o_valid[GF];
assign dout2 = o_data [SF];
assign vout2 = o_valid[SF];
//=============================================================
//Input
assign i_data [MF]      =   data_in;
assign i_valid[MF]      =   valid_in;
// assign i_data [GF]      =   data_in;
// assign i_valid[GF]      =   valid_in;
// assign i_data [SF]      =   data_in;
// assign i_valid[SF]      =   valid_in;
//=============================================================
////Median Filter
binary_kernel_io_v2#(
//binary_kernel_io#(
    .IMAGE_WIDTH    (IMAGE_WIDTH),
    .IMAGE_LENGTH   (IMAGE_LENGTH),
    .IP_ID          (MF),
    .DSIZE          (DSIZE)
)MF_stage(
    .clk            (clk),
    .rst_n          (rst_n),
    .frame_start    (frame_start),
    .valid_in       (i_valid[MF]),
    .data_in        (i_data [MF]),
    .data_out_valid (o_valid[MF]),
    .data_out       (o_data [MF])
);


//=============================================================
//Gaussian Filter
        assign i_data [GF]  =   o_data [MF];
        assign i_valid[GF]  =   o_valid[MF];
binary_kernel_io_v2#(
//binary_kernel_io#(
    .IMAGE_WIDTH    (IMAGE_WIDTH),
    .IMAGE_LENGTH   (IMAGE_LENGTH),
    .IP_ID          (GF),
    .DSIZE          (DSIZE)
)GF_stage(
    .clk            (clk),
    .rst_n          (rst_n),
    .frame_start    (frame_start),
    .valid_in       (i_valid[GF]),
    .data_in        (i_data [GF]),
    .data_out_valid (o_valid[GF]),
    .data_out       (o_data [GF])
);
//=============================================================
//Sobel Filter
        assign i_data [SF]  =   o_data [GF];
        assign i_valid[SF]  =   o_valid[GF];
binary_kernel_io_v2#(
//binary_kernel_io#(
    .IMAGE_WIDTH    (IMAGE_WIDTH),
    .IMAGE_LENGTH   (IMAGE_LENGTH),
    .IP_ID          (SF),
    .DSIZE          (DSIZE)
)SF_stage(
    .clk            (clk),
    .rst_n          (rst_n),
    .frame_start    (frame_start),
    .valid_in       (i_valid[SF]),
    .data_in        (i_data [SF]),
    .data_out_valid (o_valid[SF]),
    .data_out       (o_data [SF])
);
//=============================================================
//assign data_out         =   o_data [MF];
//assign data_out_valid   =   o_valid[MF];
////assign data_out         =   o_data [GF];
////assign data_out_valid   =   o_valid[GF];
assign data_out         =   o_data [SF];
assign data_out_valid   =   o_valid[SF];
endmodule
/*
`timescale 1ns / 1ps

*/
