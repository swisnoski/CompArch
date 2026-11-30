/* 
ALU DECODER 

alu decoder module is a sub-part of the controller. it takes in 
* ALUOp [1:0] from the main FSM -> determines if we read from the instruction or if we are just 
doing whatever the FSM needs us to do. 00 -> ADD, 01 -> SUB, 10-> Instruction 

* funct3[2:0] (from Instruction) -> determines which operation we are using. each R-Type and 
I-Type operation uses this to determine what the ALU should be doing. 
    000 -> ADD/SUB
    001 -> SLL
    010 -> SLT
    011 -> SLTU
    100 -> XOR
    101 -> SRL/SRA
    110 -> OR
    111 -> AND

* funct7 [5] (from Instruction) -> further specifies operation. as seen above, if ALUOp is 10
(ie, we use the instruction to choose ALU mode), function3 being 000 or 101 is ambiguous, with
000 being EITHER ADD or SUB and 101 being EITHER SRL or SRA. funct7 bit 5 tells us which is correct 
    000 & 0 -> ADD
    000 & 1 -> SUB 
    101 & 0 -> SRL
    101 & 1 -> SRA

* lastly, op bit 5 just tells us if we need to check for funct7 bit 5. Many I-types do not 
have a funct7, so in MOST instances, we only need to check funct7 [5] for R type instructions.
the one exception here are the shifts, which have function codes for both R and I types. 


so, based on those inputs, we output ALUControl, which determines what operation the ALU performs
*/

module alu_decoder(
    input logic op5,
    input logic [2:0] funct3,
    input logic funct75,
    input logic [1:0] ALUOp,

    output logic [3:0] ALUControl 
);

    // so, all we need here is once again a wire with a few cases and if statements 
    // will only lightly comment here since each of the branches/cases are explained in detail above 
    always_comb begin
        case (ALUOp)
            // 00 -> forced ADD -> mode 0
            2'b00: ALUControl = 4'b0000;

            // 01 -> forced SUB -> mode 1
            2'b01: ALUControl = 4'b0001;

            // 10 -> decided by the instruction
            2'b10: begin
                // once decided by instruction, we then look at funct3
                case (funct3)
                    // if ambiguous case 000, could be add or subtract 
                    // there is no subi, so we check both op5 and funct7
                    3'b000: begin
                        if (op5 && funct75)
                            // SUB -> mode 1
                            ALUControl = 4'b0001; 
                        else
                            // else ADD -> mode 0
                            ALUControl = 4'b0000;
                    end

                    // then, most of the other funct3 maps directly to an ALU control 
                    // sll, slli -> mode 2
                    3'b001: ALUControl = 4'b0010;

                    // slt, slti -> mode 3
                    3'b010: ALUControl = 4'b0011;

                    // sltu, sltiu -> mode 4
                    3'b011: ALUControl = 4'b0100;

                    // xor, xori -> mode 5
                    3'b100: ALUControl = 4'b0101;

                    // if ambiguous case 101, could be SRL or SRA
                    // since both have funct7, no need to check op5
                    3'b101: begin
                        if (funct75)
                            // sra, srai -> mode 7
                            ALUControl = 4'b0111;
                        else
                            // srl, srli -> mode 6
                            ALUControl = 4'b0110;
                    end

                    // or, ori -> mode 8
                    3'b110: ALUControl = 4'b1000;

                    // and, andi -> mode 9 
                    3'b111: ALUControl = 4'b1001;
                endcase
            end

            default: ALUControl = 4'b0000; // Default is ADD? Doesn't really matter shouldn't ever be default afaik
        
        endcase
    end

endmodule