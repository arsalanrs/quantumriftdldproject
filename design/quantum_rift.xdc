## ============================================================
## quantum_rift.xdc — Basys-3 rev B (Digilent pinout)
##
## Vivado MUST target: Part xc7a35t, Package cpg236, Speed -1
##   (full name: xc7a35tcpg236-1). Any other package will report
##   "not a valid package pin" for U18, W5, J1, etc.
##
## Remove or disable other .xdc / board presets that assign the same
## ports (e.g. LVCMOS18 on sw[*]) or DRC will fail (bank VCCO clash).
## ============================================================

## Clock
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -add -name sys_clk -period 10.00 -waveform {0 5} [get_ports clk]

## Buttons
set_property PACKAGE_PIN U18 [get_ports btnC]
set_property PACKAGE_PIN T18 [get_ports btnU]
set_property PACKAGE_PIN W19 [get_ports btnL]
set_property PACKAGE_PIN T17 [get_ports btnR]
set_property PACKAGE_PIN U17 [get_ports btnD]
set_property IOSTANDARD LVCMOS33 [get_ports btnC]
set_property IOSTANDARD LVCMOS33 [get_ports btnU]
set_property IOSTANDARD LVCMOS33 [get_ports btnL]
set_property IOSTANDARD LVCMOS33 [get_ports btnR]
set_property IOSTANDARD LVCMOS33 [get_ports btnD]

