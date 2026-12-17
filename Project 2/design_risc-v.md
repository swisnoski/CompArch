## High Level Design 

So the risc-v processor as described in the textbook is mostly just a big FSM. Each state takes exactly one clock cycle. Basically, we have two states that fetch and decode an instruction, and then the decoded instruction decides what the next states will be, until we ultimately land back at fetching and decoding the next state. We work through a list of instructions like this. 

So at the very top level, we need our riscv processor to handle a FSM. 

The FSM lives, fittingly, in the controller, which controls various parts of the system such as the muxes, ALU, and write permissions, which allow us to create certain datapaths based on whatever state we are in. 

The controller's inputs are the instruction, which it decodes using several different decoders. The first step is to figure out what type of instruction we have on our hand and go from there. We do this using the op, funct3, and funct7 parts of the instruction. 

Then, we have the riscv_multi module, which initializes the controller in conjunction with everything that the controller controls, and actually makes the connections between the different parts of the system. 

So, what ARE the different parts of the system? 


## Module Design 

Well, we are mostly following the book here on the basic system, and then we get a little creative when we need to add additional functionality. 

The basic system is composed of: 
* The memory - in this case, we have ONE memory module, but with seperate designated addresses and seperate ports for instructions and data, therefore following the harvard arcitecture. 

* The register file - this is kind of like our "working memory". Instructions follow a specific convention for how this file is traditionally uses, but for our purposes, it's mostly just an 32-long "array" of 32 bit registers. We can read and write from these registers 

* An ALU, or Arithmetic Logic Unit - that performs different computations. It takes two inputs, A and B, makes a calculation based on an input from the controller (FSM), and outputs a result 

* Muxes - we have 3 muxes that control how the ALU is handled. We have 1 mux each that control what the INPUTs to A and B are (determine SrcA and SrcB) and then we have a third mux that determines which output/Result we want (or if we want something else as our result, like data). All the muxes are again controlled by the controller, the FSM. 

* Extend - We also have an extend module, that takes certain inputs from the instruction and extends them based on the controller (ImmSrc). The result is passed to SrcB (wired in the risc-v module) 

* Individual registers - then, we occasionally need individual registers to store data between states, like PC (which determines the next instruction) or OldPC, (determines the instruction we are currently reading). These are also initialized in the risc-v module and used to track data between the various components. 

* Controller - takes input from the instructions, determines what state we need to be in, and controls the ALU, MUXES, Write actives/inactives. 

Okay - so now that we understand each of the module components, we next need to understand the various instructions that we could give the system are. From there, we will build out our list of states. 

## List of Instructions

We are implementing the total of the RISC-V 32I set, or RISC-V 32-bit integer set. Luckily for us, we are provided a detailed list in the very back of the textbook.

Let's go type by type and examine each component they use. 

### R-Type Instructions (10)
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

For an R-type instruction, we need to reference values stored on the registers. So, first, we need to get the values from the register file. Then, for each of these instructions, all we need to do is make the ALU capable of performing these operations, and then route the data through the ALU. Easy enough. 


### I-Type Instructions (15) 
* load byte (LB)
* load half (LH)
* load word (LW)
* load byte unsigned (LBU)
* load half unsigned (LHU)
* add immediate (ADDI)
* shift left logical immediate (SLLI)
* set less than immediate (SLTI)
* set less than immediate unsigned (SLTIU)
* xor immediate (XORI) 
* shift right logical immediate (SRLI)
* shift right arithmetic immediate (SRAI)
* or immediate (ORI)
* and immediate (ANDI)
* jump and link register (JALR)

For an I-type instruction, the value is stored in the instruction itself. This is -great! We don't need to grab it from a register file, but we do need to make sure it's 32 bits, so it needs to first run through our extend module. Then, it can go through the ALU as normal. We still need to grab the other value (SrcA) from the register file though. 

For loading data (LB, LH, LW, LBU, LHU), we additionally need to find (or really, calculate) the address of the data we want, and then load it from data memory into the register file on the specified register.  

