module LFSR_n #(
    parameter LFSR_LEN  = 8,
    parameter LFSR_ID = 0,
    parameter RESET_VALUE = LFSR_ID + 1
)(
input                   i_clk,
input                   i_enable,
input                   i_load_seed,
input                   i_rst,
input [LFSR_LEN-1 : 0]  i_seed,
output[LFSR_LEN-1 : 0]  o_rng_num
);

reg [LFSR_LEN : 1]    reg_lfsr;
reg reg_0;//actually it is reg1, since the LFSR starts from 1.

//reg [LFSR_LEN : 1]    reg_lfsr;

//OLD VERSION WITH LOADING SEED SEPAARTE FROM THE XOR TREE
// reg seed_0;//actually it is reg1, since the LFSR starts from 1.
// wire[LFSR_LEN-1:1]    seed_xor;
// assign seed_xor = (i_seed=='d0)?(1):(i_seed[LFSR_LEN-1 : 1]);
//reg [LFSR_LEN-1 : 0]   lfsr_counter;

//- Implementing a standard LFSR for ease of code.
//  May switch to modular if need be.
always @(posedge i_clk ) begin
    if (i_rst) begin
        reg_lfsr <= RESET_VALUE;
    end else if (i_enable) begin
        if (i_load_seed) begin
            //LOAD THE SEED, WHICH WILL BE THE RESULT AT THE END OF THE XOR TREE.
            reg_lfsr <= (i_seed == 'd0)?('d1):(i_seed);
            // reg_lfsr <= {seed_xor[LFSR_LEN-1:1], seed_0};
        end else begin
            reg_lfsr <= {reg_lfsr[LFSR_LEN-1:1], reg_0 };
        end
    end else begin
        reg_lfsr <= 'd1;
    end
end

// case (LFSR_LEN)
// 3   :   reg_0 <= reg_lfsr[03] ^ reg_lfsr[02];
// 4   :   reg_0 <= reg_lfsr[04] ^ reg_lfsr[03];
// 5   :   reg_0 <= reg_lfsr[05] ^ reg_lfsr[03];
// 6   :   reg_0 <= reg_lfsr[06] ^ reg_lfsr[05];
// 7   :   reg_0 <= reg_lfsr[07] ^ reg_lfsr[06];
// 8   :   reg_0 <= reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];
// 9   :   reg_0 <= reg_lfsr[09] ^ reg_lfsr[05];
// 10  :   reg_0 <= reg_lfsr[10] ^ reg_lfsr[07];
// 11  :   reg_0 <= reg_lfsr[11] ^ reg_lfsr[09];
// 12  :   reg_0 <= reg_lfsr[12] ^ reg_lfsr[06] ^ reg_lfsr[06] ^ reg_lfsr[01];
// 13  :   reg_0 <= reg_lfsr[13] ^ reg_lfsr[04] ^ reg_lfsr[03] ^ reg_lfsr[01];
// 14  :   reg_0 <= reg_lfsr[14] ^ reg_lfsr[05] ^ reg_lfsr[03] ^ reg_lfsr[01];
// 15  :   reg_0 <= reg_lfsr[15] ^ reg_lfsr[14];
// 16  :   reg_0 <= reg_lfsr[16] ^ reg_lfsr[15] ^ reg_lfsr[13] ^ reg_lfsr[04];
// 17  :   reg_0 <= reg_lfsr[17] ^ reg_lfsr[14];
//more cases at: https://docs.xilinx.com/v/u/en-US/xapp052; up to 168 bits.
// endcase

