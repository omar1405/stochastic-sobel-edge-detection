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


module tb_binary_top();
//                     D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/out1_MF00_
parameter INFILE  = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/in1.dat";
parameter OUTFILE2 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/out1_ALL0_binary_STAGES_im2.dat";
parameter OUTFILE1 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/out1_MFGF_binary_STAGES_im2.dat";
parameter OUTFILE0 = "D:/Projects/Quartus_Projects/stochastic_reborn/tb_io/out1_MF00_binary_STAGES_im2.dat";
//-----------------------------------------------------------------------------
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
//TB PARAMETERS
parameter  PERIOD = 2;
//parameter PADDING_DELAY         =   PERIOD * (IMAGE_WIDTH + 2);
parameter TB_RUNTIME            =   2 * PERIOD * ( IMAGE_SIZE + 1000);
//-----------------------------------------------------------------------------
//TB CONTROL

//DUT I/O
reg clk;    //BUFFERING CLOCK
reg rst_n;    //ACTIVE-LOW RESET
reg valid_in;
reg frame_start;
reg [DSIZE-1:0] data_in;
//wire valid_out;
//wire [DSIZE-1:0] data_out;
wire valid_out,vout0,vout1,vout2;
wire [DSIZE-1:0] data_out,dout0,dout1,dout2;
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

//WRITE TO OUTPUT FILE
reg [$clog2(IMAGE_SIZE)-1 : 0] write_counter[0:3-1];
integer data_file_out2;
integer data_file_out1;
integer data_file_out0;
initial begin
    data_file_out2 = $fopen(OUTFILE2, "w");
    data_file_out1 = $fopen(OUTFILE1, "w");
    data_file_out0 = $fopen(OUTFILE0, "w");
    write_counter[0] = 0;
    write_counter[1] = 0;
    write_counter[2] = 0;
end
always @(posedge clk) begin 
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
            $fwrite(data_file_out2,data_out);
            $fwrite(data_file_out2,"\n");
    end
//    if(valid_out)begin
////        if(write_counter==IMAGE_WIDTH-1-2)begin //IF 1 STAGES ONLY
////        if(write_counter==IMAGE_WIDTH-1-4)begin //IF 2 STAGES ONLY
////        if(write_counter==IMAGE_WIDTH-1-6)begin //IF 3 STAGES ONLY
////            write_counter <= 'd0;
////            $fwrite(data_file_out,data_out);
////            $fwrite(data_file_out,"\n");
////        end else begin 
//            write_counter <= write_counter + 'd1;
//            $fwrite(data_file_out,data_out);
//            $fwrite(data_file_out,"\n");
////        end
//    end
end
//PASS THE READ PIXELS INTO THE DUT
integer k=0;
initial begin
    #(6 * PERIOD);
    frame_start = 1'b1;
    repeat(SAMPLES) begin
        #(2 * PERIOD);
        frame_start = 1'b0;
        valid_in = 1'b1;
        data_in = mem_in[k];
        k=k+1;    
    end
//    #(2 * PERIOD);
//    data_in = mem_in[k];//{8{1'bz}};   
//    valid_in = 1'b1;//1'b0;
    #(2 * PERIOD);
    data_in = {8{1'bz}};   
    valid_in = 1'b0;
end
//-----------------------------------------------------------------------------
//clk 
initial clk = 1'b0;
always #(PERIOD) clk <= ~clk;
//-----------------------------------------------------------------------------
//DUT
binary_top#(
    .IMAGE_WIDTH              ( IMAGE_WIDTH ),
    .IMAGE_LENGTH             ( IMAGE_WIDTH ),
    .DSIZE                    ( DSIZE )//,
)u_binary_top(
    .clk            ( clk            ),
    .rst_n          ( rst_n          ),
    .frame_start    ( frame_start    ),
    .valid_in       ( valid_in       ),
    .data_in        ( data_in        ),
    .data_out_valid ( valid_out ),
    .data_out       ( data_out       ),
    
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

    #(2*PERIOD)

    rst_n = 1'b0;
    #(2*PERIOD)

    rst_n = 1'b1;
    #(2*PERIOD)
    
    #(TB_RUNTIME)

    $fclose(data_file_in);
    $fclose(data_file_out2);
    $fclose(data_file_out1);
    $fclose(data_file_out0);
    $finish;
end

endmodule