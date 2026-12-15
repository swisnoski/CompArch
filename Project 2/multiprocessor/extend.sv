/*
* Extend - We also have an extend module, that takes certain inputs from the Instruction and 
extends them based on the controller (ImmSrc). The result is passed to SrcB (wired in the 
risc-v module). We need to extend any Instructions that have an immediate value, which is 
everything but R-type. So our extend needs 5 options -> one for each I-type, S-type, B-type, 
J-type, and U-type. Of course, the extend is also controlled by the controller. 
*/


// module directly from the book with added U type and expanded ImmSrc from 2 bits to 3 bits 
module extend(  
    input logic [31:7] Instr,
    input logic [2:0] ImmSrc,
    output logic [31:0] ImmExt
    );
    
    always_comb
       case(ImmSrc)
            // I−type
            3'b000: ImmExt = {{20{Instr[31]}}, Instr[31:20]};
            // S−type (stores)
            3'b001: ImmExt = {{20{Instr[31]}}, Instr[31:25], Instr[11:7]};
            // B−type (branches)
            3'b010: ImmExt = {{20{Instr[31]}}, Instr[7], Instr[30:25], Instr[11:8], 1'b0};                                        
            // J−type (jal)
            3'b011: ImmExt = {{12{Instr[31]}}, Instr[19:12], Instr[20], Instr[30:21], 1'b0};
            // U-type
            3'b100: ImmExt = {Instr[31:12], 12'b0};
           default: ImmExt = 32'bx; // undefined
        endcase

endmodule