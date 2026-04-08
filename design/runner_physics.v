// ============================================================
// runner_physics.v — Subway-style: 3 lanes + jump + duck
// Mechanics (locked): 3 lanes, L/R change lane with cooldown.
// Stick up = jump (edge), stick down = duck (hold). Quantum inverts
// all four directions before they reach this module.
// ============================================================

module runner_physics (
    input  wire        clk,
    input  wire        rst,
    input  wire        game_en,
    input  wire        vsync_tick,

    input  wire        move_left,
    input  wire        move_right,
    input  wire        move_up,
    input  wire        move_down,

    output reg  [1:0]  player_lane,   // 0,1,2
    output wire        player_jumping,
    output reg         player_ducking,
    output wire [9:0]  player_x,      // VGA anchor (lane -> x)
    output wire [8:0]  player_y       // VGA anchor (jump offset)
);

    localparam LANE_COOLDOWN = 4'd8;
    localparam JUMP_FRAMES   = 5'd22;

    reg [3:0] lane_cd = 0;
    reg [4:0] jump_t  = 0;
    reg       up_prev = 0;

    // Lane: step at most once per cooldown when stick held
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            player_lane    <= 2'd1;
            lane_cd        <= 0;
            jump_t         <= 0;
            player_ducking <= 0;
            up_prev        <= 0;
        end else if (!game_en) begin
            player_lane    <= 2'd1;
            lane_cd        <= 0;
            jump_t         <= 0;
            player_ducking <= move_down;
            up_prev        <= 0;
        end else begin
            player_ducking <= move_down;

            if (lane_cd != 0)
                lane_cd <= lane_cd - 1;

            if (vsync_tick) begin
                if (jump_t != 0)
                    jump_t <= jump_t - 1;
                else if (move_up && !up_prev && !move_down && !player_ducking)
                    jump_t <= JUMP_FRAMES;
                up_prev <= move_up;

                if (lane_cd == 0) begin
                    if (move_left && !move_right && player_lane > 0) begin
                        player_lane <= player_lane - 1;
                        lane_cd     <= LANE_COOLDOWN;
                    end else if (move_right && !move_left && player_lane < 2) begin
                        player_lane <= player_lane + 1;
                        lane_cd     <= LANE_COOLDOWN;
                    end
                end
            end
        end
    end

    assign player_jumping = (jump_t != 0);

    // Screen position for VGA (approx lane centers at 640 wide)
    wire [9:0] base_x = (player_lane == 2'd0) ? 10'd160
                      : (player_lane == 2'd1) ? 10'd320
                                              : 10'd480;
    assign player_x = base_x;
    // Jump raises sprite ~48 px equivalent for hitboxes
    assign player_y = 9'd380 - (player_jumping ? 9'd48 : 9'd0);

endmodule
