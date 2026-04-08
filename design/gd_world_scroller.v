// world_offset += SCROLL_SPEED each vsync while game_en; reset on rst or level_arm
// ============================================================

module gd_world_scroller (
    input  wire        clk,
    input  wire        rst,

    input  wire        game_en,
    input  wire        vsync_tick,
    input  wire        level_arm,

    output reg  [15:0] world_offset
);

    always @(posedge clk or posedge rst) begin
        if (rst || level_arm)
            world_offset <= 16'd0;
        else if (game_en && vsync_tick) begin
            if (world_offset < 16'd6000)
                world_offset <= world_offset + 16'd2;
        end
    end

endmodule
