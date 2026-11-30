/*
Okay! Time for our main FSM! This is the big kahuna, basically the whole project. 

Let's start with inputs and outputs and build from there. 

Our main FSM takes in op [6:0] and determines which state we need to be in. We also know 
what state we were last in, so we can properly jump from state to state. For example,
if we are in the ExecuteR state, we know we need to go to the ALUWB state next. 

We also take in the clock

we output:
* Branch
* PCUpdate 
* RegWrite 
* MemWrite 
* IRWrite
* ResultSrc [1:0]
* ALUSrcB [1:0]
* ALUSrcA [1:0]
* ALUOp [1:0]

well, we already have our 14 different states, which states transition to which other states, 
and the outputs of each state defined in risc-v_design.md. so we need to set up a system where 
on each clock edge, we jump to the next appropriate state. 

we can do something along the lines of this: 
always_ff -> jump from current state to next state 
always_comb -> based on current state and op, set the outputs 
always_comb -> based on current state and op, choose the next state 

we could technically combine the two always_comb blocks, but I have them seperated in my design,
so I'm just going to leave it like this for now. 
*/


module main_fsm(
    input logic CLK,
    input logic [6:0] op,

    output logic Branch,
    output logic IRWrite,
    output logic PCUpdate,
    output logic RegWrite,
    output logic MemWrite,
    output logic [1:0] ALUSrcA,
    output logic [1:0] ALUSrcB,
    output logic [1:0] ResultSrc,
    output logic [1:0] ALUOp
);

// okay, this is a finite state machine, so let's start with our states. 
// copying over the states from the design doc 
    localparam FETCH = 4'd0;
    localparam DECODE = 4'd1;
    localparam MEMADR = 4'd2;
    localparam MEMREAD = 4'd3;
    localparam MEMWB = 4'd4;
    localparam MEMWRITE = 4'd5;
    localparam EXECUTER = 4'd6;
    localparam ALUWB = 4'd7;
    localparam EXECUTEI = 4'd8;
    localparam JAL = 4'd9;
    localparam BRANCH = 4'd10;
    localparam JALR = 4'd11;
    localparam LUI = 4'd12;
    localparam AUIPC = 4'd13;
    localparam REQUEST = 4'd14;

    // and then we need to set our current state and our next states 
    // we start out in the fetch state, to fetch the first instruction 
    logic [3:0] current_state = REQUEST;
    logic [3:0] next_state;

    // and then on every clock edge, we set our state to the next state 
    always_ff @(posedge CLK) begin
        current_state <= next_state;
    end


    // and now, the fun part! actually calculating the outputs and next state based on the 
    // current state and op 

    // let's start by calculating the next state
    // for many of our states, the next state is actually obvious. Fetch always goes to Decode,
    // ExecuteR always goes to ALUWB, ALUWB always goes back to fetch, etc. The tricky ones are 
    // going to be Decode and MemAdr, which are the only ones that have multiple options. For those, 
    // we will just decode the op and figure it out from there  
    always_comb begin
        // oh, and of course we will be doing this with just a case block 
        case (current_state)
            // again, for most of these, it's actually very straightforward what the next state it 
            FETCH: next_state = DECODE;
            MEMREAD: next_state = MEMWB;
            MEMWB: next_state = REQUEST;
            MEMWRITE: next_state = REQUEST;
            EXECUTER: next_state = ALUWB;
            ALUWB: next_state = REQUEST;
            EXECUTEI: next_state = ALUWB;
            JAL: next_state = ALUWB;
            BRANCH: next_state = REQUEST;
            JALR: next_state = JAL;
            LUI: next_state = ALUWB;
            AUIPC: next_state = ALUWB;
            REQUEST: next_state = FETCH;

            // for decode, we need to depend entirely on the op. Just going off table B.1
            DECODE: begin
                case (op)
                    // (3) -> I-Type, loads
                    7'b0000011: next_state = MEMADR;

                    // (19) -> I-type ALU
                    7'b0010011: next_state = EXECUTEI;

                    // (23) -> U-Type, auipc
                    7'b0010111: next_state = AUIPC;

                    // (35) -> S-Type, stores
                    7'b0100011: next_state = MEMADR;

                    // (51) -> R-type, ALU
                    7'b0110011: next_state = EXECUTER;

                    // (55) -> U-Type, lui
                    7'b0110111: next_state = LUI;

                    // (99) -> B-Type, branches
                    7'b1100011: next_state = BRANCH;

                    // (103) -> I-Type, jalr
                    7'b1100111: next_state = JALR;

                    // (111) -> J-Type, jal
                    7'b1101111: next_state = JAL;

                    default: next_state = REQUEST; // shouldn't hit this but need it just in case 
                endcase
            end

            // then, if we are at a MemAdr, we also need to figure out if we are reading are writing.
            // if we are reading, op matches a load, op = 0000011, otherwise it's a write  
            MEMADR: begin
                if (op == 7'b0000011)
                    next_state = MEMREAD;
                else
                    next_state = MEMWRITE;
            end
            
            default: next_state = REQUEST; // again, shouldn't hit this but whatever it's needed 
        endcase
    end


    // okay! well that wasn't so bad. and this next part is tedious, but it shouldn't be too bad either. 
    // we already have all of our outputs defined in our design doc, so we just copy them over to here 
    always_comb begin
        // if something isn't specified, we set it to zero 
        IRWrite = 1'b0;
        PCUpdate = 1'b0;
        Branch = 1'b0;
        RegWrite = 1'b0;
        MemWrite = 1'b0;
        ALUSrcA = 2'b00;
        ALUSrcB = 2'b00;
        ResultSrc = 2'b00;
        ALUOp = 2'b00;

        case (current_state)
            FETCH: begin
                IRWrite = 1'b1;
                PCUpdate = 1'b1;
                ALUSrcA = 2'b00;
                ALUSrcB = 2'b10;
                ALUOp = 2'b00;
                ResultSrc = 2'b10;
            end

            DECODE: begin
                ALUSrcA = 2'b01;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
            end

            MEMADR: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
            end

            MEMREAD: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
                ResultSrc = 2'b00;
            end

            MEMWB: begin
                ResultSrc = 2'b01;
                RegWrite = 1'b1;
            end

            MEMWRITE: begin
                ResultSrc = 2'b00;
                MemWrite = 1'b1;
            end

            EXECUTER: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b00;
                ALUOp = 2'b10;
            end

            ALUWB: begin
                ResultSrc = 2'b00;
                RegWrite  = 1'b1;
            end

            EXECUTEI: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b01;
                ALUOp = 2'b10;
            end

            JAL: begin
                ALUSrcA = 2'b01;
                ALUSrcB = 2'b10;
                ALUOp = 2'b00;
                ResultSrc = 2'b00;
                PCUpdate  = 1'b1;
            end

            BRANCH: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b00;
                ALUOp = 2'b01;
                ResultSrc = 2'b00;
                Branch = 1'b1;
            end

            JALR: begin
                ALUSrcA = 2'b10;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
            end

            LUI: begin
                ALUSrcA = 2'b11;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
            end

            AUIPC: begin
                ALUSrcA = 2'b01;
                ALUSrcB = 2'b01;
                ALUOp = 2'b00;
            end

            REQUEST: begin
                // the memory address is constantly reporting the 
                // instruction at PC, but it just needs to wait a cycle after 
                // we update PC in order for it to be updated. 
            end
        endcase
    end

endmodule