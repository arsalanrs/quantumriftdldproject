// Horizontal IR projectile toward enemy (Geometry Dash style)
// ============================================================

module projectile_gd (
    input  wire        clk,
    input  wire        rst,
    input  wire        game_en,
    input  wire        vsync_tick,

    input  wire        ir_active,
    input  wire        ammo_pickup_pulse,

    input  wire        combat_hit,

    input  wire [9:0]  player_y,

    output reg         proj_active,
    output reg  [9:0]  proj_x,
    output reg  [9:0]  proj_y,

    output reg  [7:0]  ammo,
    output reg  [7:0]  shot_count,
    output wire        shot_active
);

    localparam START_AMMO    = 8'd24;
    localparam AMMO_CAP      = 8'd99;
    localparam FIRE_COOLDOWN = 4'd4;
    localparam PROJ_STEP     = 4'd14;
    localparam PW            = 4'd10;
    localparam PH            = 4'd6;

    reg [3:0] fire_cd = 0;
    reg [5:0] pulse_led = 0;

    assign shot_active = (pulse_led != 0);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ammo            <= START_AMMO;
            proj_active     <= 1'b0;
            proj_x          <= 0;
            proj_y          <= 0;
            shot_count      <= 0;
            pulse_led       <= 0;
            fire_cd         <= 0;
        end else begin

            if (ammo_pickup_pulse && ammo < AMMO_CAP)
                ammo <= ammo + 8'd1;

            if (!game_en) begin
                proj_active <= 1'b0;
                fire_cd     <= 0;
                pulse_led   <= 0;
            end else if (vsync_tick) begin

                if (fire_cd != 0)
                    fire_cd <= fire_cd - 1;

                if (proj_active) begin
                    if (combat_hit) begin
                        proj_active <= 1'b0;
                    end else if (proj_x < 10'd630)
                        proj_x <= proj_x + PROJ_STEP;
                    else
                        proj_active <= 1'b0;
                    if (pulse_led != 0)
                        pulse_led <= pulse_led - 1;
                end else if (ir_active && (ammo > 0) && (fire_cd == 0)) begin
                    proj_active <= 1'b1;
                    proj_x      <= 10'd108;
                    proj_y      <= player_y + 10'd5;
                    ammo        <= ammo - 8'd1;
                    fire_cd     <= FIRE_COOLDOWN;
                    if (shot_count != 8'hFF)
                        shot_count <= shot_count + 8'd1;
                    pulse_led   <= 6'd10;
                end else if (pulse_led != 0)
                    pulse_led <= pulse_led - 1;
            end
        end
    end

endmodule
