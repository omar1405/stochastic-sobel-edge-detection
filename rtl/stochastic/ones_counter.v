`timescale 1ns / 1ps
module ones_conuter #(
    parameter   DATA_WIDTH  = 256,
    parameter   COUNT_WIDTH = $clog2(DATA_WIDTH)
) (
    input                           i_clk,
    input                           i_rst,
    input                           i_valid,
    input      [DATA_WIDTH-1:0]     i_data,
    output reg                      o_valid,
    output reg [COUNT_WIDTH:0]      o_count
);
integer i;
reg [COUNT_WIDTH:0] temp;
always @(*) begin
	temp	=	0;
	for ( i=0; i<DATA_WIDTH; i=i+1 ) begin
        temp = temp + i_data[i];
    end
end

always @(posedge i_clk, posedge i_rst) begin
    if (i_rst) begin
        o_valid <=	1'b0;
        o_count	<=	{COUNT_WIDTH{1'b0}};
    end else begin
        o_valid <=	i_valid;
        o_count	<=	temp;
    end
end

endmodule

/*
ones_conuter#(
    .DATA_WIDTH ( 256 )
)u_ones_conuter(
    .i_clk      ( i_clk      ),
    .i_valid    ( i_valid    ),
    .i_data     ( i_data     ),
    .o_valid    ( o_valid    ),
    .o_count    ( o_count    )
);
*/