// switch case to define the maximal-distance LFSR taps.
always @(*) begin
    reg_0   =   0;
    // seed_0  =   0;
    //main lfsr xor logic
    case (LFSR_ID)
        00: begin//////////////////////////////////////////////////////////////////////////////
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[01];//21
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[06] ^ reg_lfsr[04] ^ reg_lfsr[01];//69
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        01: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[04] ^ reg_lfsr[03] ^ reg_lfsr[01];//2D
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[01];//41
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[04] ^ reg_lfsr[03] ^ reg_lfsr[02];//8E
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        02: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05];//30
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[03];//44
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[07] ^ reg_lfsr[05] ^ reg_lfsr[01];//E1
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        03: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[02] ^ reg_lfsr[01];//33
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[03] ^ reg_lfsr[02] ^ reg_lfsr[01];//47
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[07] ^ reg_lfsr[05] ^ reg_lfsr[03];//D4
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        04: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[03] ^ reg_lfsr[02];//36
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[04];//48
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[05] ^ reg_lfsr[03] ^ reg_lfsr[01];//95
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        05: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04] ^ reg_lfsr[01];//39
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[04] ^ reg_lfsr[03] ^ reg_lfsr[02];//4E
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[07] ^ reg_lfsr[03] ^ reg_lfsr[02];//C6
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        06: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[01];//21--REPLICA OF : 00
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[05] ^ reg_lfsr[02] ^ reg_lfsr[01];//53
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[05] ^ reg_lfsr[03] ^ reg_lfsr[02];//96
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        07: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[04] ^ reg_lfsr[03] ^ reg_lfsr[01];//2D-REPLICA 0F : 01
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[05] ^ reg_lfsr[04] ^ reg_lfsr[03];//5C
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[07] ^ reg_lfsr[02] ^ reg_lfsr[01];//C3
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        08: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05];//30-REPLICA OF : 03
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[06];//60-SKIPPED 5F FROM THE TABLE
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[07] ^ reg_lfsr[03] ^ reg_lfsr[02];//A6
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        09: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[03] ^ reg_lfsr[02];//36-REPLICA OF : 04
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[06] ^ reg_lfsr[03] ^ reg_lfsr[01];//65
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[01];//B1
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
        default: begin
            case (LFSR_LEN)
                03:         reg_0  = reg_lfsr[03] ^ reg_lfsr[02];
                04:         reg_0  = reg_lfsr[04] ^ reg_lfsr[03];
                05:         reg_0  = reg_lfsr[05] ^ reg_lfsr[03];
                06:         reg_0  = reg_lfsr[06] ^ reg_lfsr[01];//21
                07:         reg_0  = reg_lfsr[07] ^ reg_lfsr[06] ^ reg_lfsr[04] ^ reg_lfsr[01];//69
                08:         reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
