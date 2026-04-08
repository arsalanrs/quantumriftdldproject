Simulation without Vivado (macOS / Linux / Windows)
==================================================

RTL lives in ../design/ . All testbenches and models stay in this sim/ folder.

Option A — Icarus Verilog + GTKWave (recommended, free)
--------------------------------------------------------
1) Install
   macOS:  brew install icarus-verilog gtkwave
   Ubuntu: sudo apt install iverilog gtkwave

2) From the QuantumRift repo root, build the full top bench:

   iverilog -g2012 -DSIMULATION -o sim/sim.vvp \
     design/quantum_rift_top.v design/debounce.v design/digital_arcade_joystick.v \
     design/mode_controller.v design/dimension_timer.v design/ir_sensor.v \
     design/gd_world_scroller.v design/gd_level_rom.v design/gd_collision.v \
     design/gd_physics.v design/gd_portal_sync.v design/gd_enemy.v \
     design/projectile_gd.v design/led_countdown.v design/seg_scanner.v design/vga_runner.v \
     sim/tb_quantum_rift_top.v

   (Run vvp from repo root so waves.vcd lands next to design/ and sim/)
   vvp sim/sim.vvp

   gtkwave waves.vcd

   Or:  make -C sim   (same result; vvp run from repo root)

3) Faster unit test (dimension timer only, no joystick SPI):

   iverilog -g2012 -o sim/sim_timer.vvp design/dimension_timer.v sim/tb_dimension_timer.v
   vvp sim/sim_timer.vvp
   gtkwave waves_timer.vcd

Important
---------
• Always compile with -DSIMULATION so shortened delays apply (debounce,
  vsync tick, IR debounce, buzzer hold). Never define SIMULATION for Vivado
  bitstreams — only for iverilog/verilator benches.

• Arcade stick inputs are driven in tb_quantum_rift_top (jb_*_n regs, idle high).

Option B — EDA Playground / Colab
---------------------------------
Upload everything under design/*.v plus sim/tb_*.v ,
add -DSIMULATION in compile options, list design paths as above.

Option C — Verilator (lint + C++ sim)
-------------------------------------
  verilator --timing --trace -Wall -DSIMULATION \
    --cc design/quantum_rift_top.v ... --exe sim_main.cpp

What to look at in GTKWave
--------------------------
• dut/jb_l_n / player_lane — arcade direction vs lane
• dut/quantum_mode, dut/led, dut/frames_left — dimension timer
• dut/shot_count after ja_ir pulses low
• jc_buzzer after dim_flip_pulse
