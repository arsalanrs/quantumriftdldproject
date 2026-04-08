// Simple chase enemy: spawns at column with ENEMY tile; moves left; Y by quantum_mode
// ============================================================

module gd_enemy (
    input  wire        clk,
    input  wire        rst,

    input  wire        game_en,
    input  wire        vsync_tick,
    input  wire        level_arm,

    input  wire        quantum_mode,
    input  wire [15:0] world_offset,

    input  wire        combat_hit,

    output reg         enemy_active,
    output reg  [9:0]  enemy_x,
    output reg  [9:0]  enemy_y
);

    wire [15:0] wx = world_offset + 16'd100;
    wire [3:0]  t_g;
    reg  [3:0]  prev_spawn_tile;

    gd_level_rom u_es (
        .world_x_px (wx),
        .world_y_px (10'd430),
        .tile_type  (t_g)
    );

    localparam E_SPEED = 4'd6;
    localparam EY_F    = 10'd392;
    localparam EY_Q    = 10'd56;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            enemy_active    <= 1'b0;
            enemy_x         <= 10'd640;
            enemy_y         <= EY_F;
            prev_spawn_tile <= 4'hF;
        end else if (!game_en || level_arm) begin
            enemy_active    <= 1'b0;
            enemy_x         <= 10'd640;
            prev_spawn_tile <= 4'hF;
        end else if (vsync_tick) begin
            if (combat_hit) begin
                enemy_active <= 1'b0;
                enemy_x      <= 10'd640;
            end else if (enemy_active) begin
                if (enemy_x > E_SPEED)
                    enemy_x <= enemy_x - E_SPEED;
                else
                    enemy_active <= 1'b0;
            end else if (t_g == 4'd9 && prev_spawn_tile != 4'd9) begin
                enemy_active <= 1'b1;
                enemy_x      <= 10'd620;
                enemy_y      <= quantum_mode ? EY_Q : EY_F;
            end
            prev_spawn_tile <= t_g;
        end
    end

endmodule
