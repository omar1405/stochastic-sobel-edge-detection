module soft_mod_LFSR #(
    parameter LFSR_SIZE = 8,
    parameter LFSR_ID = 0
) (
    input   [LFSR_SIZE:1] in,
    output reg [LFSR_SIZE:1] out
);
wire f;
assign f = in[1];
always @(*) begin
    out = 'd0;
    case (LFSR_ID)
    00: begin
        case (LFSR_SIZE)
            03: out = {f, f^in[3],   in[2]                                              }; 
            04: out = {f, f^in[4],   in[3],   in[2]                                     }; 
            05: out = {f,   in[5], f^in[4],   in[3],   in[2]                            }; 
            06: out = {f,   in[6],   in[5],   in[4],   in[3], f^in[2]                   }; 
            07: out = {f, f^in[7],   in[6], f^in[5],   in[4],   in[3], f^in[2]          }; 
            08: out = {f,   in[8], f^in[7], f^in[6], f^in[5],   in[4],   in[3],   in[2] }; 
        endcase
    end
    01: begin
        case (LFSR_SIZE)
            03: out = {f, f^in[3],   in[2]                                              }; 
            04: out = {f, f^in[4],   in[3],   in[2]                                     }; 
            05: out = {f,   in[5], f^in[4],   in[3],   in[2]                            }; 
            06: out = {f,   in[6], f^in[5], f^in[4],   in[3], f^in[2]                   }; 
            07: out = {f,   in[7],   in[6],   in[5],   in[4],   in[3], f^in[2]          }; 
            08: out = {f,   in[8],   in[7],   in[6], f^in[5], f^in[4], f^in[3],   in[2] }; 
        endcase
    end
endcase
end
endmodule

/*
soft_mod_LFSR#(
    .LFSR_SIZE ( 8 ),
    .LFSR_ID   ( 0 )
)u_soft_mod_LFSR(
    .in        ( in        ),
    .out       ( out       )
);
*/
