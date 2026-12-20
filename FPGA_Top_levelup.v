module FPGA_Top_levelup #(
    parameter integer DIV_COUNT = 125_000_000
) (
    input sys_clk,        // Global 125 MHz clock from Arty Z7-20 oscillator (BUFG)
    input btn_rst,        // Synchronous reset button
    output [3:0] led,     // Lower 4 bits of Accumulator
    output halt_led       // CPU HLT indicator
);

    wire ce_1hz;          // Single-cycle synchronous 1 Hz clock enable pulse
    wire h_flag;          // Halt flag wire
    wire [31:0] acc_wire; // Accumulator value wire

    // Single-cycle synchronous clock enable generator (no derived fabric clock)
    clk_1hz_levelup #(
        .DIV_COUNT(DIV_COUNT)
    ) Div (
        .clk_in(sys_clk),
        .rst(btn_rst),
        .ce_out(ce_1hz)
    );

    // Single clock domain: CPU runs on global sys_clk gated by synchronous ce_1hz
    CPU_Top_levelup CPU (
        .clk(sys_clk),
        .rst(btn_rst),
        .ce(ce_1hz),
        .halt(h_flag),
        .acc_val(acc_wire)
    );

    assign led = acc_wire[3:0];
    assign halt_led = h_flag;

endmodule
