// c_test.c: first C program on our processor
//
// draws the same test pattern as board_test.s, but from C.
// each board is two 32-bit words: the first holds pixels 0-31, the second pixels 32-63.
// pixel p in a word is bit (p & 31), so pixel 0 is 1 << 0, pixel 63 is 1 << 31 of the second word.
//
// expected on the matrix: pixel 0 red (top left), pixel 7 blue (top right),
// pixel 8 yellow (one under red), pixel 63 cyan (bottom right)

#define BOARDS ((volatile unsigned int *)0xFFFFFFDC)    // [0..1] red, [2..3] green, [4..5] blue

int main(void)
{
    BOARDS[0] = (1u << 0) | (1u << 8);  // red: pixels 0 and 8
    BOARDS[1] = 0;
    BOARDS[2] = (1u << 8);              // green: pixel 8 (+ red = yellow)
    BOARDS[3] = (1u << 31);             // green: pixel 63
    BOARDS[4] = (1u << 7);              // blue: pixel 7
    BOARDS[5] = (1u << 31);
    while (1);
}
