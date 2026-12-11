`timescale 1ns/1ps
module binary_kernel_io_v2 #(
//image
    parameter IMAGE_WIDTH   = 256,
    parameter IMAGE_LENGTH  = 256,
//stage
    parameter IP_ID         = 0,//binary
    parameter DSIZE         = 8
) (
    //BASIC
    input                       clk,    //CLOCK
    input                       rst_n,    //ACTIVE-LOW RESET
    //BINARY IN 
    input                       frame_start,
    input                       valid_in, 
    input [DSIZE-1:0]           data_in,
    //BINARY OUT
    output reg                  data_out_valid,
    output reg [DSIZE-1:0]      data_out
);
//============================= DEFINITIONS =============================================
//=================================
// LOCAL PARAMETERS
//=================================
//0.STOCHASTIC_PARAMETERS
//	 localparam TOTAL_SCALE  = $clog2(STOCHASTIC_TOTAL_LENGTH);
//	 localparam PACKET_SCALE = $clog2(STOCHASTIC_PACKET_LENGTH);
	 
// 1.GENERAL_PARAMS
    localparam IMAGE_SIZE = IMAGE_LENGTH * IMAGE_WIDTH;
    localparam ASYNC_FIFO_ASIZE = $clog2(IMAGE_WIDTH);
    localparam CSIZE = $clog2(IMAGE_SIZE);
	 
// 2.I/O_BUFFERING_DOMAIN
    localparam OUTPUT_IMAGE_SIZE = (IMAGE_LENGTH) * (IMAGE_WIDTH);
    localparam VSIZE = $clog2(OUTPUT_IMAGE_SIZE+1);

//=================================
// WIRES
//=================================
// 1.IN/OUT_BUFFERING_DOMAIN
    //b2s
    wire [9*DSIZE -1:0] in_kernel_pixels;
    wire in_kernel_valid;
    // wire b2s_rempty;
    // wire                picbuffer_active_out_frame;
    // wire                b2sfifo_read_active_out_frame;
    // wire                stage_active_out_frame;
    //s2b
    // wire                s2b_active_out_frame;
    // wire                s2bfifo_read_active_out_frame;
	//  wire 					write_s2b_enable;
    // wire 					binary_kernel_out_valid;
    reg  [VSIZE-1:0]    valid_out_counter=0;//initialize to zero
    // wire                s2bfifo_valid_out; 
    // wire [DSIZE-1:0]    s2bfifo_data_out;
	 
// 2.STOCHASTIC_SYSTEM_DOMAIN
    //binary
    // wire                out_kernel_valid;
    // wire [9*DSIZE -1:0] out_kernel_pixels;
    // wire [PACKET_SCALE-1:0] unscaled_binary_kernel_out;
    // wire [DSIZE   -1:0] binary_kernel_out;
    //b2s
    // wire                b2s_rinc;
	//  wire b2sconv_active_out_frame;
    //packet tags
    // wire b2s_first_packet   , s2b_first_packet  ;
    // wire b2s_middle_packet  , s2b_middle_packet ;
    // wire b2s_last_packet    , s2b_last_packet   ;
    //s2b
    // reg					s2b_winc;
    // reg  [WWIDTH  -1:0] s2b_winc_counter			;
    //data
    // wire                                stochastic_kernel_pixels_valid;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels0;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels1;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels2;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels3;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels4;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels5;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels6;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels7;
    // wire [STOCHASTIC_PACKET_LENGTH-1:0] stochastic_kernel_pixels8;
	wire                                stage_out_valid;
    wire [DSIZE-1:0] stage_out_data;

//============================= I/O_BUFFERING_DOMAIN ====================================
//=================================
// PICTURE_BUFFER
//=================================
pic_buffer_v2#(
    .DSIZE      		( DSIZE ),
    .IMAGE_WIDTH		( IMAGE_WIDTH ),
    .IMAGE_LENGTH       ( IMAGE_LENGTH )
)u_pic_buffer_v2(
    .clk        		( clk    ),
    .rst_n              ( rst_n    ),
    //in
    .frame_start        ( frame_start ),
    .shift      		( valid_in ),
//    .sr_in_valid        ( valid_in ),//
    .sr_in      		( data_in  ),
    //out
    // .active_output_frame( picbuffer_active_out_frame),
    .sr_pixel_valid	    ( in_kernel_valid ),
    .sr_pixel_0 		( in_kernel_pixels[DSIZE*0+:DSIZE] ),
    .sr_pixel_1 		( in_kernel_pixels[DSIZE*1+:DSIZE] ),
    .sr_pixel_2 		( in_kernel_pixels[DSIZE*2+:DSIZE] ),
    .sr_pixel_3 		( in_kernel_pixels[DSIZE*3+:DSIZE] ),
    .sr_pixel_4 		( in_kernel_pixels[DSIZE*4+:DSIZE] ),
    .sr_pixel_5 		( in_kernel_pixels[DSIZE*5+:DSIZE] ),
    .sr_pixel_6 		( in_kernel_pixels[DSIZE*6+:DSIZE] ),
    .sr_pixel_7 		( in_kernel_pixels[DSIZE*7+:DSIZE] ),
    .sr_pixel_8 		( in_kernel_pixels[DSIZE*8+:DSIZE] )//,
//    .sr_out    		( sr_out   )
);


//=================================
// VALID VALID GENERATOR
//=================================
always @(posedge clk) begin
    data_out <= stage_out_data;
// end
//always @(posedge clk, negedge rst_n ) begin
//    if (!rst_n) begin
    data_out_valid <= stage_out_valid;
//        valid_out_counter <= 'd0;
//    end else if (stage_out_valid && valid_out_counter <= OUTPUT_IMAGE_SIZE-1 ) begin
//        valid_out_counter <= valid_out_counter + 'd1;
//        data_out_valid <= 1'b1;
//    end else if (stage_out_valid && valid_out_counter == OUTPUT_IMAGE_SIZE ) begin
//        valid_out_counter <= valid_out_counter;
//        data_out_valid <= 1'b0;
//    end
end

//=================================
// THE CORE KERNEL ITSELF
//=================================
generate
    case (IP_ID)
        0   :   begin : SMF_GEN
                    // MEDIAN OPERATOR
                    BMF_v2#(
                        .PX_WIDTH            (DSIZE),
                        .KERNEL_SIZE         (9)
                    )u_BMF_v2(
                        .i_clk               (clk),
                        .i_rst               (!rst_n),
                        // .ii_active_out_frame (picbuffer_active_out_frame),
                        // .oo_active_out_frame (stage_active_out_frame),
                        .i_px_valid          (in_kernel_valid),
                        .i_px_data0          (in_kernel_pixels[DSIZE*0+:DSIZE]),
                        .i_px_data1          (in_kernel_pixels[DSIZE*1+:DSIZE]),
                        .i_px_data2          (in_kernel_pixels[DSIZE*2+:DSIZE]),
                        .i_px_data3          (in_kernel_pixels[DSIZE*3+:DSIZE]),
                        .i_px_data4          (in_kernel_pixels[DSIZE*4+:DSIZE]),
                        .i_px_data5          (in_kernel_pixels[DSIZE*5+:DSIZE]),
                        .i_px_data6          (in_kernel_pixels[DSIZE*6+:DSIZE]),
                        .i_px_data7          (in_kernel_pixels[DSIZE*7+:DSIZE]),
                        .i_px_data8          (in_kernel_pixels[DSIZE*8+:DSIZE]),
                        .o_px_MF_data        (stage_out_data),
                        .o_px_MF_valid       (stage_out_valid)
                    );
                end
        1   :   begin : SGF_GEN
                    // GAUSSIAN OPERATOR
                    BGF_v2#(
                        .PX_WIDTH            (DSIZE),
                        .KERNEL_SIZE         (9)
                    )u_BGF_v2(
                        .i_clk               (clk),
                        .i_rst               (!rst_n),
                        // .ii_active_out_frame (picbuffer_active_out_frame),
                        // .oo_active_out_frame (stage_active_out_frame),
                        .i_px_valid          (in_kernel_valid),
                        .i_px_data0          (in_kernel_pixels[DSIZE*0+:DSIZE]),
                        .i_px_data1          (in_kernel_pixels[DSIZE*1+:DSIZE]),
                        .i_px_data2          (in_kernel_pixels[DSIZE*2+:DSIZE]),
                        .i_px_data3          (in_kernel_pixels[DSIZE*3+:DSIZE]),
                        .i_px_data4          (in_kernel_pixels[DSIZE*4+:DSIZE]),
                        .i_px_data5          (in_kernel_pixels[DSIZE*5+:DSIZE]),
                        .i_px_data6          (in_kernel_pixels[DSIZE*6+:DSIZE]),
                        .i_px_data7          (in_kernel_pixels[DSIZE*7+:DSIZE]),
                        .i_px_data8          (in_kernel_pixels[DSIZE*8+:DSIZE]),
                        .o_px_GF_data        (stage_out_data),
                        .o_px_GF_valid       (stage_out_valid)
                    );
                end
        2   :   begin : SSO_GEN
                    // SOBEL OPERATOR
                    BSO_v2#(
                        .PX_WIDTH            (DSIZE),
                        .KERNEL_SIZE         (9)
                    )u_BSO_v2(
                        .i_clk               (clk),
                        .i_rst               (!rst_n),
                        // .ii_active_out_frame (picbuffer_active_out_frame),
                        // .oo_active_out_frame (stage_active_out_frame),
                        .i_px_valid          (in_kernel_valid),
                        .i_px_data0          (in_kernel_pixels[DSIZE*0+:DSIZE]),
                        .i_px_data1          (in_kernel_pixels[DSIZE*1+:DSIZE]),
                        .i_px_data2          (in_kernel_pixels[DSIZE*2+:DSIZE]),
                        .i_px_data3          (in_kernel_pixels[DSIZE*3+:DSIZE]),
                        .i_px_data4          (in_kernel_pixels[DSIZE*4+:DSIZE]),
                        .i_px_data5          (in_kernel_pixels[DSIZE*5+:DSIZE]),
                        .i_px_data6          (in_kernel_pixels[DSIZE*6+:DSIZE]),
                        .i_px_data7          (in_kernel_pixels[DSIZE*7+:DSIZE]),
                        .i_px_data8          (in_kernel_pixels[DSIZE*8+:DSIZE]),
                        .o_px_SO_data        (stage_out_data),
                        .o_px_SO_valid       (stage_out_valid)
                    );
                end
    endcase
endgenerate
endmodule

/*

*/
