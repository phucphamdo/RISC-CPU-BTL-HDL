`timescale 1ns / 1ps
/*
 * Single-Clock-Domain FPGA Wrapper Testbench (Synchronous Clock Enable ce_1hz)
 * ============================================================================
 * Verifies FPGA_Top_levelup runs entirely on the global sys_clk domain gated by
 * single-cycle ce_1hz pulses (eliminating derived fabric clock anti-pattern),
 * and verifies unary INC (4'b1101) / DEC (4'b1110) never assert RAM read (rd=1).
 */

module tb_FPGA_ce();
    reg sys_clk;
    reg btn_rst;
    wire [3:0] led;
    wire halt_led;

    integer i;
    integer rd_violations;

    FPGA_Top_levelup #(.DIV_COUNT(4)) uut (
        .sys_clk(sys_clk),
        .btn_rst(btn_rst),
        .led(led),
        .halt_led(halt_led)
    );

    // 125 MHz simulation clock (8 ns period)
    always #4 sys_clk = ~sys_clk;

    // Monitor: unary INC (1101) and DEC (1110) must never assert rd during OP_FETCH/ALU_OP/STORE
    always @(posedge sys_clk) begin
        if (!btn_rst && (uut.CPU.CU.state >= 3'd5)) begin
            if ((uut.CPU.op == 4'b1101 || uut.CPU.op == 4'b1110) && uut.CPU.rd === 1'b1) begin
                $display("ERROR: Spurious rd=1 on unary opcode 4'b%b in state %0d",
                         uut.CPU.op, uut.CPU.CU.state);
                rd_violations = rd_violations + 1;
            end
        end
    end

    initial begin
        sys_clk = 1'b0;
        btn_rst = 1'b1;
        rd_violations = 0;

        for (i = 0; i < 256; i = i + 1) begin
            uut.CPU.RAM.ram[i] = 32'h00000000;
        end

        // Data memory
        uut.CPU.RAM.ram[10] = 32'd15;
        uut.CPU.RAM.ram[11] = 32'd5;
        uut.CPU.RAM.ram[12] = 32'd10;

        // Program: (((15 + 5) << 1) - 10) + 1 - 1 = 30
        uut.CPU.RAM.ram[0] = 32'h5000000A; // LDA 10   -> 15
        uut.CPU.RAM.ram[1] = 32'h2000000B; // ADD 11   -> 20
        uut.CPU.RAM.ram[2] = 32'h90000000; // SHL      -> 40
        uut.CPU.RAM.ram[3] = 32'h8000000C; // SUB 12   -> 30
        uut.CPU.RAM.ram[4] = 32'hD0000000; // INC      -> 31 (unary: rd must be 0)
        uut.CPU.RAM.ram[5] = 32'hE0000000; // DEC      -> 30 (unary: rd must be 0)
        uut.CPU.RAM.ram[6] = 32'h6000000D; // STO 13   -> MEM[13] = 30
        uut.CPU.RAM.ram[7] = 32'h00000000; // HLT

        #24 btn_rst = 1'b0;

        fork
            begin
                wait (halt_led == 1'b1);
                #64;
                if (rd_violations != 0) begin
                    $fatal(1, "=> FPGA CE TEST FAILED: %0d unary rd=1 violations", rd_violations);
                end
                if (uut.CPU.RAM.ram[13] !== 32'd30) begin
                    $fatal(1, "=> FPGA CE TEST FAILED: RAM[13]=%0d, expected 30", uut.CPU.RAM.ram[13]);
                end
                if (led !== 4'd14) begin
                    $fatal(1, "=> FPGA CE TEST FAILED: led=%0d, expected 14 (30 & 0xF)", led);
                end
                $display("=> FPGA CE TEST PASSED! RAM[13]=%0d, led=%0d, halt_led=%0d, rd_violations=%0d",
                         uut.CPU.RAM.ram[13], led, halt_led, rd_violations);
                $finish;
            end
            begin
                #20000;
                $fatal(1, "=> FPGA CE TEST TIMEOUT waiting for halt_led (acc=%0d)", uut.CPU.acc_val);
            end
        join
    end
endmodule
