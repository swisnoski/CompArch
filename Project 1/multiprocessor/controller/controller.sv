/*

Now that we've built the alu_decoder, instr_decoder, and fsm, we now need to combine ALL of them
and assemble a full controller. 

From Design Doc: 
Contoller - our controller holds our FSM (specified below), and determines the input based 
on a few things. The inputs to our controller are op, funct3, funct7b5, zero, LT, and LTU. The first 
three, op, funct3, and funct7b5, come from the instruction. The second three - zero, LT, and 
LTU, are the output flags from the ALU that determine branching. The outputs are many, so we 
can divide them into a few different categories. We also input the clock, CLK. First, we have 
write active outputs: PCWrite (allows overwrite of PC), MemWrite (allows overwrite of data 
memory), IRWrite (controls OldPC and Instr), and RegWrite (allows overwrite of Registers). 
Then, we have our different control signals: we have ALUSrcA and ALUSrcB (controls inputs to 
ALU), ALUControl (controls ALU operation), ImmSrc (controls which type of instruction Extend 
module is reading), and ResultSrc (chooses output/stored output of ALU or data). 

The inputs to the controller are everything that's input into the three submodules, plus 
the three ALU flags. The output is everything that's output by the three submodules, with the 
exception of Branch/PCUpdate being wrapped up into a PCWrite output and ALUOp being fed 
back into the ALUDecoder. 

So inputs will be: 
* CLK
* op [6:0]
* funct3 [2:0]
* funct 7 [5]
* zero, LT, LTU flags 

Outputs will be: 
* PCWrite (Branch logic)

* RegWrite (Main_FSM)
* MemWrite (Main_FSM)
* IRWrite (Main_FSM)
* ResultSrc [1:0] (Main_FSM)
* ALUSrcA [1:0] (Main_FSM)
* ALUSrcB [1:0] (Main_FSM)

* ALUControl [3:0] (ALU_Decoder)

* ImmSrc [2:0] (Instr_Decoder)

So all we really have to do in the controller is just initialize the modules and wire them up properly, 
do a bit of branching logic, and we should be all set! 
*/

// we need to include our three sub-modules 
`include "main_fsm.sv"
`include "alu_decoder.sv"
`include "instr_decoder.sv"

module controller(
    input logic CLK,
    input logic [6:0] op,
    input logic [2:0] funct3,
    input logic funct75,
    input logic zero,
    input logic LT,
    input logic LTU,

    // Branch logic 
    output logic PCWrite,

    // main FSM
    output logic IRWrite,
    output logic RegWrite,
    output logic MemWrite,
    output logic [1:0] ResultSrc,
    output logic [1:0] ALUSrcA,
    output logic [1:0] ALUSrcB,

    // ALU Decoder 
    output logic [3:0] ALUControl,

    // Instruction decoder 
    output logic [2:0] ImmSrc
);

    // we need to set up some wires between components of the controller 
    // PCUpdate, Branch, and ALUOp all come out of the FSM
    // PCUpdate and Branch go to calculate PCWrite 
    // ALUOp gets fed back into the ALU decoder to influence ALUControl 
    logic PCUpdate;
    logic Branch;
    logic [1:0] ALUOp;

    // and then we can declare our three sub-modules 

    // first, the FSM 
    main_fsm fsm(
        //inputs 
        .CLK(CLK),
        .op(op),

        //outputs 
        .Branch(Branch),
        .IRWrite(IRWrite),
        .PCUpdate(PCUpdate),
        .RegWrite(RegWrite),
        .MemWrite(MemWrite),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .ResultSrc(ResultSrc),
        .ALUOp(ALUOp)
    );

    // then, the decoder 
    alu_decoder aludec(
        // inputs
        .op5(op[5]),
        .funct3(funct3),
        .funct75(funct75),
        .ALUOp(ALUOp),

        // output 
        .ALUControl(ALUControl)
    );

    // and lastly, the instruction decoder
    instr_decoder instrdec(
        // input 
        .op(op),

        // output 
        .ImmSrc(ImmSrc)
    );

    // and then we also need to handle branch logic. 
    // so, we use a case to figure out if we should take the branch or not 
    // we can look at funct3 to determine which instruction we are currently considering. 
    // then, based on that case, we can check if we meet the condition or not 
    logic condition_met;
    always_comb begin
        case (funct3)
            // beq -> are A and B equal? 
            3'b000: condition_met = zero;

            // bne -> are A and B unequal? 
            3'b001: condition_met = !zero;

            // blt -> is A less than B? 
            3'b100: condition_met = LT;

            // bge -> is A greater than or equal to B? 
            3'b101: condition_met = !LT;

            // bltu -> is A less than B (but unsigned)? 
            3'b110: condition_met = LTU;

            // bgeu -> is A greater than or equal to B (but unsigned)? 
            3'b111: condition_met = !LTU;

            default: condition_met = 1'b0; // and we actually do need a default this time
        endcase
    end

    // okay! and for our very last step, we need to determine if we need to update the PC
    // there are two cases:
    // 1. we are branching AND the condition is met 
    // 2. we are incrementing/jumping to a new PC via JAL or FETCH (only other times PCUpdate is active)
    // if either of these are true, we set PCWrite to be true as well 
    assign PCWrite = PCUpdate | (Branch & condition_met);

endmodule