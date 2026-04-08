// ============================================================
// digital_arcade_joystick.v — Microswitch arcade stick (e.g. PWS lever)
//
// Four digital lines: active LOW when that direction's switch closes
// (common arcade wiring: COM → GND, NO → FPGA with pull-up).
//
// Replaces PmodJSTK SPI + joystick_decoder for Quantum Rift top.
//
// Debounce: tune *_CYCLES for f_clk — delay_s ≈ CYCLES / f_clk.
// BTNC still uses default 2_000_000 (~20 ms @ 100 MHz) in debounce.v.
// ============================================================

module digital_arcade_joystick (
    input  wire        clk,

    input  wire        l_n_raw,
    input  wire        r_n_raw,
    input  wire        u_n_raw,
    input  wire        d_n_raw,

    output wire        move_left,
    output wire        move_right,
    output wire        move_up,
    output wire        move_down,
    output wire        jump,
    output wire [2:0]  move_speed,
    output wire [9:0]  joy_x,
    output wire [9:0]  joy_y
);

    // Horizontal: ~1 ms @ 100 MHz. Vertical (jump): shorter — microswitch UP settles fast;
    // long debounce was perceived as huge input lag vs world scroll.
    localparam integer ARCADE_HORIZ_CYCLES = 100_000;
    localparam integer ARCADE_VERT_CYCLES  = 12_000;

    wire dl, dr, du, dd;

    debounce #(.STABLE_CYCLES(ARCADE_HORIZ_CYCLES)) u_dl (.clk(clk), .btn_raw(l_n_raw), .btn_clean(dl));
    debounce #(.STABLE_CYCLES(ARCADE_HORIZ_CYCLES)) u_dr (.clk(clk), .btn_raw(r_n_raw), .btn_clean(dr));
    debounce #(.STABLE_CYCLES(ARCADE_VERT_CYCLES))  u_du (.clk(clk), .btn_raw(u_n_raw), .btn_clean(du));
    debounce #(.STABLE_CYCLES(ARCADE_VERT_CYCLES))  u_dd (.clk(clk), .btn_raw(d_n_raw), .btn_clean(dd));

    // Debounced lines match raw polarity: 0 = pressed (active low)
    assign move_left  = ~dl;
    assign move_right = ~dr;
    assign move_up    = ~du;
    assign move_down  = ~dd;
    assign jump       = 1'b0;

    assign move_speed = (move_left | move_right) ? 3'd3 : 3'd0;

    // Synthetic axes for 7-seg debug (same convention as analog stick)
    assign joy_x = move_right ? (move_left ? 10'd512 : 10'd800)
                 : (move_left ? 10'd200 : 10'd512);
    assign joy_y = move_up ? (move_down ? 10'd512 : 10'd800)
                 : (move_down ? 10'd200 : 10'd512);

endmodule
