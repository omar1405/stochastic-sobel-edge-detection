module LFSR_n_v2 #(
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
            reg_lfsr <= {reg_lfsr[LFSR_LEN-1:1],reg_0};
        end
    end else begin
        reg_lfsr <= 'd1;
    end
end

//more cases at: https://docs.xilinx.com/v/u/en-US/xapp052; up to 168 bits.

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
    endcase
end

// output
assign o_rng_num = {reg_lfsr[LFSR_LEN-1 : 1], reg_0};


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
