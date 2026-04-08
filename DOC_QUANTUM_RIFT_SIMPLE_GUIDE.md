# Quantum Rift — Simple Guide (How the Game Works)

This document explains the **Quantum Rift** FPGA game like you are hearing a story. The real behavior lives in the **Verilog** files in the `design/` folder. If something here disagrees with the code, **the code wins**.

---

## 1. The big idea (what is this project?)

Imagine a **tiny computer chip** (an **FPGA**) that draws a video game on a **monitor** and listens to **buttons**, **switches**, and a **joystick**.

- The game looks a bit like **Geometry Dash**: a little square **runs to the right** because the **world scrolls** past you.
- Sometimes the world flips into a **“quantum”** version: colors and **gravity** can change.
- You can **jump**, **double-jump** in the air, **shoot** with an **infrared (IR)** sensor, and avoid **spikes** and an **enemy**.

The file **`quantum_rift_top.v`** is the **main hub**: it connects all the smaller pieces, like plugs in a power strip.

---

## 2. Words you will see a lot

| Word | Kid-friendly meaning |
|------|----------------------|
| **Clock (`clk`)** | The chip’s heartbeat. Every tick, logic can update. |
| **Reset (`rst`)** | “Start over.” Here it is tied to **switch 15** (see below). |
| **`vsync_tick`** | “A new TV picture frame just started.” Many game updates happen **once per frame** (~60 times per second). |
| **`game_en`** | **“The game is actually playing.”** When this is off, you are on the title screen, dead screen, or win screen. |
| **`world_offset`** | How far the level has **scrolled**. Bigger number = further into the level. |
| **`quantum_mode`** | **0** = “normal” rules for gravity/palette in many places; **1** = “quantum” flipped rules. |
| **`play_mode`** | **0** = cube (jump), **1** = ship (thrust), **2** = ball (flip gravity). Set by **portal tiles** in the level. |
| **Tile** | One square piece of the level floor/wall/hazard. Each tile has a **type** (a small number). |

---

## 3. How you play on the Basys-3 board

### Buttons

- **BTNC (center)** — **Start** the game from the title screen (after reset).

### Joystick (Pmod **JB**, microswitch stick)

- **UP** — Jump / thrust / ball tricks (depends on **play_mode**).
- **LEFT / RIGHT** — Do **not** move the cube left-right in this game; they only change **debug numbers** on the 7-segment display (`joy_x`). The level scrolls automatically.

### IR (Pmod **JA**)

- Point a **TV remote** (or similar) at the sensor to **shoot** (when you have ammo).

### Switches (short list)

| Switches | What they do |
|----------|----------------|
| **SW15** | **Reset** (flip up, then down to run). |
| **SW0** | If **ON** during play: **force death** (demo). |
| **SW3** | **IR polarity** (try flipping if shooting feels backwards). |
| **SW8** | **Force normal world** (`quantum_mode = 0`) when **ON** (unless SW9 wins). |
| **SW9** | **Force quantum world** (`quantum_mode = 1`) when **ON** (overrides timer/portals/SW8). |
| **SW10** | **OFF** = quantum follows **portal tiles** in the level. **ON** = quantum follows the **dimension timer** (and uses **SW2:0** for speed). |
| **SW11** | **OFF** = LED bar (timer style). **ON** = **human LED map** (each LED means something specific). |
| **SW14, SW13, SW12** | Together they pick a **7-segment debug view** (0–7). |

**Human LED map (SW11 = ON):**

- **LD5** = game running (`game_en`)
- **LD2** = quantum on/off
- **LD0–LD1** = play mode (cube / ship / ball)
- **LD4** = IR sees something
- **LD7** = death screen
- …and more — see the comment block at the top of **`quantum_rift_top.v`**.

---

## 4. The story of one frame (what order things happen)

Think of **one frame** like one page in a flip-book:

