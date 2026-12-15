/*
ALU module
"An Arithmetic/Logical Unit (ALU) combines a variety of mathematical and logical operations '
into a single unit."
takes in two values, A and B (SrcA and SrcB), and performs an operation on them, 
and then returns the result of the operation. 

* An ALU, or Arithmetic Logic Unit - that performs different computations. It takes two inputs,
 A and B, makes a calculation based on an input from the controller (FSM), and outputs a result. 
 We can now specify all the operations needed: we need all 10 operations for the different R and I
type instructions: add, sub, sll, slt, sltu, xor, srl, sra, or, and. (as well as their I type counterparts). 
It also needs to be able to update the PC in different scenarios - which luckily, it can already do via it's 
ADD operation. Then, it also needs to handle branching. It can already calculate equal to, less than, greater 
than or equal to via subtraction, but it doesn't have a way to feed that back into the controller/FSM to choose 
the next state and branch/not branch appropriately. We have the zero flag from the book for BQE and BNE, and we 
can add flags for LT and LTU, which will handle the remaining 4 operations (LT = 1 if LT, LT = 0 if GE).

the ALU operation is chosen by ALUControl, and writes the result to ALUResult 
we can just set this up basically as a wire, using an always_comb block to connect the inputs to 
the outputs. 

ALUControl is the output of the ALUDecoder portion of the decoder. It either comes from the operation 
(in the cases of R and I type instructions) or is directly asserted by ALUOp (which comes from) the 
main FSM. For reference, even though it's not coded here: 
ALUOp = 00 -> Add
ALUOp = 01 -> Subtract 
ALUOp = 10 -> Choose based on decoded instruction 

the operations for ExecuteR/ExecuteI state cover all of the possible operations we have 
* add (ADD) 
* subtract (SUB) 
* shift left logical (SLL) 
* set less than (SLT) 
* set less than unsigned (SLTU)
* xor (XOR) 
* shift right logical (SRL)
* shift right arithmetic (SRA)
* or (OR)
* and (AND)

Even those these are the R-type instructions, they perform the same on all 32 bit integers, 
so it just happens that we list it here as ADD and not ADDI, but it really doesn't matter. 
Those 10 operations are the 10 we need our ALU to perform. 

and then we also need our three flags: 
* zero -> are SrcA and SrcB equal, 1 if yes 
* LT -> is SrcA less than SrcB, 1 if yes 
* LTU -> is unsigned(SrcA) less than unsigned(SrcB), 1 if yess 
*/


module alu(
    input logic [31:0] SrcA,
    input logic [31:0] SrcB,
    input logic [3:0] ALUControl,
    output logic [31:0] ALUResult,
    output logic zero,
    output logic LT,
    output logic LTU

);
    // first, we can set up all our flags
    assign zero = ((SrcA - SrcB) == 32'b0);
    assign LT = ($signed(SrcA) < $signed(SrcB));
    assign LTU = (SrcA < SrcB);

    // and then we can make this ALU work by using a simple wire (always_comb) and a case 
    // so whatever ALUControl selects as the operation, that determines what our result is 
    always_comb begin
        case (ALUControl)
            // if 0 -> ADD
            4'b0000: ALUResult = SrcA + SrcB;

            // if 1 -> SUB
            4'b0001: ALUResult = SrcA - SrcB;

            // if 2 -> SLL
            4'b0010: ALUResult = SrcA << SrcB[4:0];

            // if 3 -> SLT
            4'b0011: ALUResult = ($signed(SrcA) < $signed(SrcB));

            // if 4 -> SLTU
            4'b0100: ALUResult = (SrcA < SrcB);

            // if 5 -> XOR
            4'b0101: ALUResult = SrcA ^ SrcB;

            // if 6 -> SRL
            4'b0110: ALUResult = SrcA >> SrcB[4:0];

            // if 7 -> SRA
            4'b0111: ALUResult = $signed(SrcA) >>> SrcB[4:0];

            // if 8 -> OR
            4'b1000: ALUResult = SrcA | SrcB;

            // if 9 -> AND
            4'b1001: ALUResult = SrcA & SrcB;

            default: ALUResult = 32'b0;
        endcase
    end
endmodule


    
