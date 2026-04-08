// ============================================================
// physics_engine.v
// FSM 2 — Quantum Rift Physics Engine
//
// Uses fixed-point arithmetic: [15:8] = integer, [7:0] = fraction
// This gives sub-pixel smooth motion without any FPU.
//
// Gravity pulls player downward in NORMAL dimension.
// In QUANTUM dimension, gravity is negated (pulls upward).
//
// Runs at 60 Hz (synchronised with VGA vsync pulse).
// ============================================================

module physics_engine (
    input  wire        clk,
    input  wire        rst,
    input  wire        game_en,       // from mode controller
    input  wire        vsync_tick,    // 60 Hz physics tick (from VGA module)

    // Player controls (from joystick decoder)
    input  wire        move_left,
    input  wire        move_right,
    input  wire        jump,
    input  wire [2:0]  move_speed,

    // Dimension state (from dimension FSM)
    input  wire        quantum_mode,  // 0=normal gravity, 1=inverted gravity

    // Collision signals (from collision detector)
    input  wire        col_floor,     // something solid directly below player
    input  wire        col_ceil,      // something solid directly above player
    input  wire        col_left,      // wall to player's left
    input  wire        col_right,     // wall to player's right
    input  wire        col_lethal,    // touched a lethal tile

    // Player position outputs (integer part only, for rendering)
    output wire [9:0]  player_x,      // 0-639 screen pixels
    output wire [8:0]  player_y,      // 0-479 screen pixels

    // Status outputs
    output reg         is_grounded,   // player is standing on something
    output reg         player_dead    // touched a lethal tile
);

// ----------------------------------------------------------------
// Fixed-point position registers [15:8]=integer [7:0]=fraction
// ----------------------------------------------------------------
reg [15:0] pos_x = 16'h5000;   // start at x=80
reg [15:0] pos_y = 16'h6400;   // start at y=100

// Velocity registers (signed, same fixed-point)
reg signed [15:0] vel_x = 0;
reg signed [15:0] vel_y = 0;

// Extract integer parts for output and collision
assign player_x = pos_x[15:6];   // divide by 64 → screen pixels
assign player_y = pos_y[15:6];

// ----------------------------------------------------------------
// Physics constants (fixed-point Q8.8)
// ----------------------------------------------------------------
// GRAVITY: acceleration added to vel_y every frame
// Positive = downward (increases y). 0.3 in Q8.8 = 77
localparam signed [15:0] GRAVITY       = 16'sd77;
localparam signed [15:0] JUMP_FORCE    = -16'sd900; // upward = negative y
localparam signed [15:0] MAX_FALL      = 16'sd700;  // terminal velocity
localparam signed [15:0] H_ACCEL       = 16'sd80;   // horizontal acceleration per frame
localparam signed [15:0] H_FRICTION    = 16'sd40;   // friction when not pressing

// ----------------------------------------------------------------
// FSM states
// ----------------------------------------------------------------
localparam IDLE     = 2'd0,
           AIRBORNE = 2'd1,
           GROUNDED = 2'd2,
           DEAD_ST  = 2'd3;

reg [1:0] state = IDLE;

// Effective gravity — inverted in quantum mode
wire signed [15:0] eff_gravity = quantum_mode ? -GRAVITY : GRAVITY;
wire signed [15:0] eff_jump    = quantum_mode ?  -JUMP_FORCE : JUMP_FORCE;

// Ground/ceiling relative to gravity direction
wire on_ground = quantum_mode ? col_ceil  : col_floor;
wire on_ceil   = quantum_mode ? col_floor : col_ceil;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state      <= IDLE;
        pos_x      <= 16'h5000;
        pos_y      <= 16'h6400;
        vel_x      <= 0;
        vel_y      <= 0;
        is_grounded<= 0;
        player_dead<= 0;
    end else begin

        player_dead <= 0;

        case (state)

            IDLE: begin
                if (game_en) state <= AIRBORNE;
            end

            GROUNDED: begin
                is_grounded <= 1;
                vel_y <= 0;  // kill vertical velocity while grounded

                if (vsync_tick) begin
                    // Horizontal movement
                    if (move_right && !col_right) begin
                        vel_x <= vel_x + H_ACCEL * $signed({1'b0, move_speed});
                    end else if (move_left && !col_left) begin
                        vel_x <= vel_x - H_ACCEL * $signed({1'b0, move_speed});
                    end else begin
                        // Friction
                        if (vel_x > H_FRICTION)       vel_x <= vel_x - H_FRICTION;
                        else if (vel_x < -H_FRICTION) vel_x <= vel_x + H_FRICTION;
                        else                           vel_x <= 0;
                    end

                    // Clamp horizontal velocity
                    if (vel_x > 16'sd400)  vel_x <= 16'sd400;
                    if (vel_x < -16'sd400) vel_x <= -16'sd400;

                    // Apply horizontal position
                    pos_x <= pos_x + vel_x;

                    // Jump
                    if (jump) begin
                        vel_y <= eff_jump;
                        state <= AIRBORNE;
                    end

                    // Check if ground disappeared (e.g. walked off edge)
                    if (!on_ground) state <= AIRBORNE;

                    // Lethal tile
                    if (col_lethal) begin
                        player_dead <= 1;
                        state <= DEAD_ST;
                    end
                end
            end

            AIRBORNE: begin
                is_grounded <= 0;

                if (vsync_tick) begin
                    // Apply gravity
                    vel_y <= vel_y + eff_gravity;

                    // Clamp fall speed
                    if (!quantum_mode && vel_y > MAX_FALL)  vel_y <= MAX_FALL;
                    if ( quantum_mode && vel_y < -MAX_FALL) vel_y <= -MAX_FALL;

                    // Horizontal control in air (slightly reduced)
                    if (move_right && !col_right)
                        vel_x <= vel_x + (H_ACCEL >>> 1);
                    else if (move_left && !col_left)
                        vel_x <= vel_x - (H_ACCEL >>> 1);

                    // Clamp horizontal
                    if (vel_x > 16'sd400)  vel_x <= 16'sd400;
                    if (vel_x < -16'sd400) vel_x <= -16'sd400;

                    // Apply velocity to position
                    pos_x <= pos_x + vel_x;
                    pos_y <= pos_y + vel_y;

                    // Hit ground — land
                    if (on_ground && vel_y > 0) begin
                        vel_y <= 0;
                        state <= GROUNDED;
                    end

                    // Hit ceiling — bounce off
                    if (on_ceil && vel_y < 0) begin
                        vel_y <= -(vel_y >>> 1);  // bounce with dampening
                    end

                    // Lethal tile
                    if (col_lethal) begin
                        player_dead <= 1;
                        state <= DEAD_ST;
                    end
                end
            end

            DEAD_ST: begin
                is_grounded <= 0;
                player_dead <= 1;
                // Stay here until mode controller resets game
                if (!game_en) begin
                    state <= IDLE;
                    pos_x <= 16'h5000;
                    pos_y <= 16'h6400;
                    vel_x <= 0;
                    vel_y <= 0;
                end
            end

        endcase
    end
end

endmodule