1. **`vga_runner`** draws the picture (sky, ground, player, shots, enemy) and says when **`vsync_tick`** fires.
2. **`gd_world_scroller`** moves **`world_offset`** so the level slides.
3. **`gd_level_rom`** answers: “What tile is under the player’s feet / head / middle?”
4. **`gd_collision`** decides: on the ground? touching spikes? at the goal?
5. **`gd_physics`** updates **jump, gravity, double-jump**, and **player height** (`player_y`).
6. **`gd_portal_sync`** watches special tiles and may flip **quantum** or **play_mode**.
7. **`projectile_gd`** and **`gd_enemy`** move bullets and the bad guy; **`quantum_rift_top`** checks if a bullet hits the enemy or if the enemy touches you.
8. **`mode_controller`** decides: title, playing, dead, or win.

All of that is **wired together** in **`quantum_rift_top.v`**.

---

## 5. Every important code file (simple English)

### **`quantum_rift_top.v`** — The boss file

- Connects **all modules**.
- Computes **`quantum_mode`** from **SW8, SW9, SW10** and either the **timer** or **portals**.
- Builds **death** (spikes, enemy, or SW0), **win** (goal tile or long scroll), **ammo pickup** pulse, **combat hit** box, and drives **LEDs / 7-seg / VGA / buzzer**.

### **`mode_controller.v`** — Game states

Like a traffic light for the game:

- **TITLE** — Waiting for **BTNC**.
- **PLAY** — Game on (`game_en = 1`).
- **DEAD** — You died; wait ~2 seconds, then try again.
- **WIN** — You finished a goal; short celebration, then next level or back to title.

### **`gd_world_scroller.v`** — Moving the level

- While **`game_en`**, every **`vsync_tick`**, adds a little bit to **`world_offset`** (the world scrolls).
- Resets when you start a level (**`level_arm`**).

### **`gd_level_rom.v`** — The level’s “map book”

- Input: a **world X** and **world Y** pixel.
- Output: a **4-bit tile type** (0–15).
- It is written by hand in code (not loaded from an SD card): platforms, ground, spikes, portals, goal, enemy spawn, ammo tiles, etc.

### **`gd_collision.v`** — “Are you touching something bad or good?”

- Uses **feet / head / middle** tile types and **player_y**.
- **`grounded`** — Feet on solid ground or floor band.
- **`tile_kill`** — Spikes, some ceilings, or falling too far.
- **`at_goal`** — You reached the **goal** tile.
- **`ceiling_hit`** — Bonked the ceiling / spike above.

### **`gd_physics.v`** — Jumping and falling

- **Cube (`play_mode` 0):** Hold **UP** on the ground to **keep hopping** while you stay on the floor.
- **Double jump:** While **in the air**, **tap UP again** (a new press) to get a **second**, slightly weaker jump (only once per time you leave the ground until you land again).
- **Ship (`play_mode` 1):** Hold **UP** for **upward thrust**; gravity still pulls.
- **Ball (`play_mode` 2):** **Edge** on **UP** flips which way gravity pulls for the ball.
- **`quantum_mode`** flips the sign of normal gravity so “down” can swap.

### **`gd_portal_sync.v`** — Special tiles that change the rules

- Looks at the tile under the player column near the **ground row**.
- **Type 4** — Toggles **quantum** when you enter it (with a pulse / flash).
- **Types 5 / 6 / 7** — Set **play_mode** to cube / ship / ball when you enter.
- **Reset** when you stop playing or start a level.

### **`vga_runner.v`** — Painting the screen

- Makes **VGA timing** (640×480 @ 60 Hz).
- Draws parallax stripes, tiles from **`gd_level_rom`**, the **player** (white square at fixed screen X), **projectiles**, **enemy**, HUD (ammo, etc.).
- Uses **`quantum_mode`** and **`flash_active`** for palette / flash effects.

### **`digital_arcade_joystick.v`** — Cleaning joystick wires

- Four **debounced** inputs: left, right, up, down (active **low** when pressed).
- Turns them into **`move_up`**, etc., and fake **`joy_x` / `joy_y`** for the 7-seg debug views.
- **Not** for the old SPI analog Pmod stick — this is for **microswitch** arcade sticks.

### **`debounce.v`** — “Wait until the switch stops wiggling”

- Counts stable clock cycles before believing a button changed.
- **Default** long count for **BTNC**; **shorter** counts for **joystick** directions (see parameters in **`digital_arcade_joystick.v`**).

