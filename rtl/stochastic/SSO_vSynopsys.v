`timescale 1ns / 1ps
module SSO_vSynopsys #(
    parameter SNB_LENGTH     =   2**8,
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
    //stochatic data in
    input                        i_SNB_valid,
    //5 rng input
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data0,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data1,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data2,
    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data3,
//    input [RNG_TOTAL_WIDTH-1:0] i_RNG_data4,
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
    
    output reg                   o_SNB_SO_valid,
    output reg [SNB_LENGTH-1:0]  o_SNB_SO_data
);
localparam HALF_DIV_BY      = 2;
localparam HALF_VALUE   = (STOCHASTIC_TOTAL_LENGTH/HALF_DIV_BY-1);
//regs/wires
wire [SNB_LENGTH-1:0]   in_SNB_data   [1:9];
wire [SNB_LENGTH-1:0]   add_SNB_data  [0:5-1];
wire [SNB_LENGTH-1:0]   sub_SNB_data  [0:2-1];
wire                    sobel_valid   [0:4-1];
//RNG/CSNG
genvar j;
wire [RNG_TOTAL_WIDTH-1:0]csng_rng_in[0:4-1];
assign csng_rng_in[0] = ~i_RNG_data3;
assign csng_rng_in[1] = ~i_RNG_data2;
assign csng_rng_in[2] = ~i_RNG_data1;
assign csng_rng_in[3] = ~i_RNG_data0;
wire [SNB_LENGTH-1:0] CSNG_data[0:CSNG_COUNT-1];
generate
    if ( CSNG_COUNT != 0) begin
        for ( j = 0; j < CSNG_COUNT; j = j + 1 ) begin   :   CSNG_INST_SF
            CSNG#(
                 .TOTAL_SCALE  ( TOTAL_SCALE ),
                 .STOCHASTIC_PACKET_LENGTH ( SNB_LENGTH ),
                 .RATIO_VALUE              ( HALF_VALUE )
            )u_CSNG(
                .clk                      ( i_clk                    ),
                .rst                      ( i_rst                    ),
                .i_RNG_data               ( csng_rng_in[j]  	     ),
                .o_CSNG_data              ( CSNG_data[j]             )
            );
        end
	end
endgenerate
//LAYER 0
//input wire assignment
assign sobel_valid[0] = i_SNB_valid;
//first row
assign in_SNB_data[1] = i_SNB_0_data;
assign in_SNB_data[2] = i_SNB_1_data;
assign in_SNB_data[3] = i_SNB_2_data;
//second row
assign in_SNB_data[4] = i_SNB_3_data;
assign in_SNB_data[5] = i_SNB_4_data;
assign in_SNB_data[6] = i_SNB_5_data;
//third row
assign in_SNB_data[7] = i_SNB_6_data;
assign in_SNB_data[8] = i_SNB_7_data;
assign in_SNB_data[9] = i_SNB_8_data;

//LAYER 1
assign sobel_valid[1] = sobel_valid[0];
//first column of adders to calculate the sides of each of both, Gx and Gy.
//0-ytop
adder_41_v6#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_adder_41_v6_0(
    .i_sel_0  ( CSNG_data[0]      ),
    .i_sel_1  ( CSNG_data[1]      ),
    .i_SNB_A  ( in_SNB_data  [1]  ),
    .i_SNB_B  ( in_SNB_data  [2]  ),
    .i_SNB_C  ( in_SNB_data  [2]  ),
    .i_SNB_D  ( in_SNB_data  [3]  ),
    .o_SNB_Z  ( add_SNB_data [0]  )
);
//1-ybot
adder_41_v6#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_adder_41_v6_1(
    .i_sel_0  ( CSNG_data[0]      ),
    .i_sel_1  ( CSNG_data[1]      ),
    .i_SNB_A  ( in_SNB_data  [7]  ),
    .i_SNB_B  ( in_SNB_data  [8]  ),
    .i_SNB_C  ( in_SNB_data  [8]  ),
    .i_SNB_D  ( in_SNB_data  [9]  ),
    .o_SNB_Z  ( add_SNB_data [1]  )
);
//2-xleft
adder_41_v6#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_adder_41_v6_2(
    .i_sel_0  ( CSNG_data[2]      ),
    .i_sel_1  ( CSNG_data[3]      ),
    .i_SNB_A  ( in_SNB_data  [1]  ),
    .i_SNB_B  ( in_SNB_data  [4]  ),
    .i_SNB_C  ( in_SNB_data  [4]  ),
    .i_SNB_D  ( in_SNB_data  [7]  ),
    .o_SNB_Z  ( add_SNB_data [2]  )
);
//3
adder_41_v6#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_adder_41_v6_3(
    .i_sel_0  ( CSNG_data[2]      ),
    .i_sel_1  ( CSNG_data[3]      ),
    .i_SNB_A  ( in_SNB_data  [3]  ),
    .i_SNB_B  ( in_SNB_data  [6]  ),
    .i_SNB_C  ( in_SNB_data  [6]  ),
    .i_SNB_D  ( in_SNB_data  [9]  ),
    .o_SNB_Z  ( add_SNB_data [3]  )
);

//LAYER 2
assign sobel_valid[2] = sobel_valid[1];
//Subtract Gx=add1-add0 using an xor
//Subtract Gy=add3-add2 using an xor
//0
subber_21_v3#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_subber_21_v3_0(
    .i_SNB_A  ( add_SNB_data [0]  ),
    .i_SNB_B  ( add_SNB_data [1]  ),
    .o_SNB_Z  ( sub_SNB_data [0]  )
);
//1
subber_21_v3#(
    .SNB_LENGTH             ( SNB_LENGTH )
)u_subber_21_v3_1(
    .i_SNB_A  ( add_SNB_data [2]  ),
    .i_SNB_B  ( add_SNB_data [3]  ),
    .o_SNB_Z  ( sub_SNB_data [1]  )
);

//LAYER 3
assign sobel_valid[3] = sobel_valid[2];
//adding gx and gy together
// adder_21_v6#(
//     .SNB_LENGTH             ( SNB_LENGTH )
// )u_adder_21_v6_4(
//     .i_sel_0  ( CSNG_data[4]      ),
//     .i_SNB_A  ( sub_SNB_data [0]  ),
//     .i_SNB_B  ( sub_SNB_data [1]  ),
//     .o_SNB_Z  ( add_SNB_data [4]  )
// );
assign add_SNB_data[4]  =   sub_SNB_data[0] |   sub_SNB_data[1];
//LAYER 4
//Output wiring
always @(posedge i_clk ) begin
    if (i_rst) begin
        o_SNB_SO_data  <=  'd0;
        o_SNB_SO_valid <= 1'b0;
        out_first_packet    <=  in_first_packet;
    end else begin
        o_SNB_SO_data <= add_SNB_data[4];
        o_SNB_SO_valid<= sobel_valid [3];
        out_first_packet    <=  in_first_packet;
    end
end

endmodule
/*
SSO_v3#(
    .SNB_LENGTH     ( 2**8 )
)u_SSO_v3(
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
    .o_SNB_SO_valid ( o_SNB_SO_valid ),
    .o_SNB_SO_data  ( o_SNB_SO_data  )
);
*/
