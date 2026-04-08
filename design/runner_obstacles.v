// ============================================================
// runner_obstacles.v — 8 slots, scroll, LFSR spawn, collisions
// Projectile kills: kill_shoot[] computed combinationally from proj_*.
// ============================================================

module runner_obstacles (
    input  wire        clk,
    input  wire        rst,
    input  wire        game_en,
    input  wire        vsync_tick,

    input  wire [2:0]  obs_difficulty, // 0=easiest … 7≈original pace

    input  wire [1:0]  player_lane,
    input  wire        player_jumping,
    input  wire        player_ducking,

    input  wire        proj_active,
    input  wire [1:0]  proj_lane,
    input  wire [8:0]  proj_z,

    output reg         player_dead,
    output reg         ammo_pickup_pulse,

    output wire [7:0]  obs_act,
    output wire [15:0] obs_lane_vec,
    output wire [15:0] obs_type_vec,
    output wire [71:0] obs_dist_vec
);

    localparam T_LOW   = 2'd0,
               T_HIGH  = 2'd1,
               T_SHOOT = 2'd2,
               T_AMMO  = 2'd3;

    localparam H_NEAR  = 9'd28;
    localparam H_CRASH = 9'd10;
    localparam PROX    = 9'd22;

    reg [7:0]  slot_active;
    reg [1:0]  slot_lane [0:7];
    reg [1:0]  slot_type [0:7];
    reg [8:0]  slot_dist [0:7];

    reg [15:0] lfsr = 16'hBEE5;
    wire       fb = lfsr[15] ^ lfsr[12] ^ lfsr[5] ^ lfsr[0];

    reg [5:0] spawn_cd = 0;

    integer idx, jdx;
    reg        dead_hit, ammo_hit, spawn_done;
    reg [8:0]  diff;

    wire [7:0] kill_shoot;
    wire [7:0] alive_after_kill;

    // Pacing: easier = smaller scroll step, longer spawn cooldown, farther spawns
    wire [8:0] scroll_amt =
        (obs_difficulty >= 3'd6) ? 9'd3 : (obs_difficulty >= 3'd3) ? 9'd2 : 9'd1;

    wire [5:0] spawn_cd_base =
        (obs_difficulty >= 3'd6) ? 6'd18
      : (obs_difficulty >= 3'd5) ? 6'd22
      : (obs_difficulty >= 3'd4) ? 6'd30
      : (obs_difficulty >= 3'd3) ? 6'd36
      : (obs_difficulty >= 3'd2) ? 6'd42
      : 6'd52;

    function automatic [8:0] dist_abs;
        input [8:0] a, b;
        begin
            dist_abs = (a > b) ? (a - b) : (b - a);
        end
    endfunction

    genvar gi;
    generate
        for (gi = 0; gi < 8; gi = gi + 1) begin : g_kill
            wire [8:0] dff = dist_abs(slot_dist[gi], proj_z);
            assign kill_shoot[gi] = slot_active[gi] && (slot_type[gi] == T_SHOOT)
                && proj_active && (proj_lane == slot_lane[gi]) && (dff < PROX);
        end
    endgenerate

    assign alive_after_kill = slot_active & ~kill_shoot;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            slot_active <= 0;
            for (idx = 0; idx < 8; idx = idx + 1) begin
                slot_lane[idx] <= 0;
                slot_type[idx] <= 0;
                slot_dist[idx] <= 0;
            end
            lfsr               <= 16'hBEE5;
            spawn_cd           <= 0;
            player_dead        <= 0;
            ammo_pickup_pulse  <= 0;
        end else begin
            player_dead       <= 0;
            ammo_pickup_pulse <= 0;

            if (!game_en) begin
                slot_active <= 0;
                spawn_cd    <= 0;
            end else if (vsync_tick) begin

                lfsr <= {lfsr[14:0], fb};

                // Apply projectile kills then scroll using masked alive
                for (idx = 0; idx < 8; idx = idx + 1) begin
                    if (kill_shoot[idx])
                        slot_active[idx] <= 0;
                    else if (alive_after_kill[idx]) begin
                        if (slot_dist[idx] >= scroll_amt)
                            slot_dist[idx] <= slot_dist[idx] - scroll_amt;
                        else
                            slot_dist[idx] <= 0;
                    end
                end

                dead_hit = 0;
                ammo_hit = 0;
                for (idx = 0; idx < 8; idx = idx + 1) begin
                    if (slot_active[idx] && (slot_lane[idx] == player_lane)
                        && (slot_dist[idx] < H_NEAR) && (slot_dist[idx] > 0)) begin
                        case (slot_type[idx])
                            T_LOW: begin
                                if (!player_jumping)
                                    dead_hit = 1;
                            end
                            T_HIGH: begin
                                if (!player_ducking)
                                    dead_hit = 1;
                            end
                            T_SHOOT: begin
                                if (slot_dist[idx] < H_CRASH)
                                    dead_hit = 1;
                            end
                            T_AMMO: begin
                                ammo_hit = 1;
                                slot_active[idx] <= 0;
                            end
                            default: ;
                        endcase
                    end
                end
                player_dead       <= dead_hit;
                ammo_pickup_pulse <= ammo_hit;

                for (idx = 0; idx < 8; idx = idx + 1) begin
                    if (slot_active[idx] && slot_dist[idx] == 0 && slot_type[idx] != T_AMMO)
                        slot_active[idx] <= 0;
                end

                if (spawn_cd != 0)
                    spawn_cd <= spawn_cd - 1;
                else begin
                    spawn_done = 0;
                    // Easiest presets: skip ~50% of spawn opportunities
                    if ((obs_difficulty <= 3'd1) && !lfsr[15])
                        spawn_cd <= 6'd8;
                    else begin
                        for (jdx = 0; jdx < 8; jdx = jdx + 1) begin
                            if (!slot_active[jdx] && !spawn_done) begin
                                slot_active[jdx] <= 1;
                                case (lfsr[2:0])
                                    3'd0, 3'd3, 3'd6: slot_lane[jdx] <= 2'd0;
                                    3'd1, 3'd4, 3'd7: slot_lane[jdx] <= 2'd1;
                                    default:          slot_lane[jdx] <= 2'd2;
                                endcase
                                case (lfsr[5:3])
                                    3'd0, 3'd1: slot_type[jdx] <= T_LOW;
                                    3'd2, 3'd3: slot_type[jdx] <= T_HIGH;
                                    3'd4, 3'd5: slot_type[jdx] <= T_SHOOT;
                                    default:    slot_type[jdx] <= T_AMMO;
                                endcase
                                if (obs_difficulty >= 3'd5)
                                    slot_dist[jdx] <= 9'd300
                                                    + {6'b0, lfsr[8:6]} * 9'd12;
                                else if (obs_difficulty >= 3'd3)
                                    slot_dist[jdx] <= 9'd360
                                                    + {6'b0, lfsr[8:6]} * 9'd11;
                                else
                                    slot_dist[jdx] <= 9'd400
                                                    + {6'b0, lfsr[8:6]} * 9'd10;
                                spawn_cd <= spawn_cd_base + {3'b0, lfsr[11:9]};
                                spawn_done = 1;
                            end
                        end
                    end
                end
            end
        end
    end

    assign obs_act = slot_active;
    assign obs_lane_vec = { slot_lane[7], slot_lane[6], slot_lane[5], slot_lane[4],
                            slot_lane[3], slot_lane[2], slot_lane[1], slot_lane[0] };
    assign obs_type_vec = { slot_type[7], slot_type[6], slot_type[5], slot_type[4],
                            slot_type[3], slot_type[2], slot_type[1], slot_type[0] };
    assign obs_dist_vec = { slot_dist[7], slot_dist[6], slot_dist[5], slot_dist[4],
                            slot_dist[3], slot_dist[2], slot_dist[1], slot_dist[0] };

endmodule
