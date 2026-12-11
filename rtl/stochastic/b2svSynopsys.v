`timescale 1ns/1ps
module b2svSynopsys #(
//binary
    // parameter BIN_SIZE                 = 8,
//total
    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH),
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 16,
    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH),
//count
    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH,
    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT),
//scale-down-factor
    parameter SCALE_FACTOR             = TOTAL_SCALE - PACKET_SCALE,
//rng parameters
//    parameter LFSR_SIZE                = TOTAL_SCALE, // to be able to generate 0~[256-1] values
    parameter RNG_TOTAL_WIDTH          = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE //16 x [LFSR_SIZE]-bit values
//fifo
) (
    input			                            i_clk,
    input                                       rst_n,
    output reg                                  first_packet,
    //SNG IO
    input                                       i_RNG_valid,
    input                                       i_BIN_valid,
    //PIXELS VALID
    output reg                                  o_SNG_valid,
    //PIXEL NO.0
    input       [TOTAL_SCALE-1:0]                  i_BIN_data0,
    input       [RNG_TOTAL_WIDTH-1:0]           i_RNG_data0,
    output reg  [STOCHASTIC_PACKET_LENGTH-1:0]  o_SNG_data0,   
    //PIXEL NO.1
    input      [TOTAL_SCALE-1:0]                   i_BIN_data1,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data1,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data1,
    //PIXEL NO.2
    input      [TOTAL_SCALE-1:0]                   i_BIN_data2,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data2,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data2,
    //PIXEL NO.3
    input      [TOTAL_SCALE-1:0]                   i_BIN_data3,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data3,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data3,
    //PIXEL NO.4
    input      [TOTAL_SCALE-1:0]                   i_BIN_data4,
    input      [RNG_TOTAL_WIDTH-1:0]             i_RNG_data4,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data4,
    //PIXEL NO.5
    input      [TOTAL_SCALE-1:0]                   i_BIN_data5,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data5,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data5,
    //PIXEL NO.6
    input      [TOTAL_SCALE-1:0]                   i_BIN_data6,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data6,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data6,
    //PIXEL NO.7
    input      [TOTAL_SCALE-1:0]                   i_BIN_data7,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data7,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data7,
    //PIXEL NO.8
    input      [TOTAL_SCALE-1:0]                   i_BIN_data8,
    input      [RNG_TOTAL_WIDTH-1:0]            i_RNG_data8,
    output reg [STOCHASTIC_PACKET_LENGTH-1:0]   o_SNG_data8
);
// assign o_SNG_valid = i_BIN_valid && i_RNG_valid;
//INTERCONNECT
//wire
reg [COUNT_SCALE+1-1:0] packet_counter;
//-comparison result
wire temp_compare0 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare1 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare2 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare3 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare4 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare5 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare6 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare7 [STOCHASTIC_PACKET_LENGTH -1:0];
wire temp_compare8 [STOCHASTIC_PACKET_LENGTH -1:0];
// //-scaled-down input                     
// wire[TOTAL_SCALE -1:0] scaled_BIN_data0; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data1; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data2; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data3; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data4; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data5; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data6; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data7; 
// wire[TOTAL_SCALE -1:0] scaled_BIN_data8; 
// //scaling input binary data
// // assign scaled_BIN_data0 = i_BIN_data0 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data1 = i_BIN_data1 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data2 = i_BIN_data2 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data3 = i_BIN_data3 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data4 = i_BIN_data4 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data5 = i_BIN_data5 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data6 = i_BIN_data6 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data7 = i_BIN_data7 [(BIN_SIZE-1)-:TOTAL_SCALE];
// // assign scaled_BIN_data8 = i_BIN_data8 [(BIN_SIZE-1)-:TOTAL_SCALE];
genvar i;
generate
    for ( i = 0; i < STOCHASTIC_PACKET_LENGTH; i = i + 1 ) begin   :   SNG9_GEN
    SNG9#(
        .BIN_SIZE    ( TOTAL_SCALE )
    )u_SNG9(
        //0
        .i_BIN_data0 ( i_BIN_data0),
        .i_RNG_data0 ( i_RNG_data0  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data0 ( temp_compare0[i]),
        //1
        .i_BIN_data1 ( i_BIN_data1),
        .i_RNG_data1 ( i_RNG_data1  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data1 ( temp_compare1[i]),
        //2
        .i_BIN_data2 ( i_BIN_data2),
        .i_RNG_data2 ( i_RNG_data2  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data2 ( temp_compare2[i]),
        //3
        .i_BIN_data3 ( i_BIN_data3),
        .i_RNG_data3 ( i_RNG_data3  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data3 ( temp_compare3[i]),
        //4
        .i_BIN_data4 ( i_BIN_data4),
        .i_RNG_data4 ( i_RNG_data4  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data4 ( temp_compare4[i]),
        //5
        .i_BIN_data5 ( i_BIN_data5),
        .i_RNG_data5 ( i_RNG_data5  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data5 ( temp_compare5[i]),
        //6
        .i_BIN_data6 ( i_BIN_data6),
        .i_RNG_data6 ( i_RNG_data6  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data6 ( temp_compare6[i]),
        //7
        .i_BIN_data7 ( i_BIN_data7),
        .i_RNG_data7 ( i_RNG_data7  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data7 ( temp_compare7[i]),
        //8
        .i_BIN_data8 ( i_BIN_data8),
        .i_RNG_data8 ( i_RNG_data8  [i*TOTAL_SCALE+:TOTAL_SCALE]),
        .o_CMP_data8 ( temp_compare8[i])
    );
    end
endgenerate

//CLOCKED
integer j;
always @(posedge i_clk ) begin
    o_SNG_valid <= i_BIN_valid && i_RNG_valid;
    for ( j = 0; j < STOCHASTIC_PACKET_LENGTH; j = j + 1 ) begin   :   SNG_MAPPER
        o_SNG_data0[j] <= temp_compare0[j];
        o_SNG_data1[j] <= temp_compare1[j];
        o_SNG_data2[j] <= temp_compare2[j];
        o_SNG_data3[j] <= temp_compare3[j];
        o_SNG_data4[j] <= temp_compare4[j];
        o_SNG_data5[j] <= temp_compare5[j];
        o_SNG_data6[j] <= temp_compare6[j];
        o_SNG_data7[j] <= temp_compare7[j];
        o_SNG_data8[j] <= temp_compare8[j];
    end
end


//packet counter
always @(posedge i_clk ) begin
    if (!rst_n) begin
        packet_counter  <= 'd0;
        first_packet    <= 1'b0;
    end else begin
        if (packet_counter == 'd0 && i_BIN_valid) begin
            case (STOCHASTIC_PACKET_COUNT)//?
                1: begin
                    packet_counter <= 'd1;
                    first_packet <= 1'b1;
                end
                2: begin
                    packet_counter <= 'd1;
                    first_packet <= 1'b1;
                end
                default: begin
                    packet_counter <= 'd1;
                    first_packet <= 1'b1;
                end
            endcase
        end else if (packet_counter != 'd0 && i_BIN_valid) begin
            case (STOCHASTIC_PACKET_COUNT)
                1: begin
                    first_packet    <= 1'b1;
                    packet_counter  <= 'd1;
                end
                2: begin
                    if (packet_counter == 'd1) begin
                        packet_counter  <= 'd2;
                        first_packet    <= 1'b0;
                    end else if (packet_counter == 'd2) begin
                        packet_counter  <= 'd1;
                        first_packet    <= 1'b1;
                    end
                end
                default: begin
                    if (packet_counter == 'd1) begin
                        packet_counter  <= packet_counter + 1'b1;
                        first_packet    <= 1'b0;
                    end else if (packet_counter == STOCHASTIC_PACKET_COUNT) begin
                        packet_counter  <= 'd1;
                        first_packet    <= 1'b1;
                    end else begin
                        packet_counter  <= packet_counter + 1'b1;
                        first_packet    <= 1'b0;
                    end
                end
            endcase
        end
    end
end


endmodule

/*
b2sv3#(
    .BIN_SIZE                 ( 8 ),
    .STOCHASTIC_TOTAL_LENGTH  ( 256 ),
    .TOTAL_SCALE              ( $clog2(STOCHASTIC_TOTAL_LENGTH) ),
    .STOCHASTIC_PACKET_LENGTH ( 16 ),
    .PACKET_SCALE             ( $clog2(STOCHASTIC_PACKET_LENGTH) ),
    .STOCHASTIC_PACKET_COUNT  ( STOCHASTIC_TOTAL_LENGTH ),
    .COUNT_SCALE              ( $clog2(STOCHASTIC_PACKET_COUNT) ),
    .SCALE_FACTOR             ( TOTAL_SCALE ),
    .RNG_TOTAL_WIDTH          ( STOCHASTIC_PACKET_LENGTH )
)u_b2sv3(
    .i_clk                    ( i_clk                    ),
    .rst_n                    ( rst_n                    ),
    .first_packet             ( first_packet             ),
    .i_RNG_valid              ( i_RNG_valid              ),
    .i_BIN_valid              ( i_BIN_valid              ),
    .i_BIN_data0              ( i_BIN_data0              ),
    .i_RNG_data0              ( i_RNG_data0              ),
    .o_SNG_data0              ( o_SNG_data0              ),
    .i_BIN_data1              ( i_BIN_data1              ),
    .i_RNG_data1              ( i_RNG_data1              ),
    .o_SNG_data1              ( o_SNG_data1              ),
    .i_BIN_data2              ( i_BIN_data2              ),
    .i_RNG_data2              ( i_RNG_data2              ),
    .o_SNG_data2              ( o_SNG_data2              ),
    .i_BIN_data3              ( i_BIN_data3              ),
    .i_RNG_data3              ( i_RNG_data3              ),
    .o_SNG_data3              ( o_SNG_data3              ),
    .i_BIN_data4              ( i_BIN_data4              ),
    .i_RNG_data4              ( i_RNG_data4              ),
    .o_SNG_data4              ( o_SNG_data4              ),
    .i_BIN_data5              ( i_BIN_data5              ),
    .i_RNG_data5              ( i_RNG_data5              ),
    .o_SNG_data5              ( o_SNG_data5              ),
    .i_BIN_data6              ( i_BIN_data6              ),
    .i_RNG_data6              ( i_RNG_data6              ),
    .o_SNG_data6              ( o_SNG_data6              ),
    .i_BIN_data7              ( i_BIN_data7              ),
    .i_RNG_data7              ( i_RNG_data7              ),
    .o_SNG_data7              ( o_SNG_data7              ),
    .i_BIN_data8              ( i_BIN_data8              ),
    .i_RNG_data8              ( i_RNG_data8              ),
    .o_SNG_data8              ( o_SNG_data8              ),
    .o_SNG_valid              ( o_SNG_valid              )
);

*/