### **`ir_sensor.v`** — IR eye

- Watches the **IR** pin; optional **active_low** polarity from **SW3**.
- Outputs a **clean** “I see something” signal used for shooting logic.

### **`projectile_gd.v`** — Bullets

- Horizontal shot from the player; **ammo** count; pickup when stepping on **ammo tile** (type **10** in the level ROM).
- **`ir_active`** arms firing (hold remote beam).

### **`gd_enemy.v`** — Bad guy

- Spawns when you pass an **enemy tile** (type **9**).
- Moves **left** toward you; Y depends on **quantum_mode**.
- Dies when **`combat_hit`** is true (bullet box overlap).

### **`dimension_timer.v`** — Automatic quantum flipping

- When **SW10 = 1** and the game is running, flips **`quantum_timer`** on a schedule chosen by **SW2:0** (faster/slower periods).
- Drives **`flash_dim`**, **`dim_flip_pulse`**, **`frames_left`**, **`leds_lit`** for the LED bar.

### **`led_countdown.v`** — LED bar pattern

- Lights LEDs based on **`leds_lit`** and quantum / flash / shot activity.

### **`seg_scanner.v`** — Multiplexed 7-segment display

- Rapidly turns on one digit at a time so four digits look “all on.”

### **`quantum_rift.xdc`** — Pin map (where wires go)

- Tells the tools which **FPGA pin** is **VGA**, **JB joystick**, **JA IR**, **JC buzzer**, **LEDs**, **switches**, **buttons**, **clock**.

---

## 6. Tile types (cheat sheet — from the level ROM + logic)

These are the **meanings** used in **`gd_level_rom.v`** and related modules (some are draw-only hints; **death** uses **`gd_collision`**):

| Type | Rough meaning |
|------|----------------|
| **0** | Empty / air (often) |
| **1** | Solid block / ground |
| **2** | Spike (deadly for feet/body in collision) |
| **3** | Ceiling spike hazard (head) |
| **4** | **Quantum portal** (toggle quantum when `SW10` uses portals) |
| **5** | Portal → **cube** mode |
| **6** | Portal → **ship** mode |
| **7** | Portal → **ball** mode |
| **8** | **Goal** (win) |
| **9** | **Enemy** spawn column |
| **10** | **Ammo** pickup (under feet) |
| *(others)* | Used as level decoration / markers in ROM |

Exact rules can change if you edit **`gd_level_rom.v`** or **`gd_collision.v`**.

---

## 7. Files you usually **do not** synthesize for this game

Listed in **`design/README.txt`** as **legacy / optional**:

- **`spi_master.v`**, **`joystick_decoder.v`** — Old **SPI joystick** path.
- **`physics_engine.v`**, **`runner_physics.v`**, **`runner_obstacles.v`**, **`projectile_fsm.v`**, **`control_invert.v`** — Older **runner** style game pieces (not wired into the current GD top).

They are kept as **reference** or old experiments.

---

## 8. Simulation (`sim/` folder)

- **`tb_quantum_rift_top.v`** — Pretends to press **BTNC** and wiggle **JB** pins to test the design in software.
- **`Makefile`** — Builds with **Icarus Verilog** using **`-DSIMULATION`** for shorter waits.
- Read **`sim/README_SIMULATION.txt`** for commands.

---

## 9. If you want to change the game

- **Easier jumps** — Edit **`JUMP_IMP`** / **`JUMP_IMP_2`** in **`gd_physics.v`**.
- **Slower/faster scroll** — Edit **`gd_world_scroller.v`** step size.
- **New level layout** — Edit **`gd_level_rom.v`** (careful: collision and art must agree).
- **Pin / clock mistakes** — Check **`quantum_rift.xdc`** and Vivado **timing** reports.

---

## 10. One-sentence summary

**Quantum Rift** is a **scrolling platformer** on an FPGA: **`quantum_rift_top`** wires **`gd_*` physics and level**, **`vga_runner`** draws it, **joystick + IR + switches** control you, and **mode_controller** handles **title / play / dead / win**.

---

*This guide was written to match the project layout under `QuantumRift/design/`. Update this document when you change switches or major behavior in `quantum_rift_top.v`.*
