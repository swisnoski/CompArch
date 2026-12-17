    .section .text.start
    .globl _start
_start:
    .rept 64
    nop
    .endr
    li   sp, 0x1000
    call main
