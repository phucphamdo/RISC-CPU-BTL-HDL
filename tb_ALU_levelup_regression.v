`timescale 1ns / 1ps
/*
 * Self-Checking Regression Testbench for 32-Bit Extended 15-Opcode ALU (ALU_levelup)
 * Verifies all 15 ISA operations, edge-case 32-bit wraparound, and combinational zero-flag logic.
 */

module tb_ALU_levelup_regression();
    reg  [31:0] inA;
    reg  [31:0] inB;
    reg  [3:0]  opcode;
    wire [31:0] out;
    wire        is_zero;

    integer pass_cnt = 0;
    integer fail_cnt = 0;

    ALU_levelup dut (
        .inA(inA),
        .inB(inB),
        .opcode(opcode),
        .out(out),
        .is_zero(is_zero)
    );

    task check_op(
        input [3:0]  op,
        input [31:0] a,
        input [31:0] b,
        input [31:0] exp_out,
        input        exp_zero,
        input [63:0] name
    );
        begin
            opcode = op;
            inA    = a;
            inB    = b;
            #5;
            if (out !== exp_out || is_zero !== exp_zero) begin
                $display("[FAIL] %s | op=%b A=%h B=%h => got out=%h zero=%b (expected out=%h zero=%b)",
                         name, op, a, b, out, is_zero, exp_out, exp_zero);
                fail_cnt = fail_cnt + 1;
            end else begin
                pass_cnt = pass_cnt + 1;
            end
        end
    endtask

    initial begin
        $display("=== Starting 32-Bit 15-Opcode ALU_levelup Self-Checking Regression ===");

        check_op(4'b0000, 32'h00000000, 32'hDEADBEEF, 32'h00000000, 1'b1, "HLT_ZERO");
        check_op(4'b0001, 32'h12345678, 32'hFFFFFFFF, 32'h12345678, 1'b0, "SKZ_PASS");
        check_op(4'b0010, 32'd125000,   32'd375000,   32'd500000,   1'b0, "ADD_NORM");
        check_op(4'b0010, 32'hFFFFFFFF, 32'h00000001, 32'h00000000, 1'b0, "ADD_WRAP");
        check_op(4'b0011, 32'hF0F0F0F0, 32'h0FF00FF0, 32'h00F000F0, 1'b0, "AND_MASK");
        check_op(4'b0100, 32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF, 1'b0, "XOR_COMP");
        check_op(4'b0101, 32'h00000000, 32'hCAFEBABE, 32'hCAFEBABE, 1'b1, "LDA_LOAD");
        check_op(4'b0110, 32'h87654321, 32'h11111111, 32'h87654321, 1'b0, "STO_PASS");
        check_op(4'b0111, 32'h0000BEEF, 32'h00000010, 32'h0000BEEF, 1'b0, "JMP_PASS");

        // Extended 4-bit ALU instructions
        check_op(4'b1000, 32'd1000,     32'd350,      32'd650,      1'b0, "SUB_POS ");
        check_op(4'b1001, 32'h00000014, 32'h00000000, 32'h00000028, 1'b0, "SHL_1BIT");
        check_op(4'b1010, 32'h80000002, 32'h00000000, 32'h40000001, 1'b0, "SHR_1BIT");
        check_op(4'b1011, 32'hF0000000, 32'h0000000F, 32'hF000000F, 1'b0, "OR_MERGE");
        check_op(4'b1100, 32'h00FF00FF, 32'h00000000, 32'hFF00FF00, 1'b0, "NOT_INV ");
        check_op(4'b1101, 32'd41,       32'd0,        32'd42,       1'b0, "INC_ONE ");
        check_op(4'b1110, 32'd1,        32'd0,        32'd0,        1'b0, "DEC_ONE ");

        $display("=== Regression Summary: %0d PASSED, %0d FAILED ===", pass_cnt, fail_cnt);
        if (fail_cnt != 0) begin
            $fatal(1, "ALU_levelup regression failed!");
        end
        $finish;
    end
endmodule
