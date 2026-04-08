// Detect portal tiles at player column; toggle quantum / play_mode on entry edge
// ============================================================

module gd_portal_sync (
    input  wire        clk,
    input  wire        rst,

    input  wire        game_en,
    input  wire        vsync_tick,
    input  wire        level_arm,

    input  wire [15:0] world_offset,

    output reg         quantum_portal,
    output reg  [1:0]  play_mode_reg,
    output reg         portal_pulse
);

    wire [15:0] wx = world_offset + 16'd100;
    wire [3:0]  t_ground;
    reg  [3:0]  prev_t;

    gd_level_rom u_probe (
        .world_x_px (wx),
        .world_y_px (10'd430),
        .tile_type  (t_ground)
    );

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            quantum_portal <= 1'b0;
            play_mode_reg  <= 2'd0;
            prev_t         <= 4'hF;
            portal_pulse   <= 1'b0;
        end else begin
            portal_pulse <= 1'b0;
            if (!game_en || level_arm) begin
                quantum_portal <= 1'b0;
                play_mode_reg  <= 2'd0;
                prev_t         <= 4'hF;
            end else if (vsync_tick) begin
                if (t_ground == 4'd4 && prev_t != 4'd4) begin
                    quantum_portal <= ~quantum_portal;
                    portal_pulse   <= 1'b1;
                end
                if (t_ground == 4'd5 && prev_t != 4'd5)
                    play_mode_reg <= 2'd0;
                if (t_ground == 4'd6 && prev_t != 4'd6)
                    play_mode_reg <= 2'd1;
                if (t_ground == 4'd7 && prev_t != 4'd7)
                    play_mode_reg <= 2'd2;
                prev_t <= t_ground;
            end
        end
    end

endmodule
