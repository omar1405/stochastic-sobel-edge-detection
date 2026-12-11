module RNG9_LFSR_vSynopsys #(
//total
    parameter STOCHASTIC_TOTAL_LENGTH  = 256,
    parameter TOTAL_SCALE              = $clog2(STOCHASTIC_TOTAL_LENGTH),
//packet
    parameter STOCHASTIC_PACKET_LENGTH = 16,
    parameter PACKET_SCALE             = $clog2(STOCHASTIC_PACKET_LENGTH),
//count
    parameter STOCHASTIC_PACKET_COUNT  = STOCHASTIC_TOTAL_LENGTH / STOCHASTIC_PACKET_LENGTH,
    parameter COUNT_SCALE              = $clog2(STOCHASTIC_PACKET_COUNT),
//LFSR
    parameter LFSR_SIZE                = TOTAL_SCALE,
    parameter LFSR_ID   = 0,
    parameter TOTAL_RNG_SIZE = STOCHASTIC_PACKET_LENGTH * TOTAL_SCALE
) (
    input			                    i_clk,
    input                               i_rst,
    //binary interface
    // input                               frame_start,
    input                               i_lfsr_seed_valid,
   input        [LFSR_SIZE-1:0]        i_lfsr_seed,
    //RNG OUT
//    output reg                          o_RNG_valid,
    output reg   [TOTAL_RNG_SIZE -1:0]  o_RNG_dataX
);
//SCALE THE SEED
// wire [LFSR_SIZE-1:0] scaled_seed;
// assign scaled_seed = i_lfsr_seed[(8-1)-:LFSR_SIZE];
// assign scaled_seed = i_lfsr_seed[LFSR_SIZE-1:0];
//PACKET COUNTER
reg  [COUNT_SCALE:0] packet_counter;
//REGISTERD LFSR
wire [TOTAL_SCALE -1:0] main_lfsr_out;
//XOR TREE
reg  [TOTAL_SCALE:1] GXR [0:STOCHASTIC_PACKET_LENGTH-1];  //GENERERATED XOR RNGs
reg next_feedback [0:STOCHASTIC_PACKET_LENGTH-1];  //GENERERATED XOR RNGs
wire [TOTAL_SCALE:1] lastGXR;
assign lastGXR = GXR[STOCHASTIC_PACKET_LENGTH-1];
//SEED TO BE LOADED
wire [TOTAL_SCALE-1:0] seed_to_be_loaded;
wire [TOTAL_SCALE  :0] sum;
wire load_seed;
wire load_new_wave;
wire packet_max;
reg last_packet;
assign sum = lastGXR + i_lfsr_seed + LFSR_ID + packet_counter;
assign packet_max = packet_counter == STOCHASTIC_PACKET_COUNT;
assign load_seed = 1'b1;
assign load_new_wave = i_lfsr_seed_valid && packet_max;
assign seed_to_be_loaded =  (load_new_wave)?(
                                (sum[TOTAL_SCALE-1:0] == 'd0)?                                  
                                        ('d1):
                                (sum >= STOCHASTIC_TOTAL_LENGTH)?
                                        (sum[TOTAL_SCALE-1:0]):
                                        ('d1)
                                ):(lastGXR);
// wire load_seed = i_lfsr_seed_valid && (packet_counter == STOCHASTIC_PACKET_COUNT-1);
// wire load_seed = 1'b0;

LFSR_n#(
    .LFSR_LEN  ( TOTAL_SCALE ),
    .LFSR_ID   ( LFSR_ID )
)u_LFSR_n(
    .i_clk      ( i_clk     ),
    .i_enable   ( 1'b1      ),
    .i_load_seed( load_seed ),
    .i_rst      ( i_rst     ),
//    .i_seed      ( i_lfsr_seed   ),
    .i_seed      ( seed_to_be_loaded ),
    .o_rng_num  ( main_lfsr_out )
);

integer j;
always @(*) begin
    for ( j = 0; j < STOCHASTIC_PACKET_LENGTH; j = j + 1) begin	:	XOR_GEN
        if ( j == 0 ) begin
            
            // GXR[0] = gx0;
            GXR[0] = main_lfsr_out;
            case (LFSR_ID)
                    00: begin//////////////////////////////////////////////////////////////////////////////
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][01];//21
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][06] ^ GXR[0][04] ^ GXR[0][01];//69
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    01: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][04] ^ GXR[0][03] ^ GXR[0][01];//2D
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][01];//41
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][04] ^ GXR[0][03] ^ GXR[0][02];//8E
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    02: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05];//30
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][03];//44
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][07] ^ GXR[0][05] ^ GXR[0][01];//E1
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    03: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05] ^ GXR[0][02] ^ GXR[0][01];//33
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][03] ^ GXR[0][02] ^ GXR[0][01];//47
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][07] ^ GXR[0][05] ^ GXR[0][03];//D4
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    04: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05] ^ GXR[0][03] ^ GXR[0][02];//36
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][04];//48
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][05] ^ GXR[0][03] ^ GXR[0][01];//95
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    05: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05] ^ GXR[0][04] ^ GXR[0][01];//39
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][04] ^ GXR[0][03] ^ GXR[0][02];//4E
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][07] ^ GXR[0][03] ^ GXR[0][02];//C6
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    06: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][01];//21--REPLICA OF : 00
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][05] ^ GXR[0][02] ^ GXR[0][01];//53
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][05] ^ GXR[0][03] ^ GXR[0][02];//96
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    07: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][04] ^ GXR[0][03] ^ GXR[0][01];//2D-REPLICA 0F : 01
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][05] ^ GXR[0][04] ^ GXR[0][03];//5C
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][07] ^ GXR[0][02] ^ GXR[0][01];//C3
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    08: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05];//30-REPLICA OF : 03
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][06];//60-SKIPPED 5F FROM THE TABLE
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][07] ^ GXR[0][03] ^ GXR[0][02];//A6
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    09: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][05] ^ GXR[0][03] ^ GXR[0][02];//36-REPLICA OF : 04
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][06] ^ GXR[0][03] ^ GXR[0][01];//65
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][01];//B1
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                    default: begin
                        case (TOTAL_SCALE)
                            03:         next_feedback[0] = GXR[0][03] ^ GXR[0][02];
                            04:         next_feedback[0] = GXR[0][04] ^ GXR[0][03];
                            05:         next_feedback[0] = GXR[0][05] ^ GXR[0][03];
                            06:         next_feedback[0] = GXR[0][06] ^ GXR[0][01];//21
                            07:         next_feedback[0] = GXR[0][07] ^ GXR[0][06] ^ GXR[0][04] ^ GXR[0][01];//69
                            08:         next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
            //                default:    next_feedback[0] = GXR[0][08] ^ GXR[0][06] ^ GXR[0][05] ^ GXR[0][04];//B8
                        endcase
                    end
                endcase
        end else begin
            // GXR[j] = { next_feedback[j-1], GXR[j-1][LFSR_SIZE -1:1]};
            // GXR[j] = { next_feedback[j-1], GXR[j-1][LFSR_SIZE-2:0]};
            GXR[j] = { GXR[j-1][LFSR_SIZE -1:1] , next_feedback[j-1]};
            // GXR[j] = { GXR[j-1][LFSR_SIZE -2:0] , next_feedback[j-1]};
            case (LFSR_ID)
                00: begin//////////////////////////////////////////////////////////////////////////////
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][01];//21
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][06] ^ GXR[j][04] ^ GXR[j][01];//69
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                01: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][04] ^ GXR[j][03] ^ GXR[j][01];//2D
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][01];//41
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][04] ^ GXR[j][03] ^ GXR[j][02];//8E
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                02: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05];//30
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][03];//44
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][07] ^ GXR[j][05] ^ GXR[j][01];//E1
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                03: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05] ^ GXR[j][02] ^ GXR[j][01];//33
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][03] ^ GXR[j][02] ^ GXR[j][01];//47
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][07] ^ GXR[j][05] ^ GXR[j][03];//D4
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                04: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05] ^ GXR[j][03] ^ GXR[j][02];//36
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][04];//48
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][05] ^ GXR[j][03] ^ GXR[j][01];//95
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                05: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05] ^ GXR[j][04] ^ GXR[j][01];//39
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][04] ^ GXR[j][03] ^ GXR[j][02];//4E
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][07] ^ GXR[j][03] ^ GXR[j][02];//C6
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                06: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][01];//21--REPLICA OF : 00
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][05] ^ GXR[j][02] ^ GXR[j][01];//53
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][05] ^ GXR[j][03] ^ GXR[j][02];//96
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                07: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][04] ^ GXR[j][03] ^ GXR[j][01];//2D-REPLICA 0F : 01
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][05] ^ GXR[j][04] ^ GXR[j][03];//5C
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][07] ^ GXR[j][02] ^ GXR[j][01];//C3
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                08: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05];//30-REPLICA OF : 03
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][06];//60-SKIPPED 5F FROM THE TABLE
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][07] ^ GXR[j][03] ^ GXR[j][02];//A6
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                09: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][05] ^ GXR[j][03] ^ GXR[j][02];//36-REPLICA OF : 04
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][06] ^ GXR[j][03] ^ GXR[j][01];//65
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][01];//B1
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
                default: begin
                    case (TOTAL_SCALE)
                        03:         next_feedback[j] = GXR[j][03] ^ GXR[j][02];
                        04:         next_feedback[j] = GXR[j][04] ^ GXR[j][03];
                        05:         next_feedback[j] = GXR[j][05] ^ GXR[j][03];
                        06:         next_feedback[j] = GXR[j][06] ^ GXR[j][01];//21
                        07:         next_feedback[j] = GXR[j][07] ^ GXR[j][06] ^ GXR[j][04] ^ GXR[j][01];//69
                        08:         next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
        //                default:    next_feedback[j] = GXR[j][08] ^ GXR[j][06] ^ GXR[j][05] ^ GXR[j][04];//B8
                    endcase
                end
            endcase
        end
    end