//                default:    reg_0  = reg_lfsr[08] ^ reg_lfsr[06] ^ reg_lfsr[05] ^ reg_lfsr[04];//B8
            endcase
        end
    endcase
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
//     //seed xor logic
//     case (LFSR_ID)
//         00: begin//////////////////////////////////////////////////////////////////////////////
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[01];//21
//                 07:         seed_0  = i_seed[07] ^ i_seed[06] ^ i_seed[04] ^ i_seed[01];//69
//                 08:         seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         01: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[04] ^ i_seed[03] ^ i_seed[01];//2D
//                 07:         seed_0  = i_seed[07] ^ i_seed[01];//41
//                 08:         seed_0  = i_seed[08] ^ i_seed[04] ^ i_seed[03] ^ i_seed[02];//8E
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         02: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05];//30
//                 07:         seed_0  = i_seed[07] ^ i_seed[03];//44
//                 08:         seed_0  = i_seed[08] ^ i_seed[07] ^ i_seed[05] ^ i_seed[01];//E1
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         03: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05] ^ i_seed[02] ^ i_seed[01];//33
//                 07:         seed_0  = i_seed[07] ^ i_seed[03] ^ i_seed[02] ^ i_seed[01];//47
//                 08:         seed_0  = i_seed[08] ^ i_seed[07] ^ i_seed[05] ^ i_seed[03];//D4
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         04: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05] ^ i_seed[03] ^ i_seed[02];//36
//                 07:         seed_0  = i_seed[07] ^ i_seed[04];//48
//                 08:         seed_0  = i_seed[08] ^ i_seed[05] ^ i_seed[03] ^ i_seed[01];//95
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         05: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05] ^ i_seed[04] ^ i_seed[01];//39
//                 07:         seed_0  = i_seed[07] ^ i_seed[04] ^ i_seed[03] ^ i_seed[02];//4E
//                 08:         seed_0  = i_seed[08] ^ i_seed[07] ^ i_seed[03] ^ i_seed[02];//C6
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         06: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[01];//21--REPLICA OF : 00
//                 07:         seed_0  = i_seed[07] ^ i_seed[05] ^ i_seed[02] ^ i_seed[01];//53
//                 08:         seed_0  = i_seed[08] ^ i_seed[05] ^ i_seed[03] ^ i_seed[02];//96
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         07: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[04] ^ i_seed[03] ^ i_seed[01];//2D-REPLICA 0F : 01
//                 07:         seed_0  = i_seed[07] ^ i_seed[05] ^ i_seed[04] ^ i_seed[03];//5C
//                 08:         seed_0  = i_seed[08] ^ i_seed[07] ^ i_seed[02] ^ i_seed[01];//C3
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         08: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05];//30-REPLICA OF : 03
//                 07:         seed_0  = i_seed[07] ^ i_seed[06];//60-SKIPPED 5F FROM THE TABLE
//                 08:         seed_0  = i_seed[08] ^ i_seed[07] ^ i_seed[03] ^ i_seed[02];//A6
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         09: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[05] ^ i_seed[03] ^ i_seed[02];//36-REPLICA OF : 04
//                 07:         seed_0  = i_seed[07] ^ i_seed[06] ^ i_seed[03] ^ i_seed[01];//65
//                 08:         seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[01];//B1
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//         default: begin
//             case (LFSR_LEN)
//                 03:         seed_0  = i_seed[03] ^ i_seed[02];
//                 04:         seed_0  = i_seed[04] ^ i_seed[03];
//                 05:         seed_0  = i_seed[05] ^ i_seed[03];
//                 06:         seed_0  = i_seed[06] ^ i_seed[01];//21
//                 07:         seed_0  = i_seed[07] ^ i_seed[06] ^ i_seed[04] ^ i_seed[01];//69
//                 08:         seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
// //                default:    seed_0  = i_seed[08] ^ i_seed[06] ^ i_seed[05] ^ i_seed[04];//B8
//             endcase
//         end
//     endcase
end

// output
// assign o_rng_num = reg_lfsr;
// assign o_rng_num = (i_load_seed)?{(i_seed)}:{reg_lfsr[LFSR_LEN-1 : 1], reg_0};
assign o_rng_num = {reg_lfsr[LFSR_LEN-1 : 1], reg_0};

// lfsr finish counter
//always @(posedge i_clk ) begin
    // logic for input conditions
  //  if (i_rst) begin
//        lfsr_counter <= 'd0;
//    end else if (i_enable) begin
//        lfsr_counter <= lfsr_counter + 'd1;
//    end
    // logic for output
//    if (lfsr_counter == LFSR_LEN * LFSR_LEN - 1) begin
//        o_lfsr_done <= 1'b1;
//    end else begin
//        o_lfsr_done <= 1'b0;
//    end
//end

endmodule
//--------------------------------------------------------------------------------------------------

/*
LFSR_n#(
    .LFSR_LEN       ( 8 ),
    .LFSR_ID        ( LFSR_ID    )
)u_LFSR_n(
    .i_clk          ( i_clk     ),
    .i_enable       ( i_enable  ),
    .i_rst          ( i_rst     ),
    .i_seed         ( i_seed    ),
    .o_rng_num      ( o_rng_num ),
    .o_lfsr_done    ( o_lfsr_done  )
);
*/
