# Run from repo root: make -C sim
# Or: cd sim && make

IVERILOG ?= iverilog
VVP      ?= vvp

# Repo root (parent of this sim/ folder)
REPO     := ..
DESIGN   := $(REPO)/design
VFLAGS   := -g2012 -DSIMULATION
SRC_TOP  := $(DESIGN)/quantum_rift_top.v $(DESIGN)/debounce.v \
            $(DESIGN)/digital_arcade_joystick.v $(DESIGN)/mode_controller.v \
            $(DESIGN)/dimension_timer.v $(DESIGN)/ir_sensor.v \
            $(DESIGN)/gd_world_scroller.v $(DESIGN)/gd_level_rom.v \
            $(DESIGN)/gd_collision.v $(DESIGN)/gd_physics.v \
            $(DESIGN)/gd_portal_sync.v $(DESIGN)/gd_enemy.v \
            $(DESIGN)/projectile_gd.v \
            $(DESIGN)/led_countdown.v $(DESIGN)/seg_scanner.v \
            $(DESIGN)/vga_runner.v

.PHONY: all top timer clean

all: top

top: sim.vvp
	cd $(REPO) && $(VVP) sim/sim.vvp

sim.vvp: $(SRC_TOP) tb_quantum_rift_top.v
	$(IVERILOG) $(VFLAGS) -o sim.vvp $(SRC_TOP) tb_quantum_rift_top.v

timer: sim_timer.vvp
	cd $(REPO) && $(VVP) sim/sim_timer.vvp

sim_timer.vvp: $(DESIGN)/dimension_timer.v tb_dimension_timer.v
	$(IVERILOG) -g2012 -o sim_timer.vvp $(DESIGN)/dimension_timer.v tb_dimension_timer.v

clean:
	rm -f sim.vvp sim_timer.vvp $(REPO)/waves.vcd $(REPO)/waves_timer.vcd
