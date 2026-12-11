`timescale 1ns / 1ps
module CSNG_vSynopsys #(
//binary
    parameter DSIZE = 8,
//total
//    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = 8,//$clog2(STOCHASTIC_TOTAL_LENGTH),
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 256,
//    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH),
//count
//    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH,
//    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT),
//    parameter SCALE_FACTOR = 8-TOTAL_SCALE,
//rng
    parameter RNG_TOTAL_WIDTH = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE, //16 x [LFSR_SIZE]-bit values
//csng
//    parameter RATIO = 2,
    parameter RATIO_VALUE = 5
    
) (
    input                                       clk,
    input                                       rst,
    input       [RNG_TOTAL_WIDTH-1:0]           i_RNG_data,
    // output reg  [STOCHASTIC_PACKET_LENGTH-1:0]  o_CSNG_data
    output   [STOCHASTIC_PACKET_LENGTH-1:0]  o_CSNG_data
);
//reg [STOCHASTIC_PACKET_LENGTH-1:0]  csng_delay_0,csng_delay_1;
// integer i;
// always @(posedge clk ) begin
//wire  [TOTAL_SCALE:1] RNG_in [0:STOCHASTIC_PACKET_LENGTH-1];
genvar i;
generate
    for ( i = 0; i < STOCHASTIC_PACKET_LENGTH; i = i + 1) begin	:	SNG_CONSTANT
//        csng_delay_0[i] <=  i_RNG_data[i*TOTAL_SCALE+:TOTAL_SCALE] <= RATIO_VALUE;
//        csng_delay_1[i] <=  csng_delay_0[i];
//        o_CSNG_data [i] <=  csng_delay_1[i];
//        o_CSNG_data [i] <=  i_RNG_data[i*TOTAL_SCALE+:TOTAL_SCALE] <= RATIO_VALUE;
       // assign RNG_in[i]        = i_RNG_data[i*TOTAL_SCALE +: TOTAL_SCALE];
        assign o_CSNG_data[i]   = (i_RNG_data[i*TOTAL_SCALE+:TOTAL_SCALE] <= RATIO_VALUE);
    end
endgenerate
// end

endmodule

/*
CSNG#(
    .STOCHASTIC_TOTAL_LENGTH  ( 256 ),
    .STOCHASTIC_PACKET_LENGTH ( 128 ),
)u_CSNG(
    .clk                      ( k_clk                    ),
    .rst                      ( rst                      ),
    .i_RNG_data               ( i_RNG_data               ),
    .o_CSNG_data              ( o_CSNG_data              )
);

*/
