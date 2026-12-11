`timescale 1ns / 1ps
module adder_41_v6 #(
    parameter SNB_LENGTH     =   2**8
) (
    //sel
    input  [SNB_LENGTH-1:0]  i_sel_0,
    input  [SNB_LENGTH-1:0]  i_sel_1,
    //A
    input  [SNB_LENGTH-1:0]  i_SNB_A,
    //B
    input  [SNB_LENGTH-1:0]  i_SNB_B,
    //C
    input   [SNB_LENGTH-1:0] i_SNB_C,
    //D
    input   [SNB_LENGTH-1:0] i_SNB_D,
    //Z=A+B+C+D
    output  [SNB_LENGTH-1:0] o_SNB_Z
);
//-----------------------------------------------------------------------------
wire [SNB_LENGTH-1:0] o_SNB_AB,o_SNB_CD;
//-----------------------------------------------------------------------------
genvar i;
//A+B
adder_21_v6#(
    .SNB_LENGTH   ( SNB_LENGTH )
)u_adder_21_v6_0(
    .i_sel_0 ( i_sel_0 ),
    .i_SNB_A ( i_SNB_A  ),
    .i_SNB_B ( i_SNB_B  ),
    .o_SNB_Z ( o_SNB_AB )
);
//C+D
adder_21_v6#(
    .SNB_LENGTH   ( SNB_LENGTH )
)u_adder_21_v6_1(
    .i_sel_0 ( i_sel_0 ),
    .i_SNB_A ( i_SNB_C  ),
    .i_SNB_B ( i_SNB_D  ),
    .o_SNB_Z ( o_SNB_CD )
);
//Z=A+B+C+D
adder_21_v6#(
    .SNB_LENGTH   ( SNB_LENGTH )
)u_adder_21_v6_2(
    .i_sel_0 ( i_sel_1 ),
    .i_SNB_A ( o_SNB_AB  ),
    .i_SNB_B ( o_SNB_CD  ),
    .o_SNB_Z ( o_SNB_Z )
);

// adder_21_v4#(
//     .SNB_LENGTH ( SNB_LENGTH )
// )u_adder_21_v4_ab(
//     .i_SNB_A ( i_SNB_A  ),
//     .i_SNB_B ( i_SNB_B  ),
//     .o_SNB_Z ( o_SNB_AB )
// );
// //C+D
// adder_21_v4#(
//     .SNB_LENGTH ( SNB_LENGTH )
// )u_adder_21_v4_cd(
//     .i_SNB_A ( i_SNB_C  ),
//     .i_SNB_B ( i_SNB_D  ),
//     .o_SNB_Z ( o_SNB_CD )
// );
// //A+B+C+D
// adder_21_v4#(
//     .SNB_LENGTH ( SNB_LENGTH )
// )u_adder_21_v4_z(
//     .i_SNB_A ( o_SNB_AB  ),
//     .i_SNB_B ( o_SNB_CD  ),
//     .o_SNB_Z ( o_SNB_Z )
// );

endmodule
/*
adder_21_v3#(
    .SNB_LENGTH   ( 2**8 )
)u_adder_21_v3(
    .i_SNB_A ( i_SNB_A ),
    .i_SNB_B ( i_SNB_B ),
    .o_SNB_Z ( o_SNB_Z  )
);
*/