For JALR, we need to calculate the correct instruction to jump to (rs1 + offset), offset calculated through extend and ALU, and then write the new instruction to the PC (PC OVERWRITE active), while storing the return address (OLDPC + 4) in a register. 



### S-Type Instructions (3)
* store byte (SB)
* store half (SH)
* store word (SW)

To store words, we want to load data from the register file to store in memory. We Once again, we need to calculate the memory address (which uses one register) and load the data from the register (which is a second register), before writing it to data memory. 


### B-Type Instructions (6)
* branch if = (BEQ) 
* branch if != (BNE) 
* branch if < (BLT) 
* branch if >= (BGE)
* branch if < unsigned (BLTU) 
* branch if >= unsigned (BGEU) 

For our B-type instructions, we have a few things we need to do here. First, we need to figure out if the condition presented is met. This can be done with the ALU - we can configure flags to determine if something is equal, unequal, less than, or not less than. Then, if the condition is met, we need to configure the new PC and write to the PC to actually effectively branch. 

This means we also need to calculate a target, which is done by calculating the offset of the target branch, THEN modifying PC.


### U-Type Instructions (2)
* add upper immediate to PC (AUIPC)
* load upper immediate (LUI)

U-Type instructions put thier immediates, the UPPER (hense the U) 20 bits, in a destination register. This allows us to access memory or PC addressses that are VERY far away. But the actual operations here are pretty simple.

LUI just stores the immediate into a register as the upper 20 bits. Requires updating the register file, but that's it. Can be used in combination with something like ADDI, which updates the bottom 12 bits to get a full 32 bits. 

AUIPC calculates the addess of this instruction plus the immediate included in the instruction and stores it in a register. It still requires a jump to actually get to that instruction, but we can just use JALR (jump and link from register) with an offset of 0 to jump there. Or, we can offset even more to get more specific, similar to how we describe above with ADDI. 


### J-Type Instructions (1)
* jump and link (JAL)

For the J type instructions, all we need to do is calculate the correct line to jump to (PC + offset) using the ALU, send it to the PC (PC OVERWRITE active), and then jump to it! Then, we need to store the return address (OLDPC + 4) in the specified (or default) register.  



## Modules Part 2: Electric Boogaloo  

Okay! So now we have all of our instructions specified. Now, let's talk about how we need to update and specify our modules accordingly. 

The basic system is composed of: 
* The memory - the memory remains the same, since we didn't write it. However, we now have a better idea of what instuctions will need to use it: ALL instructions will use the instruction memory, since we need to first load the instruction, obviously (FETCH). However, for DATA, memory the S-type instructions will WRITE to the data memory, and the I-type instruction that load will READ from the data memory. 

* The register file - this is kind of like our "working memory". Instructions follow a specific convention for how this file is traditionally uses, but for our purposes, it's mostly just an 32-long "array" of 32 bit registers. We can read and write from these registers. We can now actually specify the inputs and outputs that we need from the register. For inputs, we have A1, A2, A3, and WD3. A1-A3 all come from the instruction: A1 -> Rs1, A2-> Rs2, and A3 -> Rd. Rs1 and Rs2 (A1 and A2) determine the output of the register file, RD1 and RD2. WD3 is the input for data to be written to a specific register, Rd, and comes from the Result (Final MUX). In order for WD3 to write to RD, WE3 needs to be active (from the controller). 

* An ALU, or Arithmetic Logic Unit - that performs different computations. It takes two inputs, A and B, makes a calculation based on an input from the controller (FSM), and outputs a result. We can now specify all the operations needed: we need all 10 operations for the different R and I type instructions: add, sub, sll, slt, sltu, xor, srl, sra, or, and. (as well as their I type counterparts). It also needs to be able to update the PC in different scenarios - which luckily, it can already do via it's ADD operation. Then, it also needs to handle branching. It can already calculate equal to, less than, greater than or equal to via subtraction, but it doesn't have a way to feed that back into the controller/FSM to choose the next state and branch/not branch appropriately. We have the zero flag from the book for BQE and BNE, and we can add flags for LT and LTU, which will handle the remaining 4 operations (LT = 1 if LT, LT = 0 if GE).

