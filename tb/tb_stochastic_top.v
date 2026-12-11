`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.06.2023 09:35:11
// Design Name: 
// Module Name: tb_stochastic_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_stochastic_top();
parameter INFILE  = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/in1.dat";
//parameter OUTFILE2 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/out1_stochastic_ALL_STAGES_im500_T256_P16.dat";
parameter OUTFILE0 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io3/out1_MF00_v940_stoch_T32_P8.dat";
parameter OUTFILE1 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io3/out1_MFGF_v940_stoch_T32_P8.dat";
parameter OUTFILE2 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io3/out1_ALL0_v940_stoch_T32_P8.dat";
//-----------------------------------------------------------------------------

/*
//tested versions
========|===========================================================|===============================================|===========|=========================
        |                                   GF                      |                       SF                      |           |
========|===========================================================|===============================================|===========|
    v   |   adder   |   b2s         |   csng    |   values  |   ~?  |   adder   |   b2s         |   CSNG    |   ~?  |   DONE?   |   COMMENTS?
========|===========================================================|===========|===============|===========|=======|===========|=========================
    901 |   4       |   012345678   |   XXXXXXX |   163264  |   Y   |   4       |   012345678   |   XXXXX   |   Y   |   ?       |
    902 |   6       |   012345678   |   012EEEE |   163264  |   Y   |   6       |   012345678   |   01234   |   Y   |   ?       |
========|===========================================================|===========================================================|
    903 |   4       |   000000000   |   XXXXXXX |   163264  |   Y   |   4       |   000000000   |   01234   |   Y   |   ?       |
    904 |   6       |   000000000   |   000EEEE |   163264  |   Y   |   6       |   000000000   |   01234   |   Y   |   ?       |
========|===========================================================|===========================================================|
    905 |   4       |   000000000   |   000EEEE |   163264  |   Y   |   4       |   012345678   |   XXXXX   |   Y   |   ?       |
    906 |   6       |   000000000   |   000EEEE |   163264  |   Y   |   6       |   012345678   |   01234   |   Y   |   ?       |
    907 |   6       |   012345678   |   1234567 |   163264  |   Y   |   6       |   012345678   |   12345   |   Y   |   Y       |
========|===========================================================|===============================================|===========|=========================
Conclusion from the above:
    -   The RNGs for B2S in all stages (SF not necessarily) will be correlated. the chosen RNG is RNG #0.
    -   Next, I am testing the un/corrrelation of the CSNGs between themselves. 
    -   Adder version 6 will be focused on, as it is the one that relies on CSNGs.
    -   CSNG will be fixed to have 1cc delay
    - there might have been an erro in the above table though, as the CSNG_COUNT parameter mismatched the RNGs passed into SGF_v6.v
*/
//BASIC PARAMETERS
//DUT PARAMETERS
//image
//parameter IMAGE_WIDTH  = 10;
//parameter IMAGE_LENGTH = 10;
parameter IMAGE_WIDTH  = 256;
parameter IMAGE_LENGTH = 256;
parameter IMAGE_SIZE   = IMAGE_WIDTH * IMAGE_LENGTH;
parameter SAMPLES = IMAGE_SIZE;
//binary
parameter DSIZE = 8;
//total
parameter STOCHASTIC_TOTAL_LENGTH  = 32;//T
parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH);
//packet
parameter STOCHASTIC_PACKET_LENGTH = 8;
parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH);
//count
parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH;
parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT);
parameter SCALE_FACTOR = TOTAL_SCALE - PACKET_SCALE;
//rng
parameter RNG_TOTAL_WIDTH = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE; //16 x [LFSR_SIZE]-bit values
//TB PARAMETERS
parameter  K_PERIOD = 2;
parameter  B_PERIOD = STOCHASTIC_PACKET_COUNT*K_PERIOD;
//parameter PADDING_DELAY         =   B_PERIOD * (IMAGE_WIDTH + 2);
//parameter TB_RUNTIME            =   2 * B_PERIOD * ( IMAGE_SIZE + 100);
parameter TB_RUNTIME            =   2 * B_PERIOD * ( IMAGE_SIZE + 1000);
//-----------------------------------------------------------------------------
//TB CONTROL

//DUT I/O
reg b_clk;    //BUFFERING CLOCK
reg k_clk;    //KERNEL CLOCK
reg rst_n;    //ACTIVE-LOW RESET
reg valid_in;
reg frame_start;
reg [DSIZE-1:0] data_in;
wire valid_out,vout0,vout1,vout2;
//wire [DSIZE-1:0] data_out,dout0,dout1,dout2;
wire [TOTAL_SCALE-1:0] data_out,dout0,dout1,dout2;
//-----------------------------------------------------------------------------
//FILE I/O
//   (pixel size)   (name)     <-----(length)---->
reg [DSIZE-1 : 0]   mem_in     [0 : IMAGE_SIZE-1];
// reg [DSIZE-1 : 0]   mem_out    [0 : IMAGE_SIZE-1];
integer i,j;
//READ FROM INPUT FILE
integer data_file_in; // file handler
integer scan_file_in; // file handler
`define NULL 0    
initial begin
  data_file_in = $fopen(INFILE, "r");
  if (data_file_in == `NULL) begin
    $display("data_file_in handle was NULL");
    $finish;
  end else begin
      for (i=0; i < IMAGE_SIZE; i=i+1)begin
          scan_file_in = $fscanf(data_file_in, "%d\n", mem_in[i]); 
      end
  end
end
//-----------------------------------------------------------------------------
//WRITE TO OUTPUT FILE
reg [$clog2(IMAGE_SIZE)-1 : 0] write_counter[0:3-1];
integer data_file_out0,data_file_out1,data_file_out2;
initial begin
    data_file_out0 = $fopen(OUTFILE0, "w");
    data_file_out1 = $fopen(OUTFILE1, "w");
    data_file_out2 = $fopen(OUTFILE2, "w");
    write_counter[0] = 0;
    write_counter[1] = 0;
    write_counter[2] = 0;
end
always @(posedge b_clk) begin 
    if(vout0)begin
        write_counter[0] <= write_counter[0] + 'd1;
        $fwrite(data_file_out0,dout0);
        $fwrite(data_file_out0,"\n");
    end
    if(vout1)begin
        write_counter[1] <= write_counter[1] + 'd1;
        $fwrite(data_file_out1,dout1);
        $fwrite(data_file_out1,"\n");
    end
    if(vout2)begin
        write_counter[2] <= write_counter[2] + 'd1;
        $fwrite(data_file_out2,dout2);
        $fwrite(data_file_out2,"\n");
    end
end
//PASS THE READ PIXELS INTO THE DUT
integer k=0;
initial begin
    #(2 * B_PERIOD);
    frame_start = 1'b1;
    #(2 * B_PERIOD);
    repeat(SAMPLES) begin
        #(2 * B_PERIOD);
        frame_start = 1'b0;
        valid_in = 1'b1;
        data_in = mem_in[k];
        k=k+1;    
    end
//    #(2 * B_PERIOD);
//    data_in = mem_in[k];//{8{1'bz}};   
//    valid_in = 1'b1;//1'b0;
    #(2 * B_PERIOD);
    data_in = {8{1'bz}};   
    valid_in = 1'b0;
end
//-----------------------------------------------------------------------------
//B_CLK & K_CLK
initial b_clk = 1'b0;
always #(B_PERIOD) b_clk <= ~b_clk;
initial k_clk = 1'b0;
always #(K_PERIOD) k_clk <= ~k_clk;
//-----------------------------------------------------------------------------
//DUT
//stochastic_top#(
stochastic_top#(
    .IMAGE_WIDTH              ( IMAGE_WIDTH ),
    .IMAGE_LENGTH             ( IMAGE_WIDTH ),
    .STOCHASTIC_TOTAL_LENGTH  ( STOCHASTIC_TOTAL_LENGTH ),
    .STOCHASTIC_PACKET_LENGTH ( STOCHASTIC_PACKET_LENGTH ),
    .DSIZE                    ( DSIZE )//,
)u_stochastic_top(
    .b_clk                    ( b_clk                    ),
    .k_clk                    ( k_clk                    ),
    .rst_n                    ( rst_n                    ),
    .frame_start              ( frame_start ),
    .valid_in                 ( valid_in                 ),
    .data_in                  ( data_in                  ),
    .data_out_valid           ( valid_out           ),
    .data_out                 ( data_out                 ),
    
    .dout0(dout0),
    .dout1(dout1),
    .dout2(dout2),
    .vout0(vout0),
    .vout1(vout1),
    .vout2(vout2)
);

//SIMULATION
initial begin
    rst_n = 1'b1;
    valid_in = 1'b0;

    #(2*K_PERIOD)

    rst_n = 1'b0;
    #(2*K_PERIOD)

    rst_n = 1'b1;
    #(2*K_PERIOD)
    
    #(TB_RUNTIME)

    $fclose(data_file_in);
    $fclose(data_file_out2);
    $fclose(data_file_out1);
    $fclose(data_file_out0);
    $finish;
end
/*
-uses 512 GF values
-uses rng0 for correlated B2S, and rng1 for correlated CSNG.
============================================================================================================================================================================
        |                                   GF          |                     SF                        |           |                               |
        |-----------------------------------------------|-----------------------------------------------|-----------|   WHAT IS BEING DONE HERE?    |   OUTPUT COMMENTS?
    v   |   adder   |   B2S         |   CSNG    |   ~?  |   adder   |   B2S         |   CSNG    |   ~?  |   DONE?   |                               |
========|===============================================|===============================================|===========|===============================|=======================
    910 |   V4      |   012345678   |   123XXXX |   Y   |   V4      |   012345678   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |   
    911 |   V4      |   012345678   |   123XXXX |   Y   |   V4      |   000000000   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |   
    912 |   V4      |   012345678   |   111XXXX |   Y   |   V4      |   012345678   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |
    913 |   V4      |   012345678   |   111XXXX |   Y   |   V4      |   000000000   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |
========|===============================================|===============================================|===========|===============================|=======================
    914 |   V4      |   000000000   |   123XXXX |   Y   |   V4      |   012345678   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |   
    915 |   V4      |   000000000   |   123XXXX |   Y   |   V4      |   000000000   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |   
    916 |   V4      |   000000000   |   111XXXX |   Y   |   V4      |   012345678   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |
    917 |   V4      |   000000000   |   111XXXX |   Y   |   V4      |   000000000   |   XXXXX   |   Y   |   Y       |  TESTING THE GF STAGE FIRST   |
========|===============================================|===============================================|===========|===============================|=======================
Testing V6
========|===============================================|===============================================|===========|===============================|=======================
    918 |   V6      |   012345678   |   1234567 |   Y   |   V6      |   012345678   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    919 |   V6      |   012345678   |   1234567 |   Y   |   V6      |   012345678   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |   
    91A |   V6      |   012345678   |   1234567 |   Y   |   V6      |   000000000   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91B |   V6      |   012345678   |   1234567 |   Y   |   V6      |   000000000   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |   
    91C |   V6      |   012345678   |   1111111 |   Y   |   V6      |   012345678   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91D |   V6      |   012345678   |   1111111 |   Y   |   V6      |   012345678   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91E |   V6      |   012345678   |   1111111 |   Y   |   V6      |   000000000   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91F |   V6      |   012345678   |   1111111 |   Y   |   V6      |   000000000   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
========|===============================================|===============================================|===========|===============================|=======================
    91G |   V6      |   000000000   |   1234567 |   Y   |   V6      |   012345678   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91H |   V6      |   000000000   |   1234567 |   Y   |   V6      |   012345678   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |   
    91I |   V6      |   000000000   |   1234567 |   Y   |   V6      |   000000000   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91J |   V6      |   000000000   |   1234567 |   Y   |   V6      |   000000000   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |   
    91K |   V6      |   000000000   |   1111111 |   Y   |   V6      |   012345678   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91L |   V6      |   000000000   |   1111111 |   Y   |   V6      |   012345678   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91M |   V6      |   000000000   |   1111111 |   Y   |   V6      |   000000000   |   12345   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
    91N |   V6      |   000000000   |   1111111 |   Y   |   V6      |   000000000   |   11111   |   Y   |   N       |  TESTING THE GF STAGE FIRST   |
========|===============================================|===============================================|===========|===============================|=======================
Debugging the RNGs, with higher T (possibly), based on the version 91N.
========|=======|=======|===============================|================================================================================================================
    v   |   T   |   P   |   comment                     |   edits
========|=======|=======|===============================|================================================================================================================   
91N=920 |   8   |   8   |   the original                |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout==MAX_VALUE)?(MAX_VALUE-1):(dout)) << (BIN_SIZE-TOTAL_SCALE));Y
    921 |   8   |   8   |   NA                          |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
    922 |   8   |   8   |   edited @CSNG vals, with '-1'|   s2b_binary_data_out = (((dout=='d0)?('d0):(dout)) << (BIN_SIZE-TOTAL_SCALE));Y
    923 |   8   |   8   |   only HALF CSNG has '-1'     |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout==MAX_VALUE)?(MAX_VALUE-1):(dout)) << (BIN_SIZE-TOTAL_SCALE));Y
    924 |   8   |   8   |   only HALF CSNG has '-1'     |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
    925 |   8   |   8   |   CORRELATION:00,00,00,HALF-1 |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
    926 |   8   |   8   |   CORRELATION:00,01,00,HALF-1 |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));
    928 |   8   |   8   |   CORRELATION:00,10,00,HALF-1 |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));
    929 |   8   |   8   |   CORRELATION:00,11,00,HALF-1 |   s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
    930 |   8   |   8   |   CORRELATION:10,11,11,HALF-1 |   CSNGs:0,    s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
    931 |   8   |   8   |   CORRELATION:00,11,11,HALF   |   CSNGs:0,    s2b_binary_data_out = (((dout=='d0)?('d0):(dout-1)) << (BIN_SIZE-TOTAL_SCALE));Y
========|=======|=======|===============================|================================================================================================================    
version 931 is the first good image. here is the setup:
    -CORRELATION:   00_11_11
    -GAUSSIAN CSNG: each kernel value has its own CSNG. {~7~6~5~4~3~2~1~0} and the output is OR gate.
    -GAUSSIAN CSNG: no -1 in any Value.
========|=======|=======|===============================|================================================================================================================
    932 |   8   |   8   |   CORRELATION:1X_11_11,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->v6   |   Y
    933 |   8   |   8   |   CORRELATION:1X_11_11,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;fix GF/SF. change correlation only.
    934 |   8   |   8   |   CORRELATION:0X_11_11,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;meh and noisy
    935 |   8   |   8   |   CORRELATION:1X_11_00,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;region filling. 1x_11_00 is very bad
    936 |   8   |   8   |   CORRELATION:1X_11_10,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;
    937 |   8   |   8   |   CORRELATION:1X_01_11,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;meh GF,noisy SF. v6 SF add bad too
    939 |   8   |   8   |   CORRELATION:1X_01_11,HALF   |   GF:mul->or,sh0  ,   SF:v6->xorSUB->or   |   Y;
========|=======|=======|===============================|================================================================================================================
-Concluding, v936 has been chosen.
========|=======|=======|===============================|================================================================================================================
936=940 |   8   |   8   |   trying b_clk at RNG9
*/
endmodule
