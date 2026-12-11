`timescale 1ns/1ps
module tb_b2sv3 ();
//DUT PARAMETERS
//image
    parameter IMAGE_WIDTH  = 4;
    parameter IMAGE_LENGTH = 4;
//binary
    parameter DSIZE = 8;
//total
    parameter STOCHASTIC_TOTAL_LENGTH  = 256;
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH);
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 16;
    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH);
//count
    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH;
    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT);
	 parameter SCALE_FACTOR = TOTAL_SCALE - PACKET_SCALE;
//kernel
    parameter IP_ID = 0;
//rng
    parameter RNG_TOTAL_WIDTH = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE; //16 x [LFSR_SIZE]-bit values
//TB PARAMETERS
parameter  K_PERIOD = 2;
parameter  B_PERIOD = 8*K_PERIOD;
parameter  TB_RUNTIME = B_PERIOD*110;

//I/O
reg b_clk;    //BUFFERING CLOCK
reg k_clk;    //KERNEL CLOCK
reg rst_n;    //ACTIVE-LOW RESET
//BINARY IN 
reg valid_in;
reg [DSIZE-1:0] data_in;
//BINARY RNG
reg             i_RNG_valid;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data0;  
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data1;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data2;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data3;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data4;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data5;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data6;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data7;
reg [RNG_TOTAL_WIDTH-1:0] i_RNG_data8;
//BINARY OUT
wire [DSIZE-1:0] data_out;

//B_CLK & K_CLK
initial b_clk = 1'b0;
always #(B_PERIOD) b_clk <= ~b_clk;
initial k_clk = 1'b0;
always #(K_PERIOD) k_clk <= ~k_clk;

//DUT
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
    .read_b2s_enable          ( read_b2s_enable          ),
    .first_packet             ( first_packet             ),
    .last_packet              ( last_packet              ),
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

reg [8-1:0] i;
wire[8-1:0]wi;
initial begin
    i=0;
end
always @(posedge b_clk ) begin
    i = i + 1'b1;
end
assign wi =i;
//SIMULATION
initial begin
    i=0;

    rst_n = 1'b1;
    #(2*K_PERIOD)

    rst_n = 1'b0;
    #(2*K_PERIOD)

    rst_n = 1'b1;
    #(2*K_PERIOD)

    repeat (100) begin
        data_in     = wi; 
        valid_in    = 1'b1;
        i_RNG_valid = 1'b1;
        i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random}};
        i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random}};
        #(2*K_PERIOD);
    end

    //input invalid    
    data_in     = {STOCHASTIC_PACKET_COUNT{$random}};
    valid_in    = 1'b0;
    i_RNG_valid = 1'b1;
    i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random}};
    #(2*K_PERIOD);

    //rng invalid    
    data_in     = {STOCHASTIC_PACKET_COUNT{$random}};
    valid_in    = 1'b1;
    i_RNG_valid = 1'b0;
    i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random}};
    i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random}};
    #(2*K_PERIOD);
    #(2*B_PERIOD*1000);
    $stop;
end

endmodule

