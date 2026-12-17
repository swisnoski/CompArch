# make_memh.py: turns a raw binary from objcopy into the memh format our memory loads
#
# usage: python make_memh.py input.bin output.txt
#
# writes 1024 lines (4 KB), one 32-bit word per line as 8 hex digits, padded with zeros.
# RISC-V is little-endian, so bytes 0-3 of the binary become one word with byte 0 in the
# lowest 8 bits. split_memhfile.py then splits each line into the four byte files.

import sys

WORDS = 1024

data = open(sys.argv[1], 'rb').read()
if len(data) > WORDS * 4:
    sys.exit(f'{sys.argv[1]} is {len(data)} bytes, more than {WORDS * 4} bytes of memory')

data = data + bytes(WORDS * 4 - len(data))

with open(sys.argv[2], 'w') as f:
    for i in range(0, len(data), 4):
        f.write(f'{int.from_bytes(data[i:i+4], "little"):08x}\n')
