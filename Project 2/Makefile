filename = top
prog_name = checkers
pcf_file = iceBlinkPico.pcf

build:
	yosys -p "read_verilog -sv -Imultiprocessor -Imultiprocessor/controller -Imultiprocessor/LED_Matrix $(filename).sv; synth_ice40 -noabc -top top -json $(filename).json"
	nextpnr-ice40 --up5k --package sg48 --json $(filename).json --pcf $(pcf_file) --asc $(filename).asc --timing-allow-fail
	icepack $(filename).asc $(filename).bin

prog: 
	dfu-util --device 1d50:6146 --alt 0 -D $(filename).bin -R

clean:
	del /s /q $(filename).blif $(filename).asc $(filename).json $(filename).bin

program:
	riscv-none-elf-gcc -march=rv32i -mabi=ilp32 -Os -nostdlib -ffreestanding -Wl,--no-relax -T checkers/link.ld checkers/crt0.s checkers/$(prog_name).c -lgcc -o $(prog_name).elf
	riscv-none-elf-objcopy -O binary -j .text $(prog_name).elf $(prog_name)_imem.bin
	python helper_make_memh.py $(prog_name)_imem.bin $(prog_name).txt
	python helper_split_memhfile.py $(prog_name).txt
	riscv-none-elf-size $(prog_name).elf
