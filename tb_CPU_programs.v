`timescale 1ns / 1ps
/*
 * Parameterized End-to-End Program Verification Testbench for CPU_Top_levelup
 * ============================================================================
 * Loads any assembled 32-bit hex image via +MEM=<file.mem> and asserts the
 * final Accumulator value matches +EXP=<decimal> upon HLT assertion.
 *
 * Usage (Icarus Verilog):
 *   iverilog -o build_cpu_prog *_levelup.v tb_CPU_programs.v
 *   vvp build_cpu_prog +MEM=build_fib.mem +EXP=13
 */

module tb_CPU_programs();
    reg clk;
    reg rst;
    wire halt;
    wire [31:0] acc_val;

    reg [1023:0] mem_file;
    integer expected_acc;
    integer i;

    CPU_Top_levelup uut (
        .clk(clk),
        .rst(rst),
        .ce(1'b1),
        .halt(halt),
        .acc_val(acc_val)
    );

    // 100 MHz simulation clock (10 ns period)
    always #5 clk = ~clk;

    initial begin
        clk = 1'b0;
        rst = 1'b1;

        for (i = 0; i < 256; i = i + 1) begin
            uut.RAM.ram[i] = 32'h00000000;
        end

        if (!$value$plusargs("MEM=%s", mem_file)) begin
            $fatal(1, "ERROR: Missing +MEM=<hex_image_path> plusarg!");
        end
        if (!$value$plusargs("EXP=%d", expected_acc)) begin
            $fatal(1, "ERROR: Missing +EXP=<expected_acc_decimal> plusarg!");
        end

        $display("=== Loading program image: %0s (expected ACC = %0d) ===", mem_file, expected_acc);
        $readmemh(mem_file, uut.RAM.ram);

        #15 rst = 1'b0;

        fork
            begin
                wait (halt == 1'b1);
                #20;
                if (acc_val !== expected_acc[31:0]) begin
                    $fatal(1, "=> PROGRAM TEST FAILED: acc_val = %0d (0x%08h), expected %0d",
                           acc_val, acc_val, expected_acc);
                end
                $display("=> PROGRAM TEST PASSED: acc_val = %0d (expected %0d)", acc_val, expected_acc);
                $finish;
            end
            begin
                #200000;
                $fatal(1, "=> TIMEOUT waiting for HLT on program %0s (acc_val = %0d)", mem_file, acc_val);
            end
        join
    end
endmodule
