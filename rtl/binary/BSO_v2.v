`timescale 1ns / 1ps
module BSO_v2 #(
    parameter PX_WIDTH = 8,
    parameter KERNEL_SIZE = 3**2
) (
    input                                   i_clk,
    input                                   i_rst,
    input                                   ii_active_out_frame,
    //frame tag
    output                                  oo_active_out_frame,
    input [ PX_WIDTH - 1 : 0]  i_px_data0,
    input [ PX_WIDTH - 1 : 0]  i_px_data1,
    input [ PX_WIDTH - 1 : 0]  i_px_data2,
    input [ PX_WIDTH - 1 : 0]  i_px_data3,
    input [ PX_WIDTH - 1 : 0]  i_px_data4,
    input [ PX_WIDTH - 1 : 0]  i_px_data5,
    input [ PX_WIDTH - 1 : 0]  i_px_data6,
    input [ PX_WIDTH - 1 : 0]  i_px_data7,
    input [ PX_WIDTH - 1 : 0]  i_px_data8,
    input                                   i_px_valid,
    output reg [PX_WIDTH-1:0]               o_px_SO_data,
    output reg                              o_px_SO_valid
);
// Kernel Definition
//
//          |-1   0  +1|              |-1  -2  -1|
//  gx  =   |-2   0  +2|,     gx  =   | 0   0   0|;
//          |-1   0  +1|              |+1  +2  +1|
// i.e.:
//  gx = (px3-px1)+(px6-px4)<<<1 + (px9-px7);
//  gy = (px7-px1)+(px8-px2)<<<1 + (px9-px3);


//parameters
localparam MAX_VALUE = 2**PX_WIDTH-1;
localparam KERNEL_VAL_SIZE  = 3;
localparam MULTIPLY_SIZE    = KERNEL_VAL_SIZE + PX_WIDTH;
localparam SUM_SIZE         = $clog2(MAX_VALUE*KERNEL_SIZE);
localparam ABS_SIZE         = $clog2(2*(2**SUM_SIZE));
localparam SOBEL_THRESHOLD  = 2**(10-1);
//frame signal propagation
reg frame_propagate[0:3-1];
// input recieval
genvar i;
wire signed [PX_WIDTH-1+1:0]         w_in_px [0:KERNEL_SIZE-1];//extrabit for +ve sign
// generate
// for ( i = 0; i < KERNEL_SIZE; i = i + 1) begin	:	DEONC_IN
    assign w_in_px[0] = {1'b0,i_px_data0};
    assign w_in_px[1] = {1'b0,i_px_data1};
    assign w_in_px[2] = {1'b0,i_px_data2};
    
    assign w_in_px[3] = {1'b0,i_px_data3};
    assign w_in_px[4] = {1'b0,i_px_data4};
    assign w_in_px[5] = {1'b0,i_px_data5};

    assign w_in_px[6] = {1'b0,i_px_data6};
    assign w_in_px[7] = {1'b0,i_px_data7};
    assign w_in_px[8] = {1'b0,i_px_data8};
// end
// endgenerate

// kernels
reg signed [KERNEL_VAL_SIZE-1:0]  x_kernel [0:KERNEL_SIZE-1];
reg signed [KERNEL_VAL_SIZE-1:0]  y_kernel [0:KERNEL_SIZE-1];
always@(posedge i_clk) begin
    x_kernel[0] <=  -3'sd1;   y_kernel[0] <= -3'sd1;
    x_kernel[1] <=  -3'sd2;   y_kernel[1] <= +3'sd0;
    x_kernel[2] <=  -3'sd1;   y_kernel[2] <= +3'sd1;
    x_kernel[3] <=  +3'sd0;   y_kernel[3] <= -3'sd2;
    x_kernel[4] <=  +3'sd0;   y_kernel[4] <= +3'sd0;
    x_kernel[5] <=  +3'sd0;   y_kernel[5] <= +3'sd2;
    x_kernel[6] <=  +3'sd1;   y_kernel[6] <= -3'sd1;
    x_kernel[7] <=  +3'sd2;   y_kernel[7] <= +3'sd0;
    x_kernel[8] <=  +3'sd1;   y_kernel[8] <= +3'sd1;
end

// MUL op
integer j,k;
reg signed [MULTIPLY_SIZE-1:0] r_gx_mul_data[0:KERNEL_SIZE-1];
reg signed [MULTIPLY_SIZE-1:0] r_gy_mul_data[0:KERNEL_SIZE-1];
reg r_gxy_mul_valid;
always@(posedge i_clk) begin
    if (i_rst) begin
        for(j=0; j<KERNEL_SIZE; j=j+1) begin	:	MUL_RESET_CASE
            r_gx_mul_data[j] <= 'd0;
            r_gy_mul_data[j] <= 'd0;
        end
        frame_propagate[0] <= 1'b0;
        r_gxy_mul_valid <= 1'b0;
    end else begin
       for(k=0; k<KERNEL_SIZE; k=k+1) begin	:	MUL_ACTIVE_CASE
            r_gx_mul_data[k] <= x_kernel[k] * w_in_px[k];
            r_gy_mul_data[k] <= y_kernel[k] * w_in_px[k];
        end
        r_gxy_mul_valid <= i_px_valid; 
        frame_propagate[0] <= ii_active_out_frame;
    end
end

// SUM op
reg signed [SUM_SIZE-1:0] r_gx_sum_data, r_gx_sum_data_temp;
reg signed [SUM_SIZE-1:0] r_gy_sum_data, r_gy_sum_data_temp;
reg r_gxy_sum_valid;
//-combinational
always@(*) begin
    //we do it combinational to be able to intiialize it as 0.
    r_gx_sum_data_temp = 0;
    r_gy_sum_data_temp = 0;
    for(j=0; j < KERNEL_SIZE; j = j + 1) begin	:	SUM_X
        r_gx_sum_data_temp = $signed(r_gx_sum_data_temp + r_gx_mul_data[j]);
    end
    for(j=0; j < KERNEL_SIZE; j = j + 1) begin	:	SUM_Y
        r_gy_sum_data_temp = $signed(r_gy_sum_data_temp + r_gy_mul_data[j]);
    end
end
//-sequential
always@(posedge i_clk) begin
    r_gx_sum_data <= $signed(r_gx_sum_data_temp);
    r_gy_sum_data <= $signed(r_gy_sum_data_temp);
    r_gxy_sum_valid <= r_gxy_mul_valid; 
    if (i_rst) begin
        frame_propagate[1] <= 1'b0;
    end else begin
        frame_propagate[1] <= frame_propagate[0];
    end
end

//OUT
//-combinationals
//making sure gx_sum and gy_sum is unsigned, by testing if it is negative and converting it from 2'sC back to unsigned bits
wire [ABS_SIZE-2:0] r_gx_abs_data_temp; assign r_gx_abs_data_temp = (r_gx_sum_data[SUM_SIZE-1]==1'b1)?
                                                                        $unsigned({1'b0,$unsigned(~r_gx_sum_data[SUM_SIZE-1:0]+1)})
                                                                        :$unsigned({1'b0,$unsigned(r_gx_sum_data[SUM_SIZE-1:0])});
wire [ABS_SIZE-2:0] r_gy_abs_data_temp; assign r_gy_abs_data_temp = (r_gy_sum_data[SUM_SIZE-1]==1'b1)?
                                                                        $unsigned({1'b0,$unsigned(~r_gy_sum_data[SUM_SIZE-1:0]+1)})
                                                                        :$unsigned({1'b0,$unsigned(r_gy_sum_data[SUM_SIZE-1:0])}); 
reg         [ABS_SIZE-1:0] r_gr_abs_data_temp;
always@(*)begin
    r_gr_abs_data_temp = r_gx_abs_data_temp + r_gy_abs_data_temp;
end
//-sequential
localparam SAT_THRESHOLD = MAX_VALUE;
always@(posedge i_clk) begin
    if (i_rst) begin
        o_px_SO_data    <= 'd0;
        o_px_SO_valid   <= 1'b0;
        frame_propagate[2] <= 1'b0;
    end else begin
        if(r_gxy_sum_valid)begin    //satuartion function
            if($unsigned(r_gr_abs_data_temp) >= SAT_THRESHOLD)begin
                o_px_SO_data <= MAX_VALUE;
            end else begin
                o_px_SO_data <= $unsigned(r_gr_abs_data_temp[PX_WIDTH-1:0]);
            end
        end
        o_px_SO_valid <= r_gxy_sum_valid; 
        frame_propagate[2] <= frame_propagate[1];
    end
end

assign oo_active_out_frame = frame_propagate[2];

endmodule
