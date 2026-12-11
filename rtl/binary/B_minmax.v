`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.03.2023 17:12:51
// Design Name: 
// Module Name: B_minmax_block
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



module B_minmax (
    input                       i_valid,
    input                       i_rst,
    input                       i_clk,
    input  [8-1:0]       i_px1,
    input  [8-1:0]       i_px2,
    output reg [8-1:0]   o_px_min,
    output reg [8-1:0]   o_px_max,
    output reg                  o_valid
);
//localparam PX_WIDTH = 8;
//if you to set it as a sequential circuit:
//wire [8-1:0] w_min, w_max;
//assign w_min = (i_px1 <= i_px2)?(i_px1):(i_px2);
//assign w_max = (i_px1  > i_px2)?(i_px1):(i_px2);
always @(posedge i_clk) begin
	if (i_rst) begin
		o_px_min <= 'd0;
		o_px_max <= 'd0;
		o_valid  <= 1'b0;
	end else if (i_px1 <= i_px2) begin
		o_px_min <= i_px1;
		o_px_max <= i_px2;
		o_valid  <= i_valid;
	end else begin
		o_px_min <= i_px2;
		o_px_max <= i_px1;
		o_valid  <= i_valid;
	end
 end
//if you to set it as a combinational circuit:
// assign o_px_min =   (i_valid)?
//                         ((i_px1 <= i_px2)?(i_px1):(i_px2)):
//                         {PX_WIDTH{1'bz}};

// assign o_px_max =   (i_valid)?
//                         ((i_px1 >  i_px2)?(i_px1):(i_px2)):
//                         {PX_WIDTH{1'bz}};
// assign o_valid = i_valid;

endmodule
