// checkers.c: a game of checkers that plays itself on the 8x8 LED matrix
//
// the board is 64 squares, numbered 0-63 from the top left to the bottom right,
// the same way the LED matrix numbers its pixels. square (row, col) is board[row*8 + col].
//
// each square holds a number:
//   0 = empty, 1 = red piece, 2 = red king, -1 = blue piece, -2 = blue king
//
// red starts at the "top" and moves down, blue starts at the "bottom" and moves up.
// every turn, the side that's moving picks a random legal move. if a jump is possible, it has to jump.
// this is to make sure that the game will actually finish eventually so jumps always happen 

// the addresses of our memory mapped peripherals, which are sequential, so we can reference them all using the same 
// defined variable 
// BOARDS[0] is 0xFFFFFFDC, BOARDS[1] is 0xFFFFFFE0, and so on, 4 bytes apart, just like an array:
//   [0] red pixels 0-31,   [1] red pixels 32-63
//   [2] green pixels 0-31, [3] green pixels 32-63 (we use green for kings)
//   [4] blue pixels 0-31,  [5] blue pixels 32-63
#define BOARDS ((volatile unsigned int *)0xFFFFFFDC)

// we also define our MILLIS counter, which was already defined for us in memory (thanks Brad!)
#define MILLIS (*(volatile unsigned int *)0xFFFFFFF8)   

// we also have a few global variables to make this work. 
signed char board[64];                       // the 64 squares
unsigned char move_from[48], move_to[48];    //  list of legal moves
int move_count;                              // how many moves are in the list
unsigned int rng;                            // the current random number


// so the first thing to do is define some helper functions. the helper functions we will start with are 
// wait, rng, and draw. these are needed for the more complex parts of the code 
// * wait will simply wait for a specific number of seconds based on our MILLIS counter
//      we save the time we started, then keep checking the timer until enough time has passed

// given a specific number of ms, we just do nothing until those seconds have passed 
void wait_ms(unsigned int ms)
{
    unsigned int start = MILLIS;
    while (MILLIS - start < ms);
}

// pick a random number from 0 to n-1.
// okay admittedly I had to look up how to do this. but essentially, when we generate a list of all possible moves, 
// we want to pick a random one each time so that the games have some variety. (EXCEPT in the case that a jump in possible, 
// in which case we jump). 

// the function below takes in a number n, the range of random numbers to generate (in this case, it will always be equal to 
// move_cout), and then we will return a specific random number.

// to do this, we can use what's known as a "linear feedback shift register"
// based on the example on the wikipedia page for linear feedback shift registers.
int random_below(int n)
{
    while (1) {
        // first, we scramble the previous random number to get the next random number
        unsigned int lowest_bit = rng & 1;  // so we take the lowest bit and then 
        rng = rng >> 1;                     // shift everything right by one
        if (lowest_bit == 1)
            rng = rng ^ 0xB400;             // if a 1 fell off, flip bits 15, 13, 12, and 10
                                            // for some reason this works like magic and creates a very random pattern 

        // lastly, we select a number from the bottom 6 bits, which should covers all the possible moves we could actually have
        int r = rng & 63;

        // however, if we are OVER the number of selected moves (ie, we have 10 moves and select 20),
        // then we loop until we get a random number that actually selects a move 
        if (r < n)
            return r;
    }
}

// next, we need to write a helper function to draw the board, which is essentially the same as 
// sending the board to the matrix. 

// as a reminder, the board is already configured via memory peripheral, so "sending to the board"
// is really just the same as setting all the peripherals, which is really just the same as writing 
// to the BOARDS array. 

// we go through every square, and turn on its bit in the red, green, and blue boards.
// red pieces go on the red board, blue pieces on the blue board. If a piece is a king, it 
// also gets drawn on the green board. 

// no inputs and outputs to this, since it just uses the board variable 
// 0 = empty, 1 = red piece, 2 = red king, -1 = blue piece, -2 = blue king
void draw(void)
{
    unsigned int red[2] = {0, 0}, green[2] = {0, 0}, blue[2] = {0, 0};

    for (int i = 0; i < 64; i++) {
        int half = i >> 5;                  // 2^5 = 32, squares 0-31 go in [0], squares 32-63 go in [1]
        unsigned int bit = 1u << (i & 31);  // the bit for this square inside that half
        if (board[i] > 0)
            red[half] |= bit;
        if (board[i] < 0)
            blue[half] |= bit;
        if (board[i] == 2 || board[i] == -2)
            green[half] |= bit;
    }

    // write all six boards to the peripheral. each of these is one store (sw) instruction
    BOARDS[0] = red[0];   
    BOARDS[1] = red[1];
    BOARDS[2] = green[0]; 
    BOARDS[3] = green[1];
    BOARDS[4] = blue[0];  
    BOARDS[5] = blue[1];
}