## Slide switches [0:15]
set_property PACKAGE_PIN V17 [get_ports {sw[0]}]
set_property PACKAGE_PIN V16 [get_ports {sw[1]}]
set_property PACKAGE_PIN W16 [get_ports {sw[2]}]
set_property PACKAGE_PIN W17 [get_ports {sw[3]}]
set_property PACKAGE_PIN W15 [get_ports {sw[4]}]
set_property PACKAGE_PIN V15 [get_ports {sw[5]}]
set_property PACKAGE_PIN W14 [get_ports {sw[6]}]
set_property PACKAGE_PIN W13 [get_ports {sw[7]}]
set_property PACKAGE_PIN V2  [get_ports {sw[8]}]
set_property PACKAGE_PIN T3  [get_ports {sw[9]}]
set_property PACKAGE_PIN T2  [get_ports {sw[10]}]
set_property PACKAGE_PIN R3  [get_ports {sw[11]}]
set_property PACKAGE_PIN W2  [get_ports {sw[12]}]
set_property PACKAGE_PIN U1  [get_ports {sw[13]}]
set_property PACKAGE_PIN T1  [get_ports {sw[14]}]
set_property PACKAGE_PIN R2  [get_ports {sw[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {sw[*]}]

## PMOD JA — HW-201 IR OUT (JA1 / J1). Sensor 3.3V + GND from JA PWR/GND.
set_property PACKAGE_PIN J1 [get_ports ja_ir]
set_property IOSTANDARD LVCMOS33 [get_ports ja_ir]
set_property PULLUP TRUE [get_ports ja_ir]

## PMOD JB — Arcade microswitch stick (active low; internal pull-ups)
## JB1=L, JB2=R, JB3=U, JB4=D — COM on joystick harness → PMOD GND
set_property PACKAGE_PIN A14 [get_ports jb_l_n]
set_property PACKAGE_PIN A16 [get_ports jb_r_n]
set_property PACKAGE_PIN B15 [get_ports jb_u_n]
set_property PACKAGE_PIN B16 [get_ports jb_d_n]
set_property IOSTANDARD LVCMOS33 [get_ports jb_l_n]
set_property IOSTANDARD LVCMOS33 [get_ports jb_r_n]
set_property IOSTANDARD LVCMOS33 [get_ports jb_u_n]
set_property IOSTANDARD LVCMOS33 [get_ports jb_d_n]
set_property PULLUP TRUE [get_ports jb_l_n]
set_property PULLUP TRUE [get_ports jb_r_n]
set_property PULLUP TRUE [get_ports jb_u_n]
set_property PULLUP TRUE [get_ports jb_d_n]

## PMOD JC — Buzzer (JC1 = K17)
set_property PACKAGE_PIN K17 [get_ports jc_buzzer]
set_property IOSTANDARD LVCMOS33 [get_ports jc_buzzer]

## LEDs [0:15]
set_property PACKAGE_PIN U16 [get_ports {led[0]}]
set_property PACKAGE_PIN E19 [get_ports {led[1]}]
set_property PACKAGE_PIN U19 [get_ports {led[2]}]
set_property PACKAGE_PIN V19 [get_ports {led[3]}]
set_property PACKAGE_PIN W18 [get_ports {led[4]}]
set_property PACKAGE_PIN U15 [get_ports {led[5]}]
set_property PACKAGE_PIN U14 [get_ports {led[6]}]
set_property PACKAGE_PIN V14 [get_ports {led[7]}]
set_property PACKAGE_PIN V13 [get_ports {led[8]}]
set_property PACKAGE_PIN V3  [get_ports {led[9]}]
set_property PACKAGE_PIN W3  [get_ports {led[10]}]
set_property PACKAGE_PIN U3  [get_ports {led[11]}]
set_property PACKAGE_PIN P3  [get_ports {led[12]}]
set_property PACKAGE_PIN N3  [get_ports {led[13]}]
set_property PACKAGE_PIN P1  [get_ports {led[14]}]
set_property PACKAGE_PIN L1  [get_ports {led[15]}]
set_property IOSTANDARD LVCMOS33 [get_ports {led[*]}]

## 7-Segment display
set_property PACKAGE_PIN W7 [get_ports {seg[0]}]
set_property PACKAGE_PIN W6 [get_ports {seg[1]}]
set_property PACKAGE_PIN U8 [get_ports {seg[2]}]
set_property PACKAGE_PIN V8 [get_ports {seg[3]}]
set_property PACKAGE_PIN U5 [get_ports {seg[4]}]
set_property PACKAGE_PIN V5 [get_ports {seg[5]}]
set_property PACKAGE_PIN U7 [get_ports {seg[6]}]
set_property IOSTANDARD LVCMOS33 [get_ports {seg[*]}]

set_property PACKAGE_PIN U2 [get_ports {an[0]}]
set_property PACKAGE_PIN U4 [get_ports {an[1]}]
set_property PACKAGE_PIN V4 [get_ports {an[2]}]
set_property PACKAGE_PIN W4 [get_ports {an[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {an[*]}]

## VGA (stub driven — Milestone 2)
set_property PACKAGE_PIN G19 [get_ports {vga_r[0]}]
set_property PACKAGE_PIN H19 [get_ports {vga_r[1]}]
set_property PACKAGE_PIN J19 [get_ports {vga_r[2]}]
set_property PACKAGE_PIN N19 [get_ports {vga_r[3]}]
set_property PACKAGE_PIN N18 [get_ports {vga_g[0]}]
set_property PACKAGE_PIN L18 [get_ports {vga_g[1]}]
set_property PACKAGE_PIN K18 [get_ports {vga_g[2]}]
set_property PACKAGE_PIN J18 [get_ports {vga_g[3]}]
set_property PACKAGE_PIN J17 [get_ports {vga_b[0]}]
set_property PACKAGE_PIN H17 [get_ports {vga_b[1]}]
set_property PACKAGE_PIN G17 [get_ports {vga_b[2]}]
set_property PACKAGE_PIN D17 [get_ports {vga_b[3]}]
set_property PACKAGE_PIN P19 [get_ports vga_hs]
set_property PACKAGE_PIN R19 [get_ports vga_vs]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_r[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_g[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports {vga_b[*]}]
set_property IOSTANDARD LVCMOS33 [get_ports vga_hs]
set_property IOSTANDARD LVCMOS33 [get_ports vga_vs]
