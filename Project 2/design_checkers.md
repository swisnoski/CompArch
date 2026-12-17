Okay so...

Things to make checkers work: 
Need to add a memory peripheral 
Need to initialize data memory 
Need to make my code be able to run C programs

Let's start by adding a memory peripheral. 

The processor can write to externals using lw and sw. All register modification (specifically the register file) is internal. So, to do something like update an LED matrix, we need to write to a memory peripheral. A memory peripheral is an address outside of DMEM that we wire up to a specific output. In this case, we can wire it to an LED controller, which we will then wire to the actual output port of the board. 

Essentially, when data is written to those specific addresses, we output that data to an LED. For the 8x8 matrix, we can continue to super over-simplify things like we did for GOL and just select from three colors instead of 255. As such, we need 3 8x8 boards, for red, green, and blue, with each board just saying if the LED should light up that color or not. Each checker will be red/blue if it's a base color, or red + green/blue + green if it's a king. 
 
This is even more useful than game of life, since by not caring about the specific color of the squares, we only need to use 6 word addresses, two for each board (since each word is 32 bits). This primarily involves messing with memory.sv

So we need to actually set up that hardware pipeline. So the instructions (the checkers code) and the memory module control where the data is stored. We can modify the memory module to check on storing data if it's writing to a memory peripheral. 

What do I need to do this: 
So first, I need to actually edit memory.sv. It needs 3 new 64-bit registers. It needs 6 address checks that update the registers when we store a word to that specific address. We need an always_ff block to update the registers that updates when we write. 

We then need to wire up the LED controller within the memory module, similar to how we control the LED. 

We also need to initialize the memory, and write the program, but let's just build and test this first.


# OKAY LETS GET STARTED 

Mostly just need to add 6 memory addresses to control the board 
Let's just start there. 

We can mostly copy the design of the current LED output, but just wire to our LED matrix module instead. 

0xFFFFFFDC -> red board, pixels 0-31
0xFFFFFFE0 -> red board, pixels 32-63
0xFFFFFFE4 -> green board, pixels 0-31
0xFFFFFFE8 -> green board, pixels 32-63
0xFFFFFFEC -> blue board, pixels 0-31
0xFFFFFFF0 -> blue board, pixels 32-63

When we store a word, we check if we are storing to that peripheral. If we are, we siphon the value from the bus to a register instead of dmem. In the always_ff block we also update the registers to the LED matrix on a clock edge when the store matches. 

This is a relatively simple change, as we are mostly mirroring the existing peripheral. We then also need to add the output port and pass it through top to risc-v to memory. LED matrix writes to the output port through memory -> risc-v -> top -> ws2812 matrix.

Updating memory.sv 
* add three board registers 
* add six address-check signals 
* add write block (always_ff)
* connect to LED_Matrix 