* Muxes - we have 3 muxes that control how the ALU is handled. We can now specify the muxes. We can mostly follow the book for this, with a few small additions for U and J type instructions. MuxA, the mux that controls SrcA for the ALU, needs to chose between PC, OLDPC, and RD1 -> it's a 4 mux (ALSO CAN PICK 0 FOR LUI). MuxB, the mux that controls SrcB for the ALU, needs to choose between RD2, the output from the Extend module, and the constant 4 (for incrementing PC). Lastly, the Result Mux, chooses between ALUOut (value stored in a single register), ALUResult (the immedietly ready ALU result value), and Data (read data from data memory). Each of these muxes is controlled by the controller. 

* Extend - We also have an extend module, that takes certain inputs from the instruction and extends them based on the controller (ImmSrc). The result is passed to SrcB (wired in the risc-v module). We need to extend any instructions that have an immediate value, which is everything but R-type. So our extend needs 5 options -> one for each I-type, S-type, B-type, J-type, and U-type. Of course, the extend is also controlled by the controller. 

* Individual registers - then, we occasionally need individual registers to store data between states. We can now specify each of the individual registers we actually need. We need 6 different individual registers, which temporarily store data between states. We need PC (which determines the next instruction), OldPC, (determines the instruction we are currently reading), Instr (which stores the current instruction), A (which stores the value of rs1), B (which stores rs2), and ALUOut (stores the ALU result from the last cycle). These are also initialized in the risc-v module and used to track data between the various components. 

* Contoller - our controller holds our FSM (specified below), and determines the input based on a few things. The inputs to our FSM are op, funct3, funct7b5, zero, LT, and LTU. The first three, op, funct3, and funct7b5, come from the instruction. The second three - zero, LT, and LTU, are the output flags from the ALU that determine branching. The outputs are many, so we can divide them into a few different categories. We also input the clock, CLK. First, we have write active outputs: PCWrite (allows overwrite of PC), MemWrite (allows overwrite of data memory), IRWrite (controls OldPC and Instr), and RegWrite (allows overwrite of Registers). Then, we have our different control signals: we have ALUSrcA and ALUSrcB (controls inputs to ALU), ALUControl (controls ALU operation), ImmSrc (controls which type of instruction Extend module is reading), and ResultSrc (chooses output/stored output of ALU or data). 


## States! 

Okay - so now that we have a more complete picture of our modules and instructions, we can figure out what states we will actually need. Once again, we can pretty heavily refer to the book here, and just add a few states where needed. The book defines 11 different states as follows: 

S0: Fetch -> fetch an instruction  
S1: Decode -> reads instruction (reads rs1/rs2, computes OldPC + imm, picks state)  
S2: MemAdr -> calculate a memory address (rs1 + imm)
S3: MemRead -> read from memory given a memory address  
S4: MemWB -> write from data memory to a register   
S5: MemWrite -> write to data memory   
S6: ExecuteR -> execute ALU for R-type instruction   
S7: ALUWB -> write ALU output to register  
S8: ExecuteI -> execute ALU for I-type instruction  
S9: JAL -> updates PC to target PC, which is computed automatically in decode   
S10: BEQ -> Check if branch, then jump to new PC + Offset if branched  

Let's go type by type and figure out what additional states we need: 

R-Type: need to first fetch and decode, then we have the ExecuteR state, then we write to the desination register (ALUWB). No additional states needed. 

I-Type: fetch & decode. Then, we have ExecuteI and ALUWB for the simple operations. For loading, we first need to calculate the memory address (MemAdr), then we read data from the memory (MemRead), then we load the data into a register (MemWB). Lastly, for JARL, we WILL need a new state. JARL first performs a calculation (register value + offset), and then jumps to the new state (JAL) and linking back to the old PC. So it follows the same path as JAL, with one new prior state, JALR. 

