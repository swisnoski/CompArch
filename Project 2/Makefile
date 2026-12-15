filename = top
pcf_file = iceBlinkPico.pcf

build:
	yosys -p "read_verilog -sv -Imultiprocessor -Imultiprocessor/controller -Imultiprocessor/LED_Matrix $(filename).sv; synth_ice40 -noabc -top top -json $(filename).json"
	nextpnr-ice40 --up5k --package sg48 --json $(filename).json --pcf $(pcf_file) --asc $(filename).asc --timing-allow-fail
	icepack $(filename).asc $(filename).bin

prog: #for sram
	dfu-util --device 1d50:6146 --alt 0 -D $(filename).bin -R

clean:
	del /s /q $(filename).blif $(filename).asc $(filename).json $(filename).bin
