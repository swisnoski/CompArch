/* link.ld: tells the linker where things go in our processor's memory
 *
 *   code      -> instruction memory, starting at 0x1000 (crt0 first, since the PC starts there)
 *   variables -> data memory, starting at 0x0 (they start at zero, like data memory does)
 */

MEMORY
{
    IMEM : ORIGIN = 0x1000, LENGTH = 4K
    DMEM : ORIGIN = 0x0000, LENGTH = 4K
}

SECTIONS
{
    .text : { *(.text.start) *(.text*) } > IMEM
    .bss  : { *(.sbss*) *(.bss*) *(COMMON) } > DMEM
}
