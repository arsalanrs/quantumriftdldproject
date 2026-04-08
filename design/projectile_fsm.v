// ============================================================
// projectile_fsm.v — IR hold = sustained fire, limited ammo,
// single projectile slot along z toward obstacles.
// ============================================================

module projectile_fsm (
    input  wire        clk,
    input  wire        rst,
    input  wire        game_en,
    input  wire        vsync_tick,

    input  wire        ir_active,
    input  wire [1:0]  player_lane,
    input  wire        ammo_pickup_pulse,

    output reg  [7:0]  ammo,
    output reg         proj_active,
    output reg  [1:0]  proj_lane,
    output reg  [8:0]  proj_z,

    output reg  [7:0]  shot_count,
    output wire        shot_active
);

    localparam START_AMMO    = 8'd24;
    localparam AMMO_CAP      = 8'd99;
    localparam FIRE_COOLDOWN = 4'd3;
    localparam PROJ_STEP     = 9'd14;
    localparam PROJ_MAX      = 9'd420;
    localparam ACTIVE_LED    = 6'd8;

    reg [3:0] fire_cd = 0;
    reg [5:0] pulse_led = 0;

    assign shot_active = (pulse_led != 0);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ammo        <= START_AMMO;
            proj_active <= 0;
            proj_lane   <= 0;
            proj_z      <= 0;
            shot_count  <= 0;
            pulse_led   <= 0;
            fire_cd     <= 0;
        end else begin

            if (ammo_pickup_pulse && ammo < AMMO_CAP)
                ammo <= ammo + 8'd1;

            if (!game_en) begin
                proj_active <= 0;
                fire_cd     <= 0;
                pulse_led   <= 0;
            end else if (vsync_tick) begin

                if (fire_cd != 0)
                    fire_cd <= fire_cd - 1;

                if (proj_active) begin
                    if (proj_z < PROJ_MAX)
                        proj_z <= proj_z + PROJ_STEP;
                    else
                        proj_active <= 0;
                    if (pulse_led != 0)
                        pulse_led <= pulse_led - 1;
                end else if (ir_active && (ammo > 0) && (fire_cd == 0)) begin
                    proj_active <= 1;
                    proj_lane   <= player_lane;
                    proj_z      <= 9'd40;
                    ammo        <= ammo - 8'd1;
                    fire_cd     <= FIRE_COOLDOWN;
                    if (shot_count != 8'hFF)
                        shot_count <= shot_count + 8'd1;
                    pulse_led   <= ACTIVE_LED;
                end else if (pulse_led != 0)
                    pulse_led <= pulse_led - 1;
            end
        end
    end

endmodule
