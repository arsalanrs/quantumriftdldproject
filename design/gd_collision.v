// Vertical collision + goal + lethal for fixed-X player (world scroll)
// ============================================================

module gd_collision (
    input  wire [15:0] world_offset,
    input  wire [9:0]  player_y,

    input  wire [3:0]  tile_feet,
    input  wire [3:0]  tile_head,
    input  wire [3:0]  tile_mid,

    output wire        grounded,
    output wire        ceiling_hit,
    output wire        tile_kill,
    output wire        at_goal
);

    localparam FLOOR_DEF = 10'd424;

    wire [9:0] feet = player_y + 10'd16;
    wire [9:0] head = player_y;
    wire [4:0] ty_f = feet[9:5];
    wire [9:0] solid_top = {ty_f, 5'b0};

    wire on_solid_tile = (tile_feet == 4'd1);
    assign grounded = on_solid_tile
                    ? ((feet >= solid_top) && (feet < solid_top + 10'd14))
                    : ((feet >= FLOOR_DEF) && (feet < FLOOR_DEF + 10'd12)
                       && (tile_feet != 4'd2) && (tile_feet != 4'd8));

    assign ceiling_hit = (head <= 10'd52)
                       || (tile_head == 4'd1)
                       || (tile_head == 4'd3);

    assign tile_kill = (tile_feet == 4'd2)
                    || (tile_head == 4'd3)
                    || (tile_mid == 4'd2)
                    || (feet > 10'd470);

    assign at_goal = (tile_feet == 4'd8) || (tile_mid == 4'd8) || (tile_head == 4'd8);

endmodule
