module multiplier_21_unipolar_v3 #(
    parameter SNB_LENGTH     =   2**8
) (
    //A
    input   [SNB_LENGTH-1:0] i_SNB_A,
    //B
    input   [SNB_LENGTH-1:0] i_SNB_B,
    //Z=AB
    output  [SNB_LENGTH-1:0]  o_SNB_Z
);
assign o_SNB_Z          =   i_SNB_A & i_SNB_B;

endmodule
/*
multiplier_21_unipolar_v3#(
    .SNB_LENGTH   ( 2**8 )
)u_multiplier_21_unipolar_v3(
    .i_SNB_A ( i_SNB_A ),
    .i_SNB_B ( i_SNB_B ),
    .o_SNB_Z  ( o_SNB_Z  )
);
*/