# board_test.s: writes a test pattern to the three LED matrix boards
# expected: pixel 0 red, pixel 7 blue, pixel 8 yellow (red + green), pixel 63 cyan (blue + green)

    addi x0, x0, 0          # nop (does nothing, writes to x0)
    addi x0, x0, 0          # nop
    addi x0, x0, 0          # nop
    addi x0, x0, 0          # nop
    addi x1, x0, 0x101      # pc = 0x00, x1 = 0x00000101 (pixels 0 and 8)
    sw   x1, -36(x0)        # pc = 0x04, red lower   (0xFFFFFFDC) = 0x00000101
    sw   x0, -32(x0)        # pc = 0x08, red upper   (0xFFFFFFE0) = 0x00000000
    addi x2, x0, 0x100      # pc = 0x0C, x2 = 0x00000100 (pixel 8)
    sw   x2, -28(x0)        # pc = 0x10, green lower (0xFFFFFFE4) = 0x00000100
    lui  x3, 0x80000        # pc = 0x14, x3 = 0x80000000 (pixel 63)
    sw   x3, -24(x0)        # pc = 0x18, green upper (0xFFFFFFE8) = 0x80000000
    addi x4, x0, 0x80       # pc = 0x1C, x4 = 0x00000080 (pixel 7)
    sw   x4, -20(x0)        # pc = 0x20, blue lower  (0xFFFFFFEC) = 0x00000080
    sw   x3, -16(x0)        # pc = 0x24, blue upper  (0xFFFFFFF0) = 0x80000000
done:
    jal  x0, done           # pc = 0x28, stay here forever