module dff_delay #(
    parameter DELAY         = 6,
    parameter DATA_WIDTH    = 256
) (
    input                   i_clk,
    input [DATA_WIDTH-1:0]  i_data,
    output[DATA_WIDTH-1:0]  o_data
);

reg [DATA_WIDTH-1:0] delay_ffs [0:DELAY-1];
integer i;
always@(posedge i_clk) begin
       for( i=0; i<DELAY; i=i+1) begin
            if ( i==0 ) begin
                delay_ffs[i] <= i_data;
            end else begin
                delay_ffs[i] <= delay_ffs[i-1];
            end
       end
end
assign o_data = delay_ffs[DELAY-1];

endmodule
//--------------------------------------------------------------------------------------------------
/*
dff_delay#(
    .DELAY      ( ),
    .DATA_WIDTH ( )
)u_dff_delay(
    .i_clk      ( i_clk  ),
    .i_data     ( i_data ),
    .o_data     ( o_data  )
);
*/