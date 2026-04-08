Quantum Rift — FPGA design sources (Vivado)
=============================================

Add to your Vivado project (Design Sources):
  All .v files in this folder (includes vga_runner, runner_*, control_invert,
  digital_arcade_joystick).

Optional reference (not instantiated): physics_engine.v, spi_master.v,
  joystick_decoder.v — legacy / PmodJSTK SPI path.

Add to Constraints:
  quantum_rift.xdc

Top module: quantum_rift_top

Quantum testing (no extra RTL)
-------------------------------
- Press BTNC after reset to enter play (game_en). Dimension flips use sw[2:0]
  for period (101 = fastest ~0.5 s at 60 Hz). At each flip: VGA white flash,
  buzzer, quantum_mode toggles (controls invert + palette).
- sw[11]=1: "human" LEDs — LD3 = quantum_mode (see quantum_rift_top header).

Obstacle difficulty: sw[7:5]
----------------------------
- 000–001: easiest (slow scroll, long spawn gap, ~50% spawn skip).
- 010–011 / 100–101: medium.
- 110–111: hardest (near original pacing).

VGA: top 26px = HUD (score left, ammo right + bar); parallax stripes in
  sky/mid/near bands. See VGA_FUTURE_SCOPE.txt for further Subway-style art.

Do not add files from ../sim/ to synthesis — those are for Icarus / simulation only.
