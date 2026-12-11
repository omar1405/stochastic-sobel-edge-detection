`timescale 1ns / 1ps
module BGF_v2 #(
    parameter PX_WIDTH = 8,
    parameter KERNEL_SIZE = 9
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
    output reg [PX_WIDTH-1:0]               o_px_GF_data,
    output reg                              o_px_GF_valid
);

//parameters
integer i;
localparam KERNEL_VAL_SIZE = 6;
localparam MULTIPLY_SIZE = KERNEL_VAL_SIZE + PX_WIDTH;
localparam SUM_SIZE = $clog2(2**PX_WIDTH * (19*4+32*4+52));
// internal registers
wire [KERNEL_VAL_SIZE-1:0]      kernel [KERNEL_SIZE-1:0];
reg  [MULTIPLY_SIZE-1:0]        r_mul_data[KERNEL_SIZE-1:0];
// log2(255*9)=12bits
reg [SUM_SIZE-1:0]              w_sum_data;
reg [SUM_SIZE-1:0]              r_sum_data;
// pipelining - validity signal
reg                             r_mul_valid;
reg                             r_sum_valid;
// pipelining - frame signal
reg frame_propagate[0:3-1];

// Kernel Definition
assign kernel[0] = 8'd19;     
assign kernel[1] = 8'd32;     
assign kernel[2] = 8'd19;
assign kernel[3] = 8'd32;     
assign kernel[4] = 8'd52;     
assign kernel[5] = 8'd32;
assign kernel[6] = 8'd19;     
assign kernel[7] = 8'd32;     
assign kernel[8] = 8'd19;
// MUL Op.
always@(posedge i_clk) begin
    if (i_rst) begin
        for(i=0; i<KERNEL_SIZE; i=i+1) begin
            r_mul_data[i] <= 'd0;
        end
        r_mul_valid <= 1'b0;
        frame_propagate[0] <= 1'b0;
    end else begin
    //    for(i=0; i<KERNEL_SIZE; i=i+1) begin
            r_mul_data[0] <= kernel[0] * i_px_data0;
            r_mul_data[1] <= kernel[1] * i_px_data1;
            r_mul_data[2] <= kernel[2] * i_px_data2;
            r_mul_data[3] <= kernel[3] * i_px_data3;
            r_mul_data[4] <= kernel[4] * i_px_data4;
            r_mul_data[5] <= kernel[5] * i_px_data5;
            r_mul_data[6] <= kernel[6] * i_px_data6;
            r_mul_data[7] <= kernel[7] * i_px_data7;
            r_mul_data[8] <= kernel[8] * i_px_data8;
        // end
        frame_propagate[0] <= ii_active_out_frame;
        r_mul_valid <= i_px_valid; 
    end
end
// Sum Op.
// - Comb
always@(*) begin
    //we do it combinational to be able to intiialize it as 0.
    w_sum_data = 0;
    for(i=0; i < KERNEL_SIZE; i = i + 1) begin
        w_sum_data = w_sum_data + r_mul_data[i];
    end
end
// - Seq
always@(posedge i_clk) begin
    if (i_rst) begin
        r_sum_data  <= 'd0;
        r_sum_valid <= 1'b0;
        frame_propagate[1] <= 1'b0;
    end else begin
        r_sum_data <= w_sum_data;
        r_sum_valid <= r_mul_valid;
        frame_propagate[1] <= frame_propagate[0];
    end
end
// kernel calculation
always@(posedge i_clk) begin
    if (i_rst) begin
        o_px_GF_data  <= 'd0;
        o_px_GF_valid <= 1'b0;
        frame_propagate[2] <= 1'b0;
    end else begin
        o_px_GF_data  <= r_sum_data/256;   //div by 256=2**8
        o_px_GF_valid <= r_sum_valid;
        frame_propagate[2] <= frame_propagate[1];
    end
end

assign oo_active_out_frame = frame_propagate[2];

endmodule
