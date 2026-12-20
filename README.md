# RISC-CPU-BTL-HDL

[![CI](https://github.com/phucphamdo/RISC-CPU-BTL-HDL/actions/workflows/rtl-ci.yml/badge.svg)](https://github.com/phucphamdo/RISC-CPU-BTL-HDL/actions/workflows/rtl-ci.yml)

A 32-bit accumulator-based CPU written in Verilog for the course CO1025 (Logic Design with HDL) at HCMUT, group 9, class L01, instructor Huỳnh Phúc Nghị. There are two versions: a basic one with 8 instructions, and an extended "levelup" version with 15 instructions that I also synthesized for an Arty Z7-20 board.

I did the ALU, the accumulator, the unit testbenches for them, the extended version, and the report. Trần Tiến Thành did the control unit (FSM) and top-level integration; Võ Lê Phúc Thịnh did memory, program counter, address mux and instruction register.

## Architecture

One 32-bit bus shared by RAM, instruction register and accumulator (tri-state). Each instruction takes 8 clock cycles driven by a hardwired FSM: address, fetch, load IR, idle, decode, operand fetch, ALU, store.

Instruction word: `[31:28]` opcode, `[27:0]` address.

| Opcode | Op | What it does |
| :-- | :-- | :-- |
| 0000 | HLT | stop |
| 0001 | SKZ | skip next instruction if ACC == 0 |
| 0010 | ADD | ACC = ACC + MEM[addr] |
| 0011 | AND | ACC = ACC & MEM[addr] |
| 0100 | XOR | ACC = ACC ^ MEM[addr] |
| 0101 | LDA | ACC = MEM[addr] |
| 0110 | STO | MEM[addr] = ACC |
| 0111 | JMP | PC = addr |
| 1000 | SUB | ACC = ACC - MEM[addr] |
| 1001 | SHL | ACC = ACC << 1 |
| 1010 | SHR | ACC = ACC >> 1 |
| 1011 | OR | ACC = ACC \| MEM[addr] |
| 1100 | NOT | ACC = ~ACC |
| 1101 | INC | ACC = ACC + 1 |
| 1110 | DEC | ACC = ACC - 1 |

The basic version (`CPU_Top.v`, `ALU.v`, `controller.v`) uses a 3-bit opcode and the first 8 instructions.

## Files

```
ALU*.v, Accumulator*.v, controller*.v, ...   CPU modules (plain = basic, *_levelup = extended)
CPU_Top_levelup.v                            extended CPU top
clk_1hz_levelup.v, FPGA_Top_levelup.v        FPGA wrapper: slow clock enable + LEDs
tb_*.v, *_tb.v                               testbenches
tools/risc32_asm.py                          small assembler (.asm -> .mem)
tools/risc32_sim.py                          Python model of the ISA, used to cross-check the RTL
programs/                                    fibonacci.asm, shift_add_multiply.asm
constraints/arty_z7_20.xdc                   clock/pin constraints
btl/                                         LaTeX report and Vivado screenshots
```

## Run the simulations

Needs Icarus Verilog and Python 3.

```bash
python3 tools/risc32_asm.py --self-test
python3 tools/risc32_sim.py --verify-suite

python3 tools/risc32_asm.py programs/fibonacci.asm -o build_fib.mem
python3 tools/risc32_asm.py programs/shift_add_multiply.asm -o build_mul.mem

SRC="ALU_levelup.v Accumulator_levelup.v address_mux_levelup.v controller_levelup.v \
     instruction_reg_levelup.v memory_levelup.v program_counter_levelup.v CPU_Top_levelup.v"

iverilog -o cpu $SRC tb_CPU_programs.v
vvp cpu +MEM=build_fib.mem +EXP=13     # Fibonacci F7
vvp cpu +MEM=build_mul.mem +EXP=78     # 13 x 6
```

The CI runs the same thing: the Python model and the RTL must give the same accumulator value for both programs.

## FPGA notes

The board clock is 125 MHz, but the CPU should run at about 1 Hz so you can see it on the LEDs. First version divided the clock and fed it to the CPU as a clock. That works in simulation but is bad practice on an FPGA (derived clock in fabric), so now `clk_1hz_levelup` makes a one-cycle enable pulse and the whole design runs on the 125 MHz clock. `tb_FPGA_ce.v` tests that wrapper (with a short divider so it simulates fast).

Vivado results for the extended core, from the report: 232 LUTs, 55 FFs, 0.5 BRAM, timing met. Note those runs were done before I added `constraints/arty_z7_20.xdc` with the real 8 ns clock, and the 4.9 W power number in the report is Vivado's default estimate with no switching activity, so I would not trust either. Re-running implementation with the constraints is still on my list.

Also fixed along the way: the controller used to read RAM during the store phase of INC/DEC/SHL/SHR/NOT; it doesn't any more.

## Report

The LaTeX report (Vietnamese) is in `btl/`, with waveforms and Vivado screenshots:

| ALU waveform | CPU running a small program |
| :-: | :-: |
| ![](./btl/waveALU.png) | ![](./btl/wave.png) |

MIT license.
