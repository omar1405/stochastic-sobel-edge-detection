`timescale 1ns / 1ps
module SNG9 #(
    parameter BIN_SIZE = 8
) (
    //PIXEL NO.0
    output                          o_CMP_data0,
    input       [BIN_SIZE -1:0]     i_BIN_data0,
    input       [BIN_SIZE -1:0]     i_RNG_data0,
    
    //PIXEL NO.1
    output                          o_CMP_data1,
    input       [BIN_SIZE -1:0]     i_BIN_data1,
    input       [BIN_SIZE -1:0]     i_RNG_data1,
    
    //PIXEL NO.2
    output                          o_CMP_data2,
    input       [BIN_SIZE -1:0]     i_BIN_data2,
    input       [BIN_SIZE -1:0]     i_RNG_data2,
    
    //PIXEL NO.3
    output                          o_CMP_data3,
    input       [BIN_SIZE -1:0]     i_BIN_data3,
    input       [BIN_SIZE -1:0]     i_RNG_data3,
    
    //PIXEL NO.4
    output                          o_CMP_data4,
    input       [BIN_SIZE -1:0]     i_BIN_data4,
    input       [BIN_SIZE -1:0]     i_RNG_data4,
    
    //PIXEL NO.5
    output                          o_CMP_data5,
    input       [BIN_SIZE -1:0]     i_BIN_data5,
    input       [BIN_SIZE -1:0]     i_RNG_data5,
    
    //PIXEL NO.6
    output                          o_CMP_data6,
    input       [BIN_SIZE -1:0]     i_BIN_data6,
    input       [BIN_SIZE -1:0]     i_RNG_data6,
    
    //PIXEL NO.7
    output                          o_CMP_data7,
    input       [BIN_SIZE -1:0]     i_BIN_data7,
    input       [BIN_SIZE -1:0]     i_RNG_data7,
    
    //PIXEL NO.8
    output                          o_CMP_data8,
    input       [BIN_SIZE -1:0]     i_BIN_data8,
    input       [BIN_SIZE -1:0]     i_RNG_data8
);

//COMBINATIONAL
//wire compare_result[0:9-1];
assign  o_CMP_data0 = i_RNG_data0 <= i_BIN_data0;
assign  o_CMP_data1 = i_RNG_data1 <= i_BIN_data1;
assign  o_CMP_data2 = i_RNG_data2 <= i_BIN_data2;
assign  o_CMP_data3 = i_RNG_data3 <= i_BIN_data3;
assign  o_CMP_data4 = i_RNG_data4 <= i_BIN_data4;
assign  o_CMP_data5 = i_RNG_data5 <= i_BIN_data5;
assign  o_CMP_data6 = i_RNG_data6 <= i_BIN_data6;
assign  o_CMP_data7 = i_RNG_data7 <= i_BIN_data7;
assign  o_CMP_data8 = i_RNG_data8 <= i_BIN_data8;

endmodule

/*
SNG9#(
    .BIN_SIZE    ( BIN_SIZE )
)u_SNG9(
    .o_CMP_data0 ( o_CMP_data0 ),
    .i_BIN_data0 ( i_BIN_data0 ),
    .i_RNG_data0 ( i_RNG_data0 ),
    .o_CMP_data1 ( o_CMP_data1 ),
    .i_BIN_data1 ( i_BIN_data1 ),
    .i_RNG_data1 ( i_RNG_data1 ),
    .o_CMP_data2 ( o_CMP_data2 ),
    .i_BIN_data2 ( i_BIN_data2 ),
    .i_RNG_data2 ( i_RNG_data2 ),
    .o_CMP_data3 ( o_CMP_data3 ),
    .i_BIN_data3 ( i_BIN_data3 ),
    .i_RNG_data3 ( i_RNG_data3 ),
    .o_CMP_data4 ( o_CMP_data4 ),
    .i_BIN_data4 ( i_BIN_data4 ),
    .i_RNG_data4 ( i_RNG_data4 ),
    .o_CMP_data5 ( o_CMP_data5 ),
    .i_BIN_data5 ( i_BIN_data5 ),
    .i_RNG_data5 ( i_RNG_data5 ),
    .o_CMP_data6 ( o_CMP_data6 ),
    .i_BIN_data6 ( i_BIN_data6 ),
    .i_RNG_data6 ( i_RNG_data6 ),
    .o_CMP_data7 ( o_CMP_data7 ),
    .i_BIN_data7 ( i_BIN_data7 ),
    .i_RNG_data7 ( i_RNG_data7 ),
    .o_CMP_data8 ( o_CMP_data8 ),
    .i_BIN_data8 ( i_BIN_data8 ),
    .i_RNG_data8 ( i_RNG_data8 )
);
*/