// lastly, now we actually have the game engine 
// find every legal move for one side (1 = red, -1 = blue, based on the input, side) and save them in the move list.
// in our game of checkers, if you can jump you have to, so we do two passes: the first pass only looks
// for jumps, and if we didn't find any, the second pass looks for normal moves

// the whole find_moves function can just be implemented via case handling. we check if a move is valid, and check
// if it's off the board, if the square is free, etc etc. we do this for jumps (2 diagonal) and then for regular moves (1 diagonal)
void find_moves(int side)
{
    move_count = 0;
    // we want to look for jumps first. If we can jump, we jump 
    for (int jump = 1; jump >= 0; jump--) {
        for (int i = 0; i < 64; i++) {
            int piece = board[i];

            // skip empty squares and the other side's pieces
            if (piece == 0 || (piece > 0) != (side > 0))
                continue;

            // try both directions up and down (-1 is up, 1 is down)
            for (int row_direction = -1; row_direction <= 1; row_direction += 2) {
                // normal pieces can only move forward, which is the same direction as their side
                // (red is 1 and moves down, blue is -1 and moves up). kings can go either way

                if (piece == side && row_direction != side)
                    continue;
                // try both directions left and right
                for (int column_direction = -1; column_direction <= 1; column_direction += 2) {
                    // the row and column of the square we're starting from
                    int start_row = i >> 3;   // same as i / 8
                    int start_col = i & 7;    // same as i % 8 (the bottom 3 bits)

                    // how far we move: 1 square diagonally for a normal move, 2 for a jump
                    int row_step = row_direction;
                    int col_step = column_direction;
                    if (jump) {
                        row_step = row_direction + row_direction;          // twice as far
                        col_step = column_direction + column_direction;
                    }

                    // where we'd land
                    int row = start_row + row_step;
                    int col = start_col + col_step;

                    // skip it if that's off the board
                    if (row < 0 || row > 7 || col < 0 || col > 7)
                        continue;

                    int to = (row << 3) | col;
                    // skip it if the landing square isn't empty
                    if (board[to] != 0)
                        continue;

                    // for a jump, there has to be an enemy piece in the square we jump over.
                    // that square is exactly halfway between where we start and where we land
                    if (jump) {
                        int middle = board[(i + to) >> 1];
                        if (middle == 0 || (middle > 0) == (side > 0))
                            continue;
                    }

                    // it's legal! add it to the list
                    move_from[move_count] = i;
                    move_to[move_count] = to;
                    move_count++;
                }
            }
        }
        // if we found any jumps, we're done. 
        // otherwise we have to loop again and look for normal moves
        if (move_count > 0)
            return;
    }
}

// woo hoo! and we are basically done! time to tie it all together in main

// 
// first, we set up a new game: red on the top 3 rows, blue on the
// bottom 3 rows. we draw it and wait 2 seconds so you can see the start.
//
// then we play, one turn at a time:
//   1. find every legal move for the side whose turn it is
//   2. if there aren't any, that side loses and the game is over
//          if a side has a piece, it will ALWAYS have at least one move 
//   3. pick one of the moves at random and make it
//   4. if it was a jump, remove the piece we jumped over
//   5. if a piece reached the other side, make it a king
//   6. draw the new board, wait 1 second, and switch sides

int main(void)
{
    rng = 0xABCD;   // the 16 bit starting value for our random numbers

    // first, we just want to loop through a bunch of games infinity
    while (1) {
        // set up the board; red fills rows 0-2, blue fills rows 5-7, and the middle is empty
        for (int i = 0; i < 64; i++) {
            int row = i >> 3, col = i & 7;
            board[i] = 0;
            if ((row + col) & 1) {
                if (row < 3)
                    board[i] = 1;
                if (row > 4)
                    board[i] = -1;
            }
        }
        // then we draw the board and wait for 2 seconds 
        draw();
        wait_ms(2000);   // show the starting board for 2 seconds

        // play until one side can't move, or until 200 moves (so two kings can't chase each other forever)
        int side = 1;    // red goes first
        while (1) {
            find_moves(side);
            // if there are no moves, this side loses and the game is over
            if (move_count == 0)
                break;

            // pick a random move from the list and make it
            int k = random_below(move_count);
            int from = move_from[k], to = move_to[k];
            board[to] = board[from];
            board[from] = 0;

            // a normal move goes 7 or 9 squares, and a jump goes 14 or 18. so if we moved
            // more than 10, it was a jump, and we remove the piece we jumped over (halfway between)
            if (to - from > 10 || from - to > 10)
                board[(from + to) >> 1] = 0;

            // if a piece reaches the other side, it becomes a king
            if ((to >> 3) == 7 && board[to] == 1)
                board[to] = 2;    // red made it to the bottom row
            if ((to >> 3) == 0 && board[to] == -1)
                board[to] = -2;   // blue made it to the top row

            // show the new board, wait a second, and switch sides
            draw();
            wait_ms(1000);
            side = -side;
        }

        // the game's over. show the final board for 3 seconds, then start a new game
        wait_ms(3000);
    }
}
