/*

Instruction Decoder! All this does is take the instruction and determine what kind 
of instruction it is, and then controls the ImmSrc (the extend module) to make sure 
we are building ImmExtend properly. 

It's also a subcomponent of the controller, but building it seperately to make it easier 
to wrap my head around the system

We input op[6:0] from the instruction and output ImmSrc[2:0] 

*/


module instr_decoder(
    input logic [6:0] op,

    output logic [2:0] ImmSrc
);

    // we can once again just set up a simple wire that checks the op and assigns ImmSrc as needed
    // (3) or (19) or (103) -> I = 0
    // (35) -> S = 1
    // (99) -> B = 2 
    // (111) -> J = 3
    // (23) or (55) -> U = 4

    always_comb begin
        case (op)
            // loads (3) -> I = 0 
            7'b0000011: ImmSrc = 3'b000; 

            // ExecuteI (19) -> I = 0  
            7'b0010011: ImmSrc = 3'b000;   

            // jalr (103) -> I = 0
            7'b1100111: ImmSrc = 3'b000;   

            // stores (35) -> S = 1
            7'b0100011: ImmSrc = 3'b001;  

            // branches (99) -> B = 2 
            7'b1100011: ImmSrc = 3'b010;  

            // jal (111) -> J = 3 
            7'b1101111: ImmSrc = 3'b011;   

            // auipc (23) -> U = 4
            7'b0010111: ImmSrc = 3'b100;   

            // lui (55) -> U = 4
            7'b0110111: ImmSrc = 3'b100;  

            // default (for R type, etc etc)
            default: ImmSrc = 3'b000;    
        endcase
    end

endmodule