end

integer i;
always @(posedge i_clk ) begin
    for ( i = 0; i < STOCHASTIC_PACKET_LENGTH; i = i + 1) begin	:	OUT_MAN
        if(i == STOCHASTIC_PACKET_LENGTH-1)begin
            o_RNG_dataX[i*TOTAL_SCALE +: TOTAL_SCALE]   <= (!load_new_wave)?(GXR[i]):('d0);
        end else begin
            o_RNG_dataX[i*TOTAL_SCALE +: TOTAL_SCALE]   <= GXR[i];
        end
        // gx0 <= main_lfsr_out;
    end
end

always @(posedge i_clk ) begin    
    last_packet <= (load_new_wave)?(1'b1):(1'b0);
end

always @(posedge i_clk ) begin
    if (i_rst) begin
        packet_counter <= 'd0;
    end else if (i_lfsr_seed_valid) begin
        if(STOCHASTIC_PACKET_COUNT == 1) begin
            packet_counter <= 1; 
        end else if(STOCHASTIC_PACKET_COUNT != 1) begin
            if (packet_counter == 'd0) begin
                packet_counter <= 1;
            end else if (packet_counter == 'd1) begin
                packet_counter  <= packet_counter + 1;
            end else if (packet_counter == STOCHASTIC_PACKET_COUNT) begin
                packet_counter  <= 'd1;
            end else begin
                packet_counter  <= packet_counter + 1'b1;
            end
        end
    end
end

endmodule

/*
RNG9_LFSR#(
    .STOCHASTIC_TOTAL_LENGTH  ( 256 ),
    .TOTAL_SCALE              ( $clog2(STOCHASTIC_TOTAL_LENGTH) ),
    .STOCHASTIC_PACKET_LENGTH ( 16 ),
    .PACKET_SCALE             ( $clog2(STOCHASTIC_PACKET_LENGTH) ),
    .STOCHASTIC_PACKET_COUNT  ( STOCHASTIC_TOTAL_LENGTH ),
    .COUNT_SCALE              ( $clog2(STOCHASTIC_PACKET_COUNT) ),
    .LFSR_ID                  ( 0 ),
    .TOTAL_RNG_SIZE           ( STOCHASTIC_PACKET_LENGTH )
)u_RNG9_LFSR(
    .i_clk                    ( i_clk                    ),
    .i_rst                    ( i_rst                    ),
    .o_RNG_dataX              ( o_RNG_dataX              )
);

*/
