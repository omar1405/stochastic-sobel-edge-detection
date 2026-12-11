`timescale 1ns / 1ps
module adder_21_v6 #(
    parameter SNB_LENGTH     =   2**8
) (
    //sel
    input  [SNB_LENGTH-1:0] i_sel_0,
    //A
    input  [SNB_LENGTH-1:0] i_SNB_A,
    //B
    input  [SNB_LENGTH-1:0] i_SNB_B,
    //Z=A+B
    output [SNB_LENGTH-1:0] o_SNB_Z
);
//-----------------------------------------------------------------------------
//-----------------------------------------------------------------------------
genvar i;
generate
    for ( i = 0 ;  i < SNB_LENGTH; i = i + 1 ) begin	:	ADDV4_LOGIC
		  assign o_SNB_Z[i] = (i_sel_0[i])?(i_SNB_A[i]):(i_SNB_B[i]);
						// (~i_SNB_A[i] & ~i_SNB_B[i])?(1'b0):
						// (~i_SNB_A[i] &  i_SNB_B[i])?(1'b1):
						// ( i_SNB_A[i] & ~i_SNB_B[i])?(1'b0):(1'b1);
//						( i_SNB_A[i] &  i_SNB_B[i])?(1'b1):(the last one is implied.
    end
endgenerate 

endmodule
/*
adder_21_v6#(
    .SNB_LENGTH   ( SNB_LENGTH )
)u_adder_21_v6(
    .i_sel_0 ( i_sel_0 ),
    .i_SNB_A ( i_SNB_A ),
    .i_SNB_B ( i_SNB_B ),
    .o_SNB_Z ( o_SNB_Z  )
);
*/