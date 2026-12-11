module sorter_21_v3 #(
    parameter SNB_LENGTH     =   2**8
) (
    //A
    input  [SNB_LENGTH-1:0] i_SNB_A,
    //B
    input  [SNB_LENGTH-1:0] i_SNB_B,
    //min(A,B)=Y=AB
    output [SNB_LENGTH-1:0] o_SNB_MIN,
    //max(A,B)=Z=A|B
    output [SNB_LENGTH-1:0] o_SNB_MAX
);
assign o_SNB_MIN    =   i_SNB_A & i_SNB_B;
assign o_SNB_MAX    =   i_SNB_A | i_SNB_B;

endmodule
/*
sorter_21_v3#(
    .SNB_LENGTH       ( 2**8 )
)u_sorter_21_v3(
    .i_SNB_A     ( i_SNB_A     ),
    .i_SNB_B     ( i_SNB_B     ),
    .o_SNB_MIN ( o_SNB_MIN ),
    .o_SNB_MAX ( o_SNB_MAX )
);
*/