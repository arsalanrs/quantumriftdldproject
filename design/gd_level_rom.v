// Tile lookup: world pixel (world_x, world_y) -> 4-bit type (short hand-authored level)
// ============================================================

module gd_level_rom (
    input  wire [15:0] world_x_px,
    input  wire [9:0]  world_y_px,

    output reg  [3:0]  tile_type
);

    wire [9:0] wx = world_x_px[9:0];
    wire [5:0] tx = world_x_px[10:5];
    wire [4:0] ty = world_y_px[9:5];

    always @(*) begin
        tile_type = 4'd0;
        // Floating platform rows 10-11
        if (ty == 5'd10 || ty == 5'd11) begin
            if (tx >= 6'd12 && tx <= 6'd18)
                tile_type = 4'd1;
            if (tx >= 6'd28 && tx <= 6'd34)
                tile_type = 4'd1;
        end
        // Ground band row 13-14
        if (ty >= 5'd13) begin
            case (tx)
                6'd8: tile_type = 4'd2;
                6'd9: tile_type = 4'd2;
                6'd22: tile_type = 4'd4;
                6'd35: tile_type = 4'd6;
                6'd42: tile_type = 4'd7;
                6'd50: tile_type = 4'd9;
                6'd58: tile_type = 4'd10;
                6'd70: tile_type = 4'd8;
                default: begin
                    if (tx < 6'd80)
                        tile_type = 4'd1;
                    else
                        tile_type = 4'd0;
                end
            endcase
        end
        // Ceiling spikes in quantum (draw-only hint; collision uses row 3)
        if (ty == 5'd3 || ty == 5'd4) begin
            if (tx >= 6'd40 && tx <= 6'd42)
                tile_type = 4'd3;
        end
    end

endmodule