S-Type: fetch & decode. Then, we just need to calculate the memory address (MemAdr), and write whatever register value to that address (MemWrite). No new states needed. 

B-Type: fetch & decode. So for B-type, we can realistically re-use the BEQ branch for all six of our branch instructions, just like we can reuse ExecuteR for all of our R-type instructions, even though it's a different ALU operation for each. We just need to generalize BEQ to work for each B-type: we will call the new step "Branch" instead, and it will perform a subtraction and look at the ALU flags to determine if a branch will happen or not. 

U-Type: fetch & decode. Then, we DO need new instructions for both our U-type operations. For LUI, we are just taking the immediate passed in the instruction and loading it to a register. This means we need to have the ALUResult/ALUOut be nothing but the immediate, ie, the immediate + 0. Since all current states have the ALU perform an action on SrcA/SrcB, we need a new state and a new MUX option that allows us to choose 0 for SrcA. Then, for AUIPC, we again need a new state that adds the immediate to the OldPC and stores it in a register - which no current states/ALU controls do. So, we have two new states, which we can just call LUI and AUIPC. We can then use ALUWB to write to the registers after these states. 

J-Type: fetch & decode. Our only J-type instruction, JAL, is already handled by the JAL state, so we are all set here. 

So in total, we need to add 3 new states: JALR, LUI, and AUIPC. 

S10: Branch -> checks if a branch is needed, then jumps to branch
S11: JALR -> calculates target from register + offset, then jumps using JAL  
S12: LUI -> adds nothing to the immediate extended value ImmExtend, and saves to reg  
S13: AUIPC -> adds immediate to OldPC then saves to reg using ALUWB  

Our final FSM can be build with the fourteen states.


## Mapping Instructions to States 

As our final two steps to complete the design of the state machine, we need to now map out what each state actually does, and then map each of our instructions to a specific set of states. 

Once again, the book comes in clutch here and provides us information for most of the states already. 

S0: Fetch -> fetch an instruction
* IRWrite Active
* PCUpdate Active
* ALUSrcA = 00 (PC)
* ALUSrcB = 10 (4)
* ALUOp = 00 (add)
* ResultSrc = 10 (ALUResult)

S1: Decode -> reads instruction (reads rs1/rs2, computes OldPC + imm, picks state)
* ALUSrcA = 01 (OldPC)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 00 (add)

S2: MemAdr -> calculate a memory address (rs1 + imm)
* ALUSrcA = 10 (A)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 00 (add)

S3: MemRead -> read from memory given a memory address
* ResultSrc = 00 (ALUOut)

S4: MemWB -> write from data memory to a register
* ResultSrc = 01 (Data)
* RegWrite Active

S5: MemWrite -> write to data memory
* ResultSrc = 00 (ALUOut)
* MemWrite Active

S6: ExecuteR -> execute ALU for R-type instruction
* ALUSrcA = 10 (A)
* ALUSrcB = 00 (B)
* ALUOp = 10 (funct)

S7: ALUWB -> write ALU output to register
* ResultSrc = 00 (ALUOut)
* RegWrite Active

S8: ExecuteI -> execute ALU for I-type instruction
* ALUSrcA = 10 (A)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 10 (funct)

S9: JAL -> updates PC to target PC, which is computed automatically in decode
* ALUSrcA = 01 (OldPC)
* ALUSrcB = 10 (4)
* ALUOp = 00 (add)
* ResultSrc = 00 (ALUOut)
* PCUpdate Active

S10: Branch -> checks if a branch is needed, then jumps to branch
* ALUSrcA = 10 (A)
* ALUSrcB = 00 (B)
* ALUOp = 01 (sub)
* ResultSrc = 00 (ALUOut)
* Branch Active

S11: JALR -> calculates target from register + offset, then jumps using JAL
* ALUSrcA = 10 (A)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 00 (add)

S12: LUI -> adds nothing to the immediate extended value ImmExtend, and saves to reg
* ALUSrcA = 11 (zero)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 00 (add)

