`timescale 1ns / 1ps
module SGF_vSynopsys #(
    parameter SNB_LENGTH    =   2**3,
    parameter CSNG_COUNT    =   0,
    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH),
    parameter STOCHASTIC_PACKET_LENGTH = SNB_LENGTH,
    parameter RNG_TOTAL_WIDTH = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE
) (
    input                        i_rst,
    input                        i_clk,
    //first tag
    input                        in_first_packet,
    output reg                   out_first_packet,
    //rngs
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data0,

    //stochatic data in
    input                        i_SNB_valid,
    //9 pixels input
    input   [SNB_LENGTH-1:0]     i_SNB_0_data,
    input   [SNB_LENGTH-1:0]     i_SNB_1_data,
    input   [SNB_LENGTH-1:0]     i_SNB_2_data,
    input   [SNB_LENGTH-1:0]     i_SNB_3_data,
    input   [SNB_LENGTH-1:0]     i_SNB_4_data,
    input   [SNB_LENGTH-1:0]     i_SNB_5_data,
    input   [SNB_LENGTH-1:0]     i_SNB_6_data,
    input   [SNB_LENGTH-1:0]     i_SNB_7_data,
    input   [SNB_LENGTH-1:0]     i_SNB_8_data,
    //1 filtered pixel output
    output reg                   o_SNB_GF_valid,
    output reg [SNB_LENGTH-1:0]  o_SNB_GF_data
);
//INTERCONNECTS
//rngs
//mul,add, & out interconnects
wire [SNB_LENGTH-1:0]   in_SNB_data  [0:9-1];
wire [SNB_LENGTH-1:0]   mul_SNB_data [0:9-1];
wire [SNB_LENGTH-1:0]   add_SNB_data [0:8-1];
wire                   gaussian_valid[0:6-1];
//kernel binary values
localparam CORNER_DIV_BY    = 8;
localparam SIDE_DIV_BY      = 4;
localparam MIDDLE_DIV_BY    = 2;
localparam HALF_DIV_BY      = 2;
localparam CORNER_VALUE = STOCHASTIC_TOTAL_LENGTH/CORNER_DIV_BY;
localparam SIDE_VALUE   = STOCHASTIC_TOTAL_LENGTH/SIDE_DIV_BY  ;
localparam MIDDLE_VALUE = STOCHASTIC_TOTAL_LENGTH/MIDDLE_DIV_BY;
localparam HALF_VALUE   = STOCHASTIC_TOTAL_LENGTH/HALF_DIV_BY;
//kernel itself
wire [SNB_LENGTH-1:0] CSNG_data[0:CSNG_COUNT-1];
// reg [SNB_LENGTH-1:0] corner_kernel_stc;  
// reg [SNB_LENGTH-1:0] middle_kernel_stc;  
// reg [SNB_LENGTH-1:0] side_kernel_stc;    
// wire[SNB_LENGTH-1:0] wire_corner_kernel_stc;    assign wire_corner_kernel_stc = corner_kernel_stc;//CSNG_data[0];
// wire[SNB_LENGTH-1:0] wire_middle_kernel_stc;    assign wire_middle_kernel_stc = middle_kernel_stc;//CSNG_data[1];
// wire[SNB_LENGTH-1:0] wire_side_kernel_stc;      assign wire_side_kernel_stc   = side_kernel_stc;//CSNG_data[2];
wire [RNG_TOTAL_WIDTH-1:0]csng_rng_in;
assign csng_rng_in = ~i_RNG_data0;
reg [SNB_LENGTH-1:0] r_kernel_value[0:9-1];
wire[SNB_LENGTH-1:0] w_kernel_value[0:9-1];
assign w_kernel_value[0] = r_kernel_value[0];
assign w_kernel_value[1] = r_kernel_value[1];
assign w_kernel_value[2] = r_kernel_value[2];
assign w_kernel_value[3] = r_kernel_value[3];
assign w_kernel_value[4] = r_kernel_value[4];
assign w_kernel_value[5] = r_kernel_value[5];
assign w_kernel_value[6] = r_kernel_value[6];
assign w_kernel_value[7] = r_kernel_value[7];
assign w_kernel_value[8] = r_kernel_value[8];
//--------------------------------------------------------------------------------------------------------
genvar j;
generate
    if ( CSNG_COUNT != 0) begin
        for ( j = 0; j < CSNG_COUNT; j = j + 1 ) begin   :   CSNG_INST_GF
            CSNG#(
                 .TOTAL_SCALE  ( TOTAL_SCALE ),
                 .STOCHASTIC_PACKET_LENGTH ( SNB_LENGTH ),
                 .RATIO_VALUE              (
                                            (j==00)?(CORNER_VALUE   ):
                                            (j==01)?(SIDE_VALUE     ):
                                            (j==02)?(CORNER_VALUE   ):
                                            (j==03)?(SIDE_VALUE     ):
                                            (j==04)?(MIDDLE_VALUE   ):
                                            (j==05)?(SIDE_VALUE     ):
                                            (j==06)?(CORNER_VALUE   ):
                                            (j==07)?(SIDE_VALUE     ):
                                            (j==08)?(CORNER_VALUE   ):
                                            (0)
                                            )
            )u_CSNG(
                .clk                      ( i_clk                    ),
                .rst                      ( i_rst                    ),
                .i_RNG_data               ( csng_rng_in ),
                .o_CSNG_data              ( CSNG_data[j]             )
            );
        end
	end
endgenerate


//LAYER 0 - input wire assignment
assign gaussian_valid[0] = i_SNB_valid;
//first row
assign in_SNB_data[0] = i_SNB_0_data;
assign in_SNB_data[1] = i_SNB_1_data;
assign in_SNB_data[2] = i_SNB_2_data;
//second row
assign in_SNB_data[3] = i_SNB_3_data;
assign in_SNB_data[4] = i_SNB_4_data;
assign in_SNB_data[5] = i_SNB_5_data;
//third row
assign in_SNB_data[6] = i_SNB_6_data;
assign in_SNB_data[7] = i_SNB_7_data;
assign in_SNB_data[8] = i_SNB_8_data;
//selectors

//kernel values
always @(posedge i_clk ) begin
//    if (i_rst) begin
        r_kernel_value[0]   <=  CSNG_data[0];
        r_kernel_value[1]   <=  CSNG_data[1];
        r_kernel_value[2]   <=  CSNG_data[2];
        r_kernel_value[3]   <=  CSNG_data[3];
        r_kernel_value[4]   <=  CSNG_data[4];
        r_kernel_value[5]   <=  CSNG_data[5];
        r_kernel_value[6]   <=  CSNG_data[6];
        r_kernel_value[7]   <=  CSNG_data[7];
        r_kernel_value[8]   <=  CSNG_data[8];
end

//LAYER 1
// multiply instants
genvar mul_loop_var;
assign gaussian_valid[1] = gaussian_valid[0];
generate
    for (mul_loop_var = 0; mul_loop_var <= 8; mul_loop_var=mul_loop_var+1) begin :   MUL_INST
        if (mul_loop_var == 0 | mul_loop_var == 2 | mul_loop_var == 6 | mul_loop_var == 8) begin    :   MUL_CORNERS
            multiplier_21_unipolar_v3#(
                .SNB_LENGTH   ( SNB_LENGTH )
            )u_multiplier_21_unipolar_v3(
                .i_SNB_A ( in_SNB_data      [mul_loop_var] ),
                .i_SNB_B ( w_kernel_value   [mul_loop_var] ),
                .o_SNB_Z ( mul_SNB_data     [mul_loop_var] )
            );
        end else if (mul_loop_var == 1 | mul_loop_var == 3 | mul_loop_var == 5 | mul_loop_var == 7) begin   :   MUL_SIDES
            multiplier_21_unipolar_v3#(
                .SNB_LENGTH   ( SNB_LENGTH )
            )u_multiplier_21_unipolar_v3(
                .i_SNB_A ( in_SNB_data      [mul_loop_var] ),
                .i_SNB_B ( w_kernel_value   [mul_loop_var] ),
                .o_SNB_Z ( mul_SNB_data     [mul_loop_var] )
            );
        end else begin  :   MUL_CENTER
            multiplier_21_unipolar_v3#(
                .SNB_LENGTH   ( SNB_LENGTH )
            )u_multiplier_21_unipolar_v3(
                .i_SNB_A ( in_SNB_data      [mul_loop_var] ),
                .i_SNB_B ( w_kernel_value   [mul_loop_var] ),
                .o_SNB_Z ( mul_SNB_data     [mul_loop_var] )
            );
        end
    end
endgenerate
//valid (combinational) propagation
assign gaussian_valid[2] = gaussian_valid[1];
assign gaussian_valid[3] = gaussian_valid[2];
assign gaussian_valid[4] = gaussian_valid[3];
assign gaussian_valid[5] = gaussian_valid[4];

//USING MUXES

// LAYER 2
//LAYER 2.1 OF ADDERS
//0
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_0(
//     .i_sel_0  ( CSNG_data[3]    ),
//     .i_SNB_A  ( mul_SNB_data[0]  ),
//     .i_SNB_B  ( mul_SNB_data[1]  ),
//     .o_SNB_Z  ( add_SNB_data[0]  )
// );
// //1
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_1(
//     .i_sel_0  ( CSNG_data[3]    ),
//     .i_SNB_A  ( mul_SNB_data[2]  ),
//     .i_SNB_B  ( mul_SNB_data[3]  ),
//     .o_SNB_Z  ( add_SNB_data[1]  )
// );
// //2
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_2(
//     .i_sel_0  ( CSNG_data[3]    ),
//     .i_SNB_A  ( mul_SNB_data[4]  ),
//     .i_SNB_B  ( mul_SNB_data[5]  ),
//     .o_SNB_Z  ( add_SNB_data [2]  )
// );
// //3
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_3(
//     .i_sel_0  ( CSNG_data[3]    ),
//     .i_SNB_A  ( mul_SNB_data[6]  ),
//     .i_SNB_B  ( mul_SNB_data[7]  ),
//     .o_SNB_Z  ( add_SNB_data [3]  )
// );

// //LAYER 2.2 OF ADDERS
// //4
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_4(
//     .i_sel_0  ( CSNG_data[4]    ),
//     .i_SNB_A  ( add_SNB_data [0]  ),
//     .i_SNB_B  ( add_SNB_data [1]  ),
//     .o_SNB_Z  ( add_SNB_data [4]  )
// );
// //5
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_5(
//     .i_sel_0  ( CSNG_data[4]    ),
//     .i_SNB_A  ( add_SNB_data [2]  ),
//     .i_SNB_B  ( add_SNB_data [3]  ),
//     .o_SNB_Z  ( add_SNB_data [5]  )
// );

// //LAYER 2.3 OF ADDERS
// //6
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_6(
//     .i_sel_0  ( CSNG_data[5]    ),
//     .i_SNB_A  ( add_SNB_data [4]  ),
//     .i_SNB_B  ( add_SNB_data [5]  ),
//     .o_SNB_Z  ( add_SNB_data [6]  )
// );

// //LAYER 2.4 OF ADDERS
// //7
// adder_21_v6#(
//     .SNB_LENGTH( SNB_LENGTH )
// )u_adder_21_v6_7(
//     .i_sel_0  ( CSNG_data[6]    ),
//     .i_SNB_A  ( add_SNB_data [6] ),
//     .i_SNB_B  ( mul_SNB_data [8] ),
//     .o_SNB_Z  ( add_SNB_data [7] )
// );
//*/
//USING OR
assign add_SNB_data[7]  =   mul_SNB_data[0] | mul_SNB_data[1] |
                            mul_SNB_data[2] | mul_SNB_data[3] |
                            mul_SNB_data[4] | mul_SNB_data[5] |
                            mul_SNB_data[6] | mul_SNB_data[7] |
                            mul_SNB_data[8];
//LAYER 5
//Output wiring
always @(posedge i_clk ) begin
    if (i_rst) begin
        o_SNB_GF_data  <=  'd0;
        o_SNB_GF_valid <= 1'b0;
        out_first_packet    <=  in_first_packet;
    end else begin
        o_SNB_GF_data  <= add_SNB_data[7];
        o_SNB_GF_valid <= gaussian_valid[5];
        out_first_packet    <=  in_first_packet;
    end
end

endmodule
/*
SGF_v4#(
    .SNB_LENGTH     ( 2**8 )
)u_SGF_v4(
    .i_rst          ( i_rst          ),
    .i_clk          ( i_clk          ),
    .i_SNB_valid    ( i_SNB_valid    ),
    .i_SNB_0_data   ( i_SNB_0_data   ),
    .i_SNB_1_data   ( i_SNB_1_data   ),
    .i_SNB_2_data   ( i_SNB_2_data   ),
    .i_SNB_3_data   ( i_SNB_3_data   ),
    .i_SNB_4_data   ( i_SNB_4_data   ),
    .i_SNB_5_data   ( i_SNB_5_data   ),
    .i_SNB_6_data   ( i_SNB_6_data   ),
    .i_SNB_7_data   ( i_SNB_7_data   ),
    .i_SNB_8_data   ( i_SNB_8_data   ),
    .o_SNB_GF_valid ( o_SNB_GF_valid ),
    .o_SNB_GF_data  ( o_SNB_GF_data  )
);
*/
