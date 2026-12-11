`timescale 1ns/1ps
module tb_stochastic_kernel_io ();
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
    parameter STOCHASTIC_PACKET_LENGTH = 256;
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
parameter  B_PERIOD = STOCHASTIC_PACKET_LENGTH*K_PERIOD;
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
stochastic_kernel_io#(
    .IMAGE_WIDTH              ( IMAGE_WIDTH ),
    .IMAGE_LENGTH             ( IMAGE_WIDTH ),
    .STOCHASTIC_TOTAL_LENGTH  ( STOCHASTIC_TOTAL_LENGTH ),
    .STOCHASTIC_PACKET_LENGTH ( STOCHASTIC_PACKET_LENGTH ),
    .DSIZE                    ( DSIZE ),
    .IP_ID                    ( 0 )//,
    // .RNG_COUNT                ( $clog2(STOCHASTIC_PACKET_LENGTH) ),
    // .RNG_PACKET_WIDTH         ( STOCHASTIC_PACKET_LENGTH )
)u_stochastic_kernel_io(
    .b_clk                    ( b_clk                    ),
    .k_clk                    ( k_clk                    ),
    .rst_n                    ( rst_n                    ),
    .valid_in                 ( valid_in                 ),
    .data_in                  ( data_in                  ),
    .i_RNG_valid              ( i_RNG_valid              ),
    .i_RNG_data0              ( i_RNG_data0              ),
    .i_RNG_data1              ( i_RNG_data1              ),
    .i_RNG_data2              ( i_RNG_data2              ),
    .i_RNG_data3              ( i_RNG_data3              ),
    .i_RNG_data4              ( i_RNG_data4              ),
    .i_RNG_data5              ( i_RNG_data5              ),
    .i_RNG_data6              ( i_RNG_data6              ),
    .i_RNG_data7              ( i_RNG_data7              ),
    .i_RNG_data8              ( i_RNG_data8              ),
    .data_out                 ( data_out                 )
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

    repeat (IMAGE_WIDTH * IMAGE_LENGTH * STOCHASTIC_PACKET_COUNT * 2) begin
        data_in     = wi; 
        valid_in    = 1'b1;
        i_RNG_valid = 1'b1;
        i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
        #(2*K_PERIOD);
    end

//    //input invalid    
//    data_in     = {STOCHASTIC_PACKET_COUNT{$random%255}};
//    valid_in    = 1'b0;
//    i_RNG_valid = 1'b1;
//    i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    #(2*K_PERIOD);

//    //rng invalid    
//    data_in     = {STOCHASTIC_PACKET_COUNT{$random%255}};
//    valid_in    = 1'b1;
//    i_RNG_valid = 1'b0;
//    i_RNG_data0 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data1 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data2 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data3 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data4 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data5 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data6 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data7 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    i_RNG_data8 = {STOCHASTIC_PACKET_COUNT{$random%STOCHASTIC_PACKET_LENGTH}};
//    #(2*K_PERIOD);
    #(2*B_PERIOD*1000);
    $stop;
end

endmodule

