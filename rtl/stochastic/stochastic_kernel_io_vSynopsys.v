`timescale 1ns/1ps
module stochastic_kernel_io_vSynopsys #(
//image
    parameter IMAGE_WIDTH  = 256,
    parameter IMAGE_LENGTH = 256,
//binary
//total
    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH),
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 128,
    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH),
//count
    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH,
    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT),
	 parameter SCALE_FACTOR = 8-TOTAL_SCALE,
//kernel
    parameter IP_ID = 0,
    parameter EXTRA_SHIFT=0,
//rng
    parameter CSNG_COUNT = 0,
    parameter RNG_TOTAL_WIDTH = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE, //16 x [LFSR_SIZE]-bit values
//correlation
    parameter CORRELATED_B2S            = 1,
    parameter CORRELATED_CSNG           = 1
) (
    //BASIC
    input b_clk,    //BUFFERING CLOCK
    input k_clk,    //KERNEL CLOCK
    input rst_n,    //ACTIVE-LOW RESET
    //BINARY IN 
    input frame_start,
    input valid_in, 
    input [TOTAL_SCALE-1:0] data_in,
    //BINARY RNG
    input             i_RNG_valid,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data0,  
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data1,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data2,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data3,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data4,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data5,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data6,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data7,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data8,
    //BINARY OUT
    output                      rng_flag,
    output reg                  data_out_valid,
    output reg [TOTAL_SCALE-1:0]      data_out
);
//============================= DEFINITIONS =============================================
//=================================
// LOCAL PARAMETERS
//=================================
// 0.STOCHASTIC_PARAMETERS
//	 localparam TOTAL_SCALE  = $clog2(STOCHASTIC_TOTAL_LENGTH);
//	 localparam PACKET_SCALE = $clog2(STOCHASTIC_PACKET_LENGTH);
	 
// 1.GENERAL_PARAMS
localparam IMAGE_SIZE = IMAGE_LENGTH * IMAGE_WIDTH;
localparam ASYNC_FIFO_ASIZE = 2;
localparam CSIZE = $clog2(IMAGE_SIZE);
// 2.I/O_BUFFERING_DOMAIN
localparam OUTPUT_IMAGE_SIZE = (IMAGE_LENGTH) * (IMAGE_WIDTH);
localparam VSIZE = $clog2(OUTPUT_IMAGE_SIZE+1);
// 3.STOCHASTIC_SYSTEM_DOMAIN
localparam RLIMIT = STOCHASTIC_TOTAL_LENGTH/STOCHASTIC_PACKET_LENGTH;
localparam WLIMIT = STOCHASTIC_TOTAL_LENGTH/STOCHASTIC_PACKET_LENGTH;
localparam RWIDTH = $clog2(RLIMIT);
localparam WWIDTH = $clog2(WLIMIT);

//=================================
// WIRES
//=================================
// 1.IN/OUT_BUFFERING_DOMAIN
//b2s
wire [9*TOTAL_SCALE -1:0]   in_kernel_pixels;
wire                        in_kernel_valid;
//s2b
wire 				        binary_kernel_out_valid;
reg  [VSIZE-1:0]            valid_out_counter=0;//initialize to zero
wire                        s2bfifo_valid_out; 
wire [TOTAL_SCALE-1:0]      s2bfifo_data_out;
// 2.STOCHASTIC_SYSTEM_DOMAIN
//binary
wire                        out_kernel_valid;
wire [9*TOTAL_SCALE -1:0]   out_kernel_pixels;
wire [TOTAL_SCALE-1:0]      binary_kernel_out;
//b2s
//packet tags
wire                        b2s_first_packet;
wire                        s2b_first_packet;
//s2b
//data
wire                                stochastic_kernel_pixels_valid;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels0;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels1;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels2;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels3;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels4;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels5;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels6;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels7;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels8;
wire                                stochastic_kernel_out_valid;
wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_out_data;
//============================= I/O_BUFFERING_DOMAIN ====================================
//=================================
// PICTURE_BUFFER
//=================================
pic_buffer_v2#(
    .DSIZE      		( TOTAL_SCALE ),
    .IMAGE_WIDTH		( IMAGE_WIDTH ),
    .IMAGE_LENGTH       ( IMAGE_LENGTH )
)u_pic_buffer_v2(
    .clk        		( b_clk    ),
    .rst_n              ( rst_n    ),
    //in
    .frame_start        ( frame_start ),
    .shift      		( valid_in ),
    .sr_in      		( data_in  ),
    .rng_flag           ( rng_flag ),
    //out
    .sr_pixel_valid	( in_kernel_valid ),
    .sr_pixel_0 		( in_kernel_pixels[TOTAL_SCALE*0+:TOTAL_SCALE] ),
    .sr_pixel_1 		( in_kernel_pixels[TOTAL_SCALE*1+:TOTAL_SCALE] ),
    .sr_pixel_2 		( in_kernel_pixels[TOTAL_SCALE*2+:TOTAL_SCALE] ),
    .sr_pixel_3 		( in_kernel_pixels[TOTAL_SCALE*3+:TOTAL_SCALE] ),
    .sr_pixel_4 		( in_kernel_pixels[TOTAL_SCALE*4+:TOTAL_SCALE] ),
    .sr_pixel_5 		( in_kernel_pixels[TOTAL_SCALE*5+:TOTAL_SCALE] ),
    .sr_pixel_6 		( in_kernel_pixels[TOTAL_SCALE*6+:TOTAL_SCALE] ),
    .sr_pixel_7 		( in_kernel_pixels[TOTAL_SCALE*7+:TOTAL_SCALE] ),
    .sr_pixel_8 		( in_kernel_pixels[TOTAL_SCALE*8+:TOTAL_SCALE] )//,
//    .sr_out    		( sr_out   )
);
//============================= ASYNCRONOUS FIFOS =======================================
//=================================
//  B2S_ASYNC_FIFO
//=================================
cdc_sync_with_clr#(
    .WIDTH  (TOTAL_SCALE*9+1),
    .STAGES ( 2 )
)u_CDC_B2S(
    .clk        (  k_clk  ),
    //.rstn       (  rst_n   ),
    .i_sig      (
                    {
                        in_kernel_valid,
                        in_kernel_pixels
                    }
                ),
    .o_sig_sync (  
                    {
                        out_kernel_valid,
                        out_kernel_pixels
                    }
                )
);
//=================================
// B2S_CONVERSION (PRE-KERNEL OPERATION)
//=================================
b2svSynopsys#(
    .STOCHASTIC_TOTAL_LENGTH  ( STOCHASTIC_TOTAL_LENGTH ),
    .STOCHASTIC_PACKET_LENGTH ( STOCHASTIC_PACKET_LENGTH )//,
)u_b2sv4(
    .i_clk                    ( k_clk                    ),
    .rst_n                    ( rst_n                    ),
    .first_packet             ( b2s_first_packet         ),

    .i_RNG_valid              ( i_RNG_valid              ),
    .i_BIN_valid              ( out_kernel_valid         ),//the read data is valid as long as b2s_async_fifo is not empty
    
    .i_BIN_data0              ( out_kernel_pixels[TOTAL_SCALE*0+:TOTAL_SCALE]),
    .i_RNG_data0              ( (i_RNG_data0)),
    .o_SNG_data0              ( stochastic_kernel_pixels0),
    
    .i_BIN_data1              ( out_kernel_pixels[TOTAL_SCALE*1+:TOTAL_SCALE]),
    .i_RNG_data1              ( (i_RNG_data0)),
    .o_SNG_data1              ( stochastic_kernel_pixels1),

    .i_BIN_data2              ( out_kernel_pixels[TOTAL_SCALE*2+:TOTAL_SCALE]),
    .i_RNG_data2              ( (i_RNG_data0)),
    .o_SNG_data2              ( stochastic_kernel_pixels2),

    .i_BIN_data3              ( out_kernel_pixels[TOTAL_SCALE*3+:TOTAL_SCALE]),
    .i_RNG_data3              ( (i_RNG_data0)),
    .o_SNG_data3              ( stochastic_kernel_pixels3),
    
    .i_BIN_data4              ( out_kernel_pixels[TOTAL_SCALE*4+:TOTAL_SCALE]),
    .i_RNG_data4              ( (i_RNG_data0)),
    .o_SNG_data4              ( stochastic_kernel_pixels4),
    
    .i_BIN_data5              ( out_kernel_pixels[TOTAL_SCALE*5+:TOTAL_SCALE]),
    .i_RNG_data5              ( (i_RNG_data0)),
    .o_SNG_data5              ( stochastic_kernel_pixels5),
    
    .i_BIN_data6              ( out_kernel_pixels[TOTAL_SCALE*6+:TOTAL_SCALE]),
    .i_RNG_data6              ( (i_RNG_data0)),
    .o_SNG_data6              ( stochastic_kernel_pixels6),
    
    .i_BIN_data7              ( out_kernel_pixels[TOTAL_SCALE*7+:TOTAL_SCALE]),
    .i_RNG_data7              ( (i_RNG_data0)),
    .o_SNG_data7              ( stochastic_kernel_pixels7),
    
    .i_BIN_data8              ( out_kernel_pixels[TOTAL_SCALE*8+:TOTAL_SCALE]),
    .i_RNG_data8              ( (i_RNG_data0)),
    .o_SNG_data8              ( stochastic_kernel_pixels8),
    
    .o_SNG_valid              ( stochastic_kernel_pixels_valid   )
);
//=================================
// THE CORE KERNEL ITSELF
//=================================
generate
    case (IP_ID)
        0   :   begin : SMF_GEN
                    // MEDIAN OPERATOR
                    SMF_vSynopsys#(
                        .SNB_LENGTH(STOCHASTIC_PACKET_LENGTH)
                    )u_SMF_v6(
                        .i_rst          ( !rst_n ),
                        .i_clk          ( k_clk ),
                        //first tag
                        .in_first_packet   ( b2s_first_packet           ),
                        .out_first_packet  ( s2b_first_packet           ),
                        //stochatic data in
                        .i_SNB_valid    ( stochastic_kernel_pixels_valid ),
                        .i_SNB_0_data   ( stochastic_kernel_pixels0  ),
                        .i_SNB_1_data   ( stochastic_kernel_pixels1  ),
                        .i_SNB_2_data   ( stochastic_kernel_pixels2  ),
                        .i_SNB_3_data   ( stochastic_kernel_pixels3  ),
                        .i_SNB_4_data   ( stochastic_kernel_pixels4  ),
                        .i_SNB_5_data   ( stochastic_kernel_pixels5  ),
                        .i_SNB_6_data   ( stochastic_kernel_pixels6  ),
                        .i_SNB_7_data   ( stochastic_kernel_pixels7  ),
                        .i_SNB_8_data   ( stochastic_kernel_pixels8  ),
                        //stochastic data out
                        .o_SNB_MF_valid ( stochastic_kernel_out_valid),
                        .o_SNB_MF_data  ( stochastic_kernel_out_data )
                    );
                end
        1   :   begin : SGF_GEN
                    // GAUSSIAN OPERATOR
                    SGF_vSynopsys#(
                        .SNB_LENGTH(STOCHASTIC_PACKET_LENGTH),
                        .CSNG_COUNT(CSNG_COUNT),
                        .STOCHASTIC_TOTAL_LENGTH  ( STOCHASTIC_TOTAL_LENGTH )
                    )u_SGF_v6(
                        .i_rst          ( !rst_n ),
                        .i_clk          ( k_clk ),
                        //first tag
                        .in_first_packet   ( b2s_first_packet           ),
                        .out_first_packet  ( s2b_first_packet           ),
                        //rngs
                        .i_RNG_data0    ( (i_RNG_data0) ),
                        //stochatic data in
                        .i_SNB_valid    ( stochastic_kernel_pixels_valid ),
                        .i_SNB_0_data   ( stochastic_kernel_pixels0  ),
                        .i_SNB_1_data   ( stochastic_kernel_pixels1  ),
                        .i_SNB_2_data   ( stochastic_kernel_pixels2  ),
                        .i_SNB_3_data   ( stochastic_kernel_pixels3  ),
                        .i_SNB_4_data   ( stochastic_kernel_pixels4  ),
                        .i_SNB_5_data   ( stochastic_kernel_pixels5  ),
                        .i_SNB_6_data   ( stochastic_kernel_pixels6  ),
                        .i_SNB_7_data   ( stochastic_kernel_pixels7  ),
                        .i_SNB_8_data   ( stochastic_kernel_pixels8  ),
                        .o_SNB_GF_valid ( stochastic_kernel_out_valid),
                        .o_SNB_GF_data  ( stochastic_kernel_out_data )
                    );
                end
        2   :   begin : SSO_GEN
                    // SOBEL OPERATOR
                    SSO_vSynopsys#(
                        .SNB_LENGTH(STOCHASTIC_PACKET_LENGTH),
                        .CSNG_COUNT(CSNG_COUNT),
                        .STOCHASTIC_TOTAL_LENGTH  ( STOCHASTIC_TOTAL_LENGTH )
                    )u_SSO_v6(
                        .i_rst          ( !rst_n ),
                        .i_clk          ( k_clk ),
                        //first tag
                        .in_first_packet   ( b2s_first_packet           ),
                        .out_first_packet  ( s2b_first_packet           ),
                        //rngs
                        .i_RNG_data0    ( i_RNG_data0 ),
                        .i_RNG_data1    ( i_RNG_data1 ),
                        .i_RNG_data2    ( i_RNG_data2 ),
                        .i_RNG_data3    ( i_RNG_data3 ),
                        //stochatic data in
                        .i_SNB_valid    ( stochastic_kernel_pixels_valid ),
                        .i_SNB_0_data   ( stochastic_kernel_pixels0  ),
                        .i_SNB_1_data   ( stochastic_kernel_pixels1  ),
                        .i_SNB_2_data   ( stochastic_kernel_pixels2  ),
                        .i_SNB_3_data   ( stochastic_kernel_pixels3  ),
                        .i_SNB_4_data   ( stochastic_kernel_pixels4  ),
                        .i_SNB_5_data   ( stochastic_kernel_pixels5  ),
                        .i_SNB_6_data   ( stochastic_kernel_pixels6  ),
                        .i_SNB_7_data   ( stochastic_kernel_pixels7  ),
                        .i_SNB_8_data   ( stochastic_kernel_pixels8  ),
                        .o_SNB_SO_valid ( stochastic_kernel_out_valid),
                        .o_SNB_SO_data  ( stochastic_kernel_out_data )
                    );
                end
    endcase
endgenerate
//=================================
// S2B_CONVERSION ( POST-KERNEL OPERATION )
//=================================
s2bv4#(
    .IMAGE_WIDTH		( IMAGE_WIDTH ),
    .IMAGE_LENGTH       	( IMAGE_LENGTH ),
    .BIN_SIZE                 	( TOTAL_SCALE ),
    .STOCHASTIC_TOTAL_LENGTH  	( STOCHASTIC_TOTAL_LENGTH ),
    .STOCHASTIC_PACKET_LENGTH 	( STOCHASTIC_PACKET_LENGTH )//,
)u_s2bv4(
    .clk                      ( k_clk                       ),
    .rst                      ( !rst_n                      ),
    .s2b_first_packet         ( s2b_first_packet            ),
    .stochastic_valid_in      ( stochastic_kernel_out_valid ),
    .stochastic_data_in       ( stochastic_kernel_out_data  ),
    .s2b_binary_valid_out     ( binary_kernel_out_valid     ),
    .s2b_binary_data_out      ( binary_kernel_out           )
);
// //=================================
// //  S2B_ASYNC_FIFO
// //=================================
wire [TOTAL_SCALE-1:0] cdc_s2b_in;
assign cdc_s2b_in = binary_kernel_out[TOTAL_SCALE-1:0];
cdc_sync_with_clr#(
    .WIDTH  (TOTAL_SCALE+1),
    .STAGES ( 2 )
)u_CDC_S2B(
    .clk        (  b_clk  ),
    //.rstn       (  rst_n   ),
    .i_sig      (
                    {
                        binary_kernel_out_valid,
                        cdc_s2b_in
                    }
                ),
    .o_sig_sync (  
                    {
                        s2bfifo_valid_out,
                        s2bfifo_data_out
                    }
                )
);
//=================================
// VALID VALID GENERATOR
//=================================
always @(posedge b_clk) begin
    // data_out <= s2bfifo_data_out<<(SCALE_FACTOR+EXTRA_SHIFT);
    // data_out <= s2bfifo_data_out<<( 0 + EXTRA_SHIFT);
    data_out <= s2bfifo_data_out;
 end
always @(posedge b_clk, negedge rst_n ) begin
    if (!rst_n) begin
        valid_out_counter <= 'd0;
        data_out_valid <= 1'b0;
    end else if (s2bfifo_valid_out && valid_out_counter <= OUTPUT_IMAGE_SIZE-1 ) begin
        valid_out_counter <= valid_out_counter + 'd1;
        data_out_valid <= 1'b1;
    end else if (s2bfifo_valid_out && valid_out_counter == OUTPUT_IMAGE_SIZE ) begin
        valid_out_counter <= valid_out_counter;
        data_out_valid <= 1'b0;
    end else begin
        data_out_valid <= 1'b0;
    end
end

endmodule
