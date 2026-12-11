`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 19.03.2023 17:12:51
// Design Name: 
// Module Name: pxBuffer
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


module pxBuffer #(
    parameter DELAY = 6,
    parameter PX_WIDTH = 8
) (
    input                  i_clk,
    input [PX_WIDTH-1:0]   i_data,
    output[PX_WIDTH-1:0]   o_data
);

reg [PX_WIDTH-1:0] delay_ffs [0:DELAY];
integer i;
always@(posedge i_clk) begin
       for(i = DELAY; i > 0; i=i-1) begin
          delay_ffs[i] <= delay_ffs[i-1];
       end
       delay_ffs[0] <= i_data;
end
assign o_data = delay_ffs[DELAY];

endmodule
