// very simple mux 3 design 

module mux3(
    input logic [31:0] d0, d1, d2,
    input logic [1:0] signal,
    output logic [31:0] muxOutput
    );
    always_comb
        case (signal)
            2'b00: muxOutput = d0;
            2'b01: muxOutput = d1;
            2'b10: muxOutput = d2;
            default: muxOutput = 32'd0;
        endcase
endmodule