S13: AUIPC -> adds immediate to OldPC then saves to reg using ALUWB
* ALUSrcA = 01 (OldPC)
* ALUSrcB = 01 (ImmExt)
* ALUOp = 00 (add)


And then, lastly, we can map out each of our instructions to the needed state! 

Let's go type by type and examine each state they use. 

R-Type Instructions: (add, sub, sll, slt, sltu, xor, srl, sra, or, and)
Fetch -> Decode -> ExecuteR -> ALUWB

I-Type Instructions Load (lb, lh, lw, lbu, lhu) 
Fetch -> Decode -> MemAdr -> MemRead -> MEMWB

I-Type Intstructions Execute (addi, slli, slti, sltiu, xori, srli, srai, ori, andi)
Fetch -> Decode -> ExecuteI -> ALUWB

I-Type Instruction JALR (jalr)
Fetch -> Decode -> JALR -> JAL -> ALUWB

S-Type Instruction (sb, sh, sw)
Fetch -> Decode -> MemAdr -> MemWrite 

B-Type Instructions (beq, bne, blt, bge, bltu, bgeu)
Fetch -> Decode -> Branch 

U-Type Instructions (auipc, lui)
Fetch -> Decode -> LUI -> ALUWB
Fetch -> Decode -> AUIPC -> ALUWB

J-Type Instruction (jal)
Fetch -> Decode -> JAL -> ALUWB

And TADA! We've designed our state machine, have states for each of our instructions, know what specific jobs each module needs to perform, and are totally ready to go! Yippee! 

Okay - one more note actually. There is additional information that comes from the instruction itself, and not the state. For example, when using ExecuteR and ExecuteI, the controller sets ALUOp to 10, which means the ALU mode depends on the instruction op/functions. Similarly, ImmSrc is set by the type of instruction, and not by any specific state. Branch also depends on the instructions funct3 and the ALU flags. 


## Mapping Memory to LEDs 

So - LED time! We need to write a program to blink the LED in an interesting way. 
So, we have a specific "LED register" located at 0xFFFFFFFC, which controls the outputs. So when we write to that register, certain LEDs automatically turn on and off. In this way, we can use a simple memory manipulation program to blink the led. 

so the word "leds" is located at FFFFFFFX, and contains 4 bytes (of 8 bits each), or 256 states per byte, perfect for holding 4 leds in one word. 

The leds are assigned below. 

assign led = (pwm_counter < leds[31:24]);   -> 0xFFFFFFFF
assign red = (pwm_counter < leds[23:16]);   -> 0xFFFFFFFE 
assign green = (pwm_counter < leds[15:8]);  -> 0xFFFFFFFD 
assign blue = (pwm_counter < leds[7:0]);    -> 0xFFFFFFFC
 
And they control brightness using a simple pwm module, also contained in memory. 

So some helpful words to write would be: 
* red	-> 0xFFFF0000  
* yellow -> 0xFFFFFF00   
* green -> 0xFF00FF00  
* cyan-> 0x0000FFFF  
* blue -> 0x000000FF  
* magenta -> 0x00FF00FF  



## Debugging 

Okay... so I make this whole damn processor and I run into trouble. 

I was under the assumption that the memory module would fetch data in a single cycle, such that we could fetch the memory and get the instruction on the same clock edge. However, we first have to REQUEST the memory (feed the memory the address) on clock edge 1, and then get the next instruction FETCH on clock edge 2. We wire the memory to constantly be reporting what instructions is at PC, so when we update PC, it takes an extra cycle for the next instruction to be ready. So this is a problem when we update PC right before FETCH. 

Since our state machine operates on the idea that each state takes one clock edge, this is a big problem. However, it's a relatively easy solution. We just add a debuff REQUEST state to occur before FETCH. Everything that WOULD go to fetch will now go to REQUEST, REQUEST will always go to FETCH, and FETCH will still feed into DECODE. 

Additionally, we have to ever so slightly modify our memread state to recompute the memory address using the ALU, which is fine, since it wasn't being used in that step by anything else. 