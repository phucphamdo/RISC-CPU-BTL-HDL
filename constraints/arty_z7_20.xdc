## ============================================================================
## Xilinx Vivado Master Constraints (.xdc) — Digilent Arty Z7-20 (XC7Z020-1CLG400C)
## Top Module: FPGA_Top_levelup.v
## ============================================================================

## 125 MHz System Clock (PL Ethernet Reference Oscillator)
set_property -dict { PACKAGE_PIN H16   IOSTANDARD LVCMOS33 } [get_ports { sys_clk }];
create_clock -add -name sys_clk_pin -period 8.00 -waveform {0 4} [get_ports { sys_clk }];

## Synchronous Reset Push-Button (BTN0)
set_property -dict { PACKAGE_PIN D19   IOSTANDARD LVCMOS33 } [get_ports { btn_rst }];

## 4-Bit Accumulator LSB Result Display (LD0..LD3)
set_property -dict { PACKAGE_PIN R14   IOSTANDARD LVCMOS33 } [get_ports { led[0] }];
set_property -dict { PACKAGE_PIN P14   IOSTANDARD LVCMOS33 } [get_ports { led[1] }];
set_property -dict { PACKAGE_PIN N16   IOSTANDARD LVCMOS33 } [get_ports { led[2] }];
set_property -dict { PACKAGE_PIN M14   IOSTANDARD LVCMOS33 } [get_ports { led[3] }];

## CPU Halt Status Indicator (RGB LED LD4 Blue Channel)
set_property -dict { PACKAGE_PIN L15   IOSTANDARD LVCMOS33 } [get_ports { halt_led }];
