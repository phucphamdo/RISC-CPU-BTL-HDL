# 32-Bit Accumulator-Based RISC Microprocessor & 15-Opcode ALU in Verilog HDL (Xilinx Artix-7 FPGA)

[![RTL CI](https://github.com/phucphamdo/RISC-CPU-BTL-HDL/actions/workflows/rtl-ci.yml/badge.svg)](https://github.com/phucphamdo/RISC-CPU-BTL-HDL/actions/workflows/rtl-ci.yml)
[![HDL](https://img.shields.io/badge/RTL_Design-Verilog_HDL_(IEEE_1364)-0284C7?style=flat-square)](./CPU_Top_levelup.v)
[![EDA](https://img.shields.io/badge/Synthesis_%26_STA-Xilinx_Vivado_(Artix--7_%2F_Arty_Z7)-B91C1C?style=flat-square)](./FPGA_Top_levelup.v)
[![Timing](https://img.shields.io/badge/Static_Timing-TNS_0.000_ns_(Zero_Violations)-059669?style=flat-square)](./btl/timing.png)
[![Course](https://img.shields.io/badge/HCMUT_(VNU--HCM)-CO1025_Logic_Design_with_HDL-7C3AED?style=flat-square)](./btl/bia.tex)

<div align="center">
  <img src="./assets/alu-pipeline-anim.svg" width="100%" alt="Live 32-Bit RISC Datapath & 15-Opcode ALU Execution Visualizer" />
</div>

## Abstract

This repository presents the **Register-Transfer Level (RTL) design, modular testbench verification, Static Timing Analysis (STA), and Xilinx Artix-7 FPGA synthesis** of a **32-bit accumulator-based Reduced Instruction Set Computer (RISC) microprocessor** implemented in **Verilog HDL** at the **Faculty of Computer Science and Engineering, Ho Chi Minh City University of Technology (HCMUT – VNU-HCM)**.

The project delivers two complete microarchitectural generations:
1. **Baseline 32-Bit RISC Core (`CPU_Top.v`, `ALU.v`, `controller.v`):** Implements an 8-instruction 3-bit opcode ISA (`[31:29]` Opcode + `[28:0]` Memory Address) over a shared 32-bit tri-state bidirectional data bus orchestrated by a deterministic **8-cycle hardwired Finite State Machine (FSM)** control unit.
2. **Extended "Level-Up" FPGA Core (`CPU_Top_levelup.v`, `ALU_levelup.v`, `FPGA_Top_levelup.v`):** Expands the Instruction Set Architecture to a **4-bit opcode (`[31:28]`, 15 instructions)** with arithmetic/bitwise unary and binary extensions (`SUB`, `SHL`, `SHR`, `OR`, `NOT`, `INC`, `DEC`), a parameterized single-cycle synchronous **Clock Enable (`ce_1hz`)** prescaler (`clk_1hz_levelup.v`) keeping the entire CPU on the global `125 MHz` clock tree (`BUFG`, zero derived fabric clocks), and physical LED/button I/O wrappers targeting the **Xilinx Artix-7 (`Arty Z7-20`)** FPGA board.

---

## Microarchitecture & Datapath Topology

```mermaid
flowchart LR
    CLK["125 MHz Global Clock (BUFG)<br/>sys_clk + ce_1hz pulse"] --> CU["8-State Hardwired<br/>FSM Controller"]
    PC["Program Counter<br/>(32-bit PC)"] -- "pc_out" --> MUX["Address Mux<br/>(sel)"]
    IR["Instruction Register<br/>opcode[3:0] | addr[27:0]"] -- "ir_addr" --> MUX
    MUX -- "addr_mem" --> RAM["Synchronous RAM<br/>(0.5 BRAM Tile)"]
    RAM <-- "32-bit Shared Tri-State Bus (bus_data)" --> IR
    IR -- "opcode[3:0]" --> CU
    IR -- "opcode[3:0]" --> ALU["32-Bit Combinational<br/>15-Op ALU"]
    RAM -- "inB (bus_data)" --> ALU
    ACC["32-Bit Accumulator<br/>(ld_ac)"] -- "inA (acc_out)" --> ALU
    ALU -- "alu_out" --> ACC
    ALU -- "is_zero" --> CU
    ACC -- "Tri-State Buffer (data_e)" --> RAM
```

### Synthesized Xilinx Vivado RTL Schematics

| Full Extended 32-Bit RISC CPU RTL Schematic (`CPU_Top_levelup`) | 32-Bit Combinational ALU RTL Schematic (`ALU`) |
| :---: | :---: |
| ![Extended RISC CPU RTL Schematic](./btl/sodo.png) | ![32-Bit ALU RTL Schematic](./btl/machALU.png) |

---

## Instruction Set Architecture (ISA) & 32-Bit ALU Specification

Instruction words are 32 bits wide:
- **Baseline Core (`ALU.v`):** `[31:29]` 3-bit Opcode · `[28:0]` 29-bit Direct Address (8 instructions).
- **Extended Core (`ALU_levelup.v`):** `[31:28]` 4-bit Opcode · `[27:0]` 28-bit Direct Address (15 instructions). Zero flag is evaluated combinatorially from the Accumulator (`is_zero = (inA == 32'b0)`).

| Opcode (`4-bit`) | Mnemonic | Category | RTL Micro-Operation | Memory Read (`rd`) |
| :---: | :---: | :--- | :--- | :---: |
| `4'b0000` | **`HLT`** | Control | `halt <= 1'b1` (Freeze execution) | No |
| `4'b0001` | **`SKZ`** | Branch | `if (is_zero) PC <= PC + 1` (Skip next instruction if `ACC == 0`) | No |
| `4'b0010` | **`ADD`** | Arithmetic | `ACC <= ACC + MEM[addr]` | Yes |
| `4'b0011` | **`AND`** | Bitwise | `ACC <= ACC & MEM[addr]` | Yes |
| `4'b0100` | **`XOR`** | Bitwise | `ACC <= ACC ^ MEM[addr]` | Yes |
| `4'b0101` | **`LDA`** | Data Transfer | `ACC <= MEM[addr]` | Yes |
| `4'b0110` | **`STO`** | Data Transfer | `MEM[addr] <= ACC` (`data_e = 1`, `wr = 1`) | No |
| `4'b0111` | **`JMP`** | Branch | `PC <= {4'b0000, addr}` (`ld_pc = 1`) | No |
| `4'b1000` | **`SUB`** *(Ext)* | Arithmetic | `ACC <= ACC - MEM[addr]` | Yes |
| `4'b1001` | **`SHL`** *(Ext)* | Shift | `ACC <= ACC << 1` (1-bit logical left shift) | No |
| `4'b1010` | **`SHR`** *(Ext)* | Shift | `ACC <= ACC >> 1` (1-bit logical right shift) | No |
| `4'b1011` | **`OR`** *(Ext)* | Bitwise | `ACC <= ACC \| MEM[addr]` | Yes |
| `4'b1100` | **`NOT`** *(Ext)* | Bitwise Unary | `ACC <= ~ACC` (Bitwise one's complement) | No |
| `4'b1101` | **`INC`** *(Ext)* | Arithmetic Unary | `ACC <= ACC + 32'd1` | No |
| `4'b1110` | **`DEC`** *(Ext)* | Arithmetic Unary | `ACC <= ACC - 32'd1` | No |

### 8-Cycle Hardwired Control Unit FSM (`controller.v` / `controller_levelup.v`)

Each instruction executes deterministically across 8 synchronous clock phases:
`0: INST_ADDR` $\rightarrow$ `1: INST_FETCH` $\rightarrow$ `2: INST_LOAD` $\rightarrow$ `3: IDLE` $\rightarrow$ `4: OP_ADDR` $\rightarrow$ `5: OP_FETCH` $\rightarrow$ `6: ALU_OP` $\rightarrow$ `7: STORE`, driving 9 control signals (`sel`, `rd`, `ld_ir`, `halt`, `inc_pc`, `ld_ac`, `ld_pc`, `wr`, `data_e`) without bus contention (`bus_data = data_e ? acc_out : 32'bz`).

---

## Functional Verification & Simulation Waveforms

Every datapath block is verified individually via dedicated self-checking Verilog testbenches (`ALU_tb.v`, `Accumulator_tb.v`, `controller_tb.v`, `tb_Instruction_Register.v`, `tb_address_mux.v`, `tb_memory.v`, `tb_program_counter.v`) prior to full-system integration (`tb_CPU_System.v`, `tb_CPU_levelup.v`).

| 32-Bit ALU Behavioral Waveform (`ALU_tb.v`) | Full Extended CPU Program Execution (`tb_CPU_levelup.v`) |
| :---: | :---: |
| ![ALU Simulation Waveform](./btl/waveALU.png) | ![Extended CPU System Waveform](./btl/wave.png) |

**System Verification Trace (`tb_CPU_levelup.v`):**
Executes `LDA 10 (15)` $\rightarrow$ `ADD 11 (+5 = 20)` $\rightarrow$ `SHL (<<1 = 40)` $\rightarrow$ `SUB 12 (-10 = 30)` $\rightarrow$ `STO 13 (MEM[13] <= 30)` $\rightarrow$ `HLT`, confirming tri-state write-back (`RAM[13] == 30`) and `acc_val == 30` (`TEST PASSED`).

---

## Post-Synthesis FPGA PPA Metrics (Xilinx Vivado — Artix-7)

| Metric | Baseline Core (`3-bit` ISA) | Extended Core (`4-bit` ISA) | Architectural Analysis |
| :--- | :---: | :---: | :--- |
| **Slice LUTs** | `130` | `232` | Expanded 4-bit instruction decoding (`IR` + `CU`) & 15-op datapath |
| **Slice Registers (FFs)** | `54` | `55` | Compact sequential footprint (`ACC`: 32 FFs, `IR`: 12 FFs, `PC`: 8 FFs, `CU`: 3 FFs) |
| **Block RAM Tiles** | `0.5` | `0.5` | Synchronous main memory mapped onto Artix-7 dedicated BRAM |
| **Bonded IOBs** | `3` | `35` | Exposes 32-bit `acc_val` hardware telemetry & FPGA LED/control pins |
| **Total Negative Slack (TNS)** | **`0.000 ns`** | **`0.000 ns`** | **Zero timing violations** across all `246` static timing endpoints |
| **Failing Endpoints** | `0 / 211` | `0 / 246` | Meets full synchronous timing closure on Xilinx Artix-7 silicon |

**RTL Refactoring & Verification Notes:**
- **Single-Clock-Domain FPGA Integration:** Refactored `clk_1hz_levelup.v`, `CPU_Top_levelup.v`, and `FPGA_Top_levelup.v` to emit a single-cycle synchronous Clock Enable (`ce_1hz`) rather than routing a flip-flop-divided clock onto general fabric routing, keeping all sequential elements on the global `125 MHz` clock tree (`tb_FPGA_ce.v`).
- **Control Unit Read-Enable Fix:** Unified `is_mem_read_op` decoding in `controller_levelup.v` so unary instructions (`SHL`, `SHR`, `NOT`, `INC`, `DEC`) never spuriously assert `rd = 1` during `STORE`, preventing unintended memory bus contention.

> **Engineering Honesty Note (Vivado STA & Power Methodology):** The synthesis utilization (`130`/`232` LUTs, `54`/`55` FFs, `0.5` BRAM), `TNS = 0.000 ns`, and course-report vectorless power figure (`4.901 W`) were generated in Xilinx Vivado using default settings **prior to** applying `constraints/arty_z7_20.xdc` (`create_clock -period 8.000`) and post-route SAIF switching-activity annotation. Accurate dynamic power sign-off and constrained 125 MHz timing closure require re-running Vivado implementation with the XDC file and a real post-route `.saif` activity file.

| Vivado Module Utilization Breakdown | Vivado Static Timing Summary (`TNS = 0.000 ns`) |
| :---: | :---: |
| ![Vivado Utilization Report](./btl/til1.png) | ![Vivado Timing Summary](./btl/timing.png) |

---

## Repository Structure

```text
RISC-CPU-BTL-HDL/
├── ALU.v / ALU_levelup.v                         # Baseline (8-op) & Extended (15-op) 32-bit combinational ALU
├── Accumulator.v / Accumulator_levelup.v         # 32-bit synchronous Accumulator register
├── controller.v / controller_levelup.v           # 8-state hardwired FSM Control Unit
├── Instruction_Register.v / instruction_reg_*.v  # Instruction Register & opcode/address decoder
├── program_counter.v / program_counter_*.v       # Synchronous Program Counter (increment & jump load)
├── address_mux.v / address_mux_levelup.v         # Fetch/Execute memory address multiplexer
├── memory.v / memory_levelup.v                   # Synchronous 32-bit bidirectional RAM
├── CPU_Top.v / CPU_Top_levelup.v                 # Top-level 32-bit RISC CPU integration
├── clk_1hz_levelup.v & FPGA_Top_levelup.v        # Synchronous ce_1hz pulse generator & Arty Z7-20 FPGA wrapper
├── tb_ALU_levelup_regression.v                   # Self-checking 15-opcode ALU regression testbench
├── tb_CPU_programs.v                             # Parameterized end-to-end program RTL testbench (+MEM, +EXP)
├── tb_FPGA_ce.v                                  # Single-clock-domain Clock Enable & unary rd=0 guard testbench
├── *_tb.v / tb_*.v                               # Unit & system-level Verilog verification testbenches
├── tools/risc32_asm.py                           # Two-pass RISC-32 Assembler & Disassembler (.asm -> .mem / Verilog)
├── tools/risc32_sim.py                           # Golden Reference Python ISA Simulator (15-opcode bit-exact model)
├── programs/fibonacci.asm                        # Iterative Fibonacci benchmark program (F_7 = 13)
├── programs/shift_add_multiply.asm               # Shift-and-add software multiplication benchmark (13 x 6 = 78)
├── constraints/arty_z7_20.xdc                    # Xilinx Vivado 125 MHz clock & I/O constraints (Arty Z7-20)
├── .github/workflows/rtl-ci.yml                  # Golden ISA vs Icarus Verilog RTL differential co-simulation CI
├── LICENSE                                       # MIT License
└── btl/                                          # LaTeX technical report (main.tex) & Vivado RTL/STA captures
```

---

## Two-Pass Assembler, Golden ISA Simulator & RTL Co-Simulation

### 1. Assemble & Simulate in Python (`tools/risc32_asm.py` & `tools/risc32_sim.py`)
```bash
# Verify two-pass assembler binary encoding against tb_CPU_levelup.v
python3 tools/risc32_asm.py --self-test

# Execute Golden Reference ISA Simulator suite (Fibonacci F_7=13 & Shift-Add Multiply 13x6=78)
python3 tools/risc32_sim.py --verify-suite

# Assemble programs to $readmemh hex images for Verilog differential co-simulation
python3 tools/risc32_asm.py programs/fibonacci.asm -o build_fib.mem --verilog
python3 tools/risc32_asm.py programs/shift_add_multiply.asm -o build_mul.mem
```

### 2. Differential Golden-vs-RTL Co-Simulation (`Icarus Verilog` or `Xilinx Vivado`)
```bash
# Run exhaustive 15-opcode self-checking ALU regression
iverilog -o sim_alu_reg ALU_levelup.v tb_ALU_levelup_regression.v && vvp sim_alu_reg

# Run full Extended 15-Instruction 32-bit RISC CPU system testbench
iverilog -o sim_cpu_levelup \
  ALU_levelup.v Accumulator_levelup.v address_mux_levelup.v \
  controller_levelup.v instruction_reg_levelup.v memory_levelup.v \
  program_counter_levelup.v CPU_Top_levelup.v tb_CPU_levelup.v
vvp sim_cpu_levelup

# Run parameterized end-to-end programs directly on RTL CPU (bit-exact vs Python Golden Model)
iverilog -o sim_cpu_prog \
  ALU_levelup.v Accumulator_levelup.v address_mux_levelup.v \
  controller_levelup.v instruction_reg_levelup.v memory_levelup.v \
  program_counter_levelup.v CPU_Top_levelup.v tb_CPU_programs.v
vvp sim_cpu_prog +MEM=build_fib.mem +EXP=13
vvp sim_cpu_prog +MEM=build_mul.mem +EXP=78
```

---

## License

Released under the [MIT License](./LICENSE). Copyright (c) 2026 Phạm Đỗ Hồng Phúc.

---

## Authors & RTL Module Ownership

Developed for **CO1025 — Logic Design with HDL** (*Thiết kế Luận lý với HDL*), **Faculty of Computer Science and Engineering, Ho Chi Minh City University of Technology (HCMUT – VNU-HCM)**.

- **Supervising Instructor:** Huỳnh Phúc Nghị
- **Engineering Team (Group 9 — Class L01):**
  - **Phạm Đỗ Hồng Phúc** — *RTL Design of 32-bit ALU (`ALU.v`, `ALU_levelup.v`) & Accumulator Register, Extended Level-Up Integration, Unit Testbenches (`ALU_tb.v`, `Accumulator_tb.v`), and LaTeX Technical Report Synthesis*
  - **Trần Tiến Thành** — *RTL Design of 8-State FSM Control Unit (`controller.v`), Top-Level CPU Integration & System Testbench*
  - **Võ Lê Phúc Thịnh** — *RTL Design of Synchronous Memory, Program Counter, Address Multiplexer & Instruction Register + Unit Testbenches*
