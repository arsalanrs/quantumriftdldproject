// CUBE / SHIP / BALL vertical physics; quantum_mode flips gravity
// ============================================================

module gd_physics (
    input  wire        clk,
    input  wire        rst,

    input  wire        game_en,
    input  wire        vsync_tick,
    input  wire        level_arm,

    input  wire        quantum_mode,
    input  wire [1:0]  play_mode,

    input  wire        move_up,
    input  wire        grounded,
    input  wire        ceiling_hit,
    input  wire [3:0]  tile_feet,

    output wire [9:0]  player_y,
    output wire        player_jumping
);

    localparam signed [15:0] GRAV_NORM = 16'sd72;
    localparam signed [15:0] JUMP_IMP   = -16'sd880;
    // Slightly weaker second impulse (cube double-jump in air).
    localparam signed [15:0] JUMP_IMP_2 = -16'sd720;
    localparam signed [15:0] SHIP_THRUST = -16'sd120;
    localparam signed [15:0] MAX_FALL  = 16'sd720;
    // Match floor snap (player_y=408) so cube starts grounded; old 9200 was ~y=143 (air).
    localparam signed [15:0] POSQ_SPAWN = 16'sd408 << 6;

    reg signed [15:0] pos_q = POSQ_SPAWN;
    reg signed [15:0] vel_y = 0;
    reg               up_prev = 0;
    reg               ball_grav_flip = 0;
    // Cube: one extra jump per airborne stint; tap UP again mid-air (edge). Re-arm on land.
    reg               double_jump_armed = 1;

    wire signed [15:0] grav_norm = quantum_mode ? -GRAV_NORM : GRAV_NORM;
    wire signed [15:0] grav_ball = (quantum_mode ^ ball_grav_flip) ? -GRAV_NORM : GRAV_NORM;

    assign player_y = pos_q[15:6];
    assign player_jumping = !grounded;

    wire [9:0] feet_b     = player_y + 10'd16;
    wire [9:0] solid_snap = {feet_b[9:5], 5'b0};

    // Cube: hold UP on ground = chain hops; mid-air UP edge + double_jump_armed = double.
    wire cube_hold_jump = (play_mode == 2'd0) && grounded && move_up;
    wire cube_double    = (play_mode == 2'd0) && !grounded && move_up && !up_prev
                         && double_jump_armed;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            pos_q        <= POSQ_SPAWN;
            vel_y        <= 0;
            up_prev      <= 0;
            ball_grav_flip <= 0;
            double_jump_armed <= 1'b1;
        end else if (!game_en || level_arm) begin
            pos_q   <= POSQ_SPAWN;
            vel_y   <= 0;
            up_prev <= 0;
            double_jump_armed <= 1'b1;
            if (level_arm)
                ball_grav_flip <= 0;
        end else begin
            if (vsync_tick) begin
                up_prev <= move_up;

                case (play_mode)
                2'd0: begin
                    if (grounded && move_up)
                        vel_y <= JUMP_IMP;
                    else if (cube_double) begin
                        vel_y <= JUMP_IMP_2;
                        double_jump_armed <= 1'b0;
                    end else begin
                        vel_y <= vel_y + grav_norm;
                        if (vel_y > MAX_FALL)  vel_y <= MAX_FALL;
                        if (vel_y < -MAX_FALL) vel_y <= -MAX_FALL;
                    end
                end
                2'd1: begin
                    if (move_up)
                        vel_y <= vel_y + SHIP_THRUST + (grav_norm >>> 1);
                    else
                        vel_y <= vel_y + grav_norm;
                    if (vel_y > MAX_FALL)  vel_y <= MAX_FALL;
                    if (vel_y < -MAX_FALL) vel_y <= -MAX_FALL;
                end
                default: begin
                    if (move_up && !up_prev)
                        ball_grav_flip <= ~ball_grav_flip;
                    vel_y <= vel_y + grav_ball;
                    if (vel_y > MAX_FALL)  vel_y <= MAX_FALL;
                    if (vel_y < -MAX_FALL) vel_y <= -MAX_FALL;
                end
                endcase

                pos_q <= pos_q + vel_y;

                if (grounded && vel_y > 0 && !cube_hold_jump) begin
                    if (tile_feet == 4'd1)
                        pos_q <= (solid_snap >= 10'd16)
                               ? ({6'b0, (solid_snap - 10'd16)} << 6)
                               : 16'sd0;
                    else
                        pos_q <= (16'sd408 << 6);
                    vel_y <= 0;
                end
                if (ceiling_hit && vel_y < 0) begin
                    vel_y <= 0;
                    if (pos_q < (16'sd52 << 6))
                        pos_q <= 16'sd3328;
                end

                if (play_mode == 2'd0 && grounded)
                    double_jump_armed <= 1'b1;
            end
        end
    end

endmodule
