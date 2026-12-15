// our whole processor (riscv_multi includes everything else, including memory)
`include "riscv_multi.sv"

module top (
    input logic clk,
    output logic LED,
    output logic RGB_R,
    output logic RGB_G,
    output logic RGB_B,
    output logic _49a       
);

    // the LED signals coming out of our processor (from the memory's PWM)
    logic led;
    logic red;
    logic green;
    logic blue;

    // our processor!
    riscv_multi #(
        .PROGRAM("board_test")
    ) processor(
        .CLK(clk),
        .led(led),
        .red(red),
        .green(green),
        .blue(blue),
        .matrix_data(_49a)
    );

    // the board's LEDs are active-low 
    assign LED = ~led;
    assign RGB_R = ~red;
    assign RGB_G = ~green;
    assign RGB_B = ~blue;

endmodule
