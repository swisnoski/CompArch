/*
For our register file, we have a pretty simple design. 

The register file - this is kind of like our "working memory". Instructions follow a specific 
convention for how this file is traditionally uses, but for our purposes, it's mostly just an 
32-long "array" of 32 bit registers. We can read and write from these registers. We can now actually 
specify the inputs and outputs that we need from the register. For inputs, we have A1, A2, A3, and WD3. 
A1-A3 all come from the instruction: A1 -> Rs1, A2-> Rs2, and A3 -> Rd. Rs1 and Rs2 (A1 and A2) 
determine the output of the register file, RD1 and RD2. WD3 is the input for data to be written to a 
specific register, Rd, and comes from the Result (Final MUX). In order for WD3 to write to RD, WE3 
needs to be active (from the controller).

Inputs: 
CLK -> clock
Rs1 (A1) -> selects data to output of RD1
Rs2 (A2) -> selects data to output of RD2
Rd (A3) -> selects register to write to for WD3
WD3 -> Data to write to register 
WE3 -> active if writing data to register

Outputs: 
RD1 -> data selected by Rs1 
RD2 -> data selected by Rs2 
*/

module register_file(
    input logic CLK,
    input logic [4:0] Rs1,
    input logic [4:0] Rs2,
    input logic [4:0] Rd,
    input logic [31:0] WD3,
    input logic WE3,

    output logic [31:0] RD1,
    output logic [31:0] RD2
);

// okay so our register file is made up of 32 registers, hence the 5 bit register selectors as 
// inputs. conventionally, each of these registers is responsible for handling specific logic 
// like function logic, stored registers, temporary registers, return address, etc.
// however, within our register file, we don't actually care about any of that, 
// with the exception that x0 should always return 0. Otherwise, we rely on the instructions to 
// use proper software conventions. 

// all WE really need to do is just delcare 32 32-bit registers, and then make sure the output 
// matches Rs1 and Rs2, and that we write WD3 to the register Rd when WE3 is active. Pretty 
// simple task 

// so we declare our registers, register x0 is always 0 
    logic [31:0] registers [31:0];
    initial begin
        registers[0] = 32'd0;
    end

// and then we just assign the output RD1 and RD2 depending on Rs1 and Rs2
    assign RD1 = registers[Rs1];
    assign RD2 = registers[Rs2];

// and then lastly, on the clock edge, if WE3 is high, we put the data of WD3 into the 
// register specified by Rd
    always_ff @(posedge CLK) begin
        if (WE3 && Rd != 5'd0)
            registers[Rd] <= WD3;
    end

endmodule
