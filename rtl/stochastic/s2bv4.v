module s2bv4 #(
//image
    parameter IMAGE_WIDTH  = 256,
    parameter IMAGE_LENGTH = 256,
//binary
    parameter BIN_SIZE                 = 8,
//total
    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH),
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 16,
    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH),
//count
    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH,
    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT),
//scale-up-factor
    parameter SCALE_FACTOR             = TOTAL_SCALE - PACKET_SCALE,
    parameter MAX_VALUE = 2**TOTAL_SCALE,
//rng parameters
//    parameter LFSR_SIZE                = TOTAL_SCALE, // to be able to generate 0~[256-1] values
    parameter RNG_TOTAL_WIDTH          = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE //16 x [LFSR_SIZE]-bit values
//fifo
) (
    input                                   clk,
    input                                   rst,   
    //stochastic system in
    input                                   s2b_first_packet,
    input                                   stochastic_valid_in,
    input [STOCHASTIC_PACKET_LENGTH-1:0]    stochastic_data_in,
    //BINARY OUTPUT
    output reg                              s2b_binary_valid_out,
    output reg [TOTAL_SCALE-1:0]            s2b_binary_data_out
);

//localparams
localparam OUT_IMAGE_SIZE = (IMAGE_LENGTH-2) * (IMAGE_WIDTH-2);
localparam VSIZE = $clog2(OUT_IMAGE_SIZE+1);

//count ones in input
integer i;
reg [PACKET_SCALE+1-1:0] temp;
always @(*) begin
	temp	=	0;
	for ( i=0; i<STOCHASTIC_PACKET_LENGTH; i=i+1 ) begin
        temp = temp + stochastic_data_in[i];
    end
end

//accumulate until packet end
reg [TOTAL_SCALE+1-1:0] acc='d0;
reg [TOTAL_SCALE+1-1:0] dout;
reg valid_out;
reg w_s2b_en;
always @(posedge clk, posedge rst) begin
    if (rst) begin                      
        acc <= 'd0;
        dout <= 'd0;
        w_s2b_en <= 1'b0;
        valid_out <= 1'b0;
    end else if (stochastic_valid_in) begin
            case (STOCHASTIC_PACKET_COUNT)
                1: begin
                    // s2b_first_packet    <= 1'b1;
                    // packet_counter  <= 'd1;
                    dout <= temp;
                    valid_out <= 1'b1;
                end
                default: begin
                    if (s2b_first_packet) begin
                        acc <= temp;
                        dout <= acc;
                        valid_out <= 1'b1;
                    end else begin
                        acc <= acc + temp;
                        dout<= dout;
                        valid_out <= 1'b1;
                    end
                end
            endcase
    end
end

//output
// generate
// 	case (STOCHASTIC_PACKET_COUNT)
// 		 1: begin
// assign s2b_binary_data_out =(((dout=='d0)?('d1):(dout==MAX_VALUE)?(MAX_VALUE-1):(dout)) << (BIN_SIZE-TOTAL_SCALE))-1;
// assign s2b_binary_data_out = (((dout=='d0)?('d0):(dout==MAX_VALUE)?(MAX_VALUE-1):(dout)) << (BIN_SIZE-TOTAL_SCALE));

// assign s2b_binary_data_out = (((dout=='d0)?('d0):(dout)) << (BIN_SIZE-TOTAL_SCALE));
//assign s2b_binary_data_out = (((dout=='d0)?('d0):(dout==MAX_VALUE)?(MAX_VALUE-1):(dout)) << (BIN_SIZE-TOTAL_SCALE));
// 		 end
// 		 default: begin
// 			  assign s2b_binary_data_out  =   dout << BIN_SIZE-TOTAL_SCALE;
// 		 end
// 	endcase
// endgenerate
// assign s2b_binary_data_out = (dout=='d0)?({TOTAL_SCALE{1'b0}}):(dout==MAX_VALUE)?({TOTAL_SCALE{1'b1}}):(dout[TOTAL_SCALE-1:0]);// << (BIN_SIZE-TOTAL_SCALE))
//assign s2b_binary_valid_out = valid_out;

always @(posedge clk, posedge rst) begin
	if (rst) begin                      
		s2b_binary_data_out <= {TOTAL_SCALE{1'b0}};
		s2b_binary_valid_out<= 1'b0;
	end else begin
		s2b_binary_data_out <= (dout=='d0)?({TOTAL_SCALE{1'b0}}):(dout==MAX_VALUE)?({TOTAL_SCALE{1'b1}}):(dout[TOTAL_SCALE-1:0]);
		s2b_binary_valid_out<= valid_out;
	end
end
endmodule

/*
s2bv3#(
    .BIN_SIZE                 ( 8 ),
    .STOCHASTIC_TOTAL_LENGTH  ( 256 ),
    .TOTAL_SCALE              ( $clog2(STOCHASTIC_TOTAL_LENGTH) ),
    .STOCHASTIC_PACKET_LENGTH ( 16 ),
    .PACKET_SCALE             ( $clog2(STOCHASTIC_PACKET_LENGTH) ),
    .STOCHASTIC_PACKET_COUNT  ( STOCHASTIC_TOTAL_LENGTH ),
    .COUNT_SCALE              ( $clog2(STOCHASTIC_PACKET_COUNT) ),
    .SCALE_FACTOR             ( TOTAL_SCALE ),
    .RNG_TOTAL_WIDTH          ( STOCHASTIC_PACKET_LENGTH )
)u_s2bv3(
    .clk                      ( clk                      ),
    .rst                      ( rst                      ),
    .write_s2b_enable         ( write_s2b_enable         ),
    .s2b_first_packet         ( s2b_first_packet         ),
    .        (         ),
    .          (           ),
    .stochastic_valid_in      ( stochastic_valid_in      ),
    .stochastic_data_in       ( stochastic_data_in       ),
    .s2b_binary_valid_out     ( s2b_binary_valid_out     ),
    .s2b_binary_data_out      ( s2b_binary_data_out      )
);

*/
