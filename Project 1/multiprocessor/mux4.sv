// very simple mux 4 design 

module mux4(
    input logic [31:0] d0, d1, d2, d3,
    input logic [1:0] signal,
    output logic [31:0] muxOutput
    );
    always_comb
        case (signal)
            2'b00: muxOutput = d0;
            2'b01: muxOutput = d1;
            2'b10: muxOutput = d2;
            2'b11: muxOutput = d3;
        endcase
endmodule