/*

Wow. I can't believe we are really here. After all this time, we are finally writing the actual 
processor. 

This will be similar to the controller file, where we are just going to be wiring up a whole 
bunch of different parts. Luckily, if we designed our parts well, it shouldn't be too much of 
a hassle. 

The input to the processor will be the clock. The list of instructions is specified in a text 
file and read into the system at startup via readmemh. The only output will be the LED from the 
memory, as our processor is not really designed to actually give any insight into what's 
happening internally.

So, to tie everything together, we need the following: 
* A clock 
* Our controller 
* Our memory 
* Our register file 
* Our ALU module 
* Our extend module 
* 3 muxes 

and 6 individual registers that store values between different module states. 

we now also 
*/

// so first, let's include all of our modules here 
`include "memory.sv"
`include "controller.sv"
`include "register_file.sv"
`include "alu.sv"
`include "extend.sv"
`include "mux3.sv"
`include "mux4.sv"

// and then let's make a processor! 
module riscv_multi #(
    // which program to load into instruction memory 
    parameter PROGRAM = "rv32i_test"
)(
    // input
    input logic CLK,

    // outputs 
    output logic led,
    output logic red,
    output logic green,
    output logic blue,
    output logic matrix_data   
);

    // our 6 individual registers
    // basically, these will be driven by the clock and update every cycle 
    // all set as zero for now exept for PC, which starts at x1000 
    logic [31:0] PC = 32'h1000;
    logic [31:0] OldPC = 32'd0;
    logic [31:0] Instr = 32'd0;
    logic [31:0] A = 32'd0;
    logic [31:0] B = 32'd0;
    logic [31:0] ALUOut = 32'd0;

    // outputs of the datapath modules, allowing communication of 32-bit data through the system
    // these will act as wires between the modules, effectively being inserted eventually into always_comb blocks
    logic [31:0] RD1;
    logic [31:0] RD2;
    logic [31:0] ImmExt;
    logic [31:0] SrcA;
    logic [31:0] SrcB;
    logic [31:0] ALUResult;
    logic [31:0] Result;
    logic [31:0] imem_data_out;
    logic [31:0] dmem_data_out;

    // we also need our communicatation to/from the controller 
    // this includes the various controller outputs 
    logic PCWrite;
    logic IRWrite;
    logic RegWrite;
    logic MemWrite;
    logic [1:0] ALUSrcA;
    logic [1:0] ALUSrcB;
    logic [1:0] ResultSrc;
    logic [2:0] ImmSrc;
    logic [3:0] ALUControl;

    // as well as our ALU flags 
    logic zero;
    logic LT;
    logic LTU;




    // okay! and now it's time to wire up some data (based once again, mainly on Figure 7.27)
    // so on each clock edge, we want to do a few different things 
    // 1. if we are writing to the PC (as determined by the controller output PCWrite).
    //      we want to set PC as the result of the ALU MUX, which could be PC + 4, or PC + offset
    // 2. if IRWrite is active, that means we want to move to the next instruction. We move the next 
    //      PC to be the OldPC, and we set the new instruction from memory 
    // 3. we want to set signals A and B as the output of the register file 
    // 4. we want to store the previously calculated ALU value (ALUResult) in ALUOut
    always_ff @(posedge CLK) begin
        if (PCWrite) begin
            PC <= Result;
        end
        if (IRWrite) begin
            OldPC <= PC;
            Instr <= imem_data_out;
        end
        A <= RD1;
        B <= RD2;
        ALUOut <= ALUResult;
    end



    // now that we have taken care of individual registers, it's time to set up the entire datapath! 
    // similar to the controller, we've hopefully named and set up all of our signals appropriately, so 
    // the declaration of all this should be pretty simple

    // we have our controller 
    controller control_unit(
        // inputs
        .CLK(CLK),
        .op(Instr[6:0]),
        .funct3(Instr[14:12]),
        .funct75(Instr[30]),
        .zero(zero),
        .LT(LT),
        .LTU(LTU),

        // outputs
        .PCWrite(PCWrite),
        .IRWrite(IRWrite),
        .RegWrite(RegWrite),
        .MemWrite(MemWrite),
        .ResultSrc(ResultSrc),
        .ALUSrcA(ALUSrcA),
        .ALUSrcB(ALUSrcB),
        .ALUControl(ALUControl),
        .ImmSrc(ImmSrc)
    );

    // the register file (now breaking down the actual instruction to get Rs1, Rs2, and Rd)
    register_file register_file(
        // inputs
        .CLK(CLK),
        .Rs1(Instr[19:15]),
        .Rs2(Instr[24:20]),
        .Rd(Instr[11:7]),
        .WD3(Result),
        .WE3(RegWrite),

        // outputs
        .RD1(RD1),
        .RD2(RD2)
    );

    // extend module, breaking out op [6:0]
    extend extend_module(
        // inputs
        .Instr(Instr[31:7]),
        .ImmSrc(ImmSrc),

        // output
        .ImmExt(ImmExt)
    );

    // SrcA mux4: 00 -> PC, 01 -> OldPC, 10 -> A, 11 -> 32'd0
    mux4 MuxSrcA(
        .d0(PC),
        .d1(OldPC),
        .d2(A),
        .d3(32'd0),
        .signal(ALUSrcA),
        .muxOutput(SrcA)
    );

    // SrcB mux3: 00 -> B, 01 -> ImmExt, 10 -> constant 4 
    mux3 MuxSrcB(
        .d0(B),
        .d1(ImmExt),
        .d2(32'd4),
        .signal(ALUSrcB),
        .muxOutput(SrcB)
    );

    // the ALU 
    alu alu(
        // inputs
        .SrcA(SrcA),
        .SrcB(SrcB),
        .ALUControl(ALUControl),

        // outputs
        .ALUResult(ALUResult),
        .zero(zero),
        .LT(LT),
        .LTU(LTU)
    );

    // Result mux3: 00 -> ALUOut, 01 -> Data (from memory), 10 -> ALUResult
    mux3 MuxResult(
        .d0(ALUOut),
        .d1(dmem_data_out),
        .d2(ALUResult),
        .signal(ResultSrc),
        .muxOutput(Result)
    );


    // and lastly, our memory... which I still have a pretty limited idea of how it works. 
    // but I understant the inputs at least! 
    memory #(
        .IMEM_INIT_FILE_PREFIX(PROGRAM)
    ) mem(
        .clk(CLK),

        // instruction memory
        .imem_address(PC),
        .imem_data_out(imem_data_out),

        // data memory
        .dmem_address(ALUOut),
        .dmem_data_in(B),
        .dmem_wren(MemWrite),
        .funct3(Instr[14:12]),
        .dmem_data_out(dmem_data_out),
        .reset(),

        // LEDs
        .led(led),
        .red(red),
        .green(green),
        .blue(blue),
        .matrix_data(matrix_data)
    );

    // and again, tada! we have a *hopefully* working processor! yippe!

endmodule