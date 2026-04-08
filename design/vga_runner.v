// ============================================================
// vga_runner.v — Geometry Dash style: scroll + tiles + HUD
// ============================================================

module vga_runner (
    input  wire        clk,
    input  wire        rst,

    input  wire        quantum_mode,
    input  wire        flash_active,

    input  wire        game_en,
    input  wire [1:0]  play_mode,

    input  wire [15:0] world_offset,
    input  wire [9:0]  player_y,

    input  wire        proj_active,
    input  wire [9:0]  proj_x,
    input  wire [9:0]  proj_y,

    input  wire        enemy_active,
    input  wire [9:0]  enemy_x,
    input  wire [9:0]  enemy_y,

    input  wire [7:0]  ammo,
    input  wire [7:0]  shot_count,

    output reg         vga_hs,
    output reg         vga_vs,
    output reg  [3:0]  vga_r,
    output reg  [3:0]  vga_g,
    output reg  [3:0]  vga_b,

    output reg         frame_tick
);

    localparam H_TOTAL = 10'd800;
    localparam V_TOTAL = 10'd525;
    localparam H_VIS   = 10'd640;
    localparam V_VIS   = 10'd480;

    localparam PL_X = 10'd92;
    localparam PL_W = 10'd16;
    localparam PL_H = 10'd16;

`ifdef SIMULATION
    wire       px_tick = 1'b1;
`else
    reg [1:0]  px_div = 0;
    wire       px_tick = (px_div == 2'd3);
`endif

    reg [9:0]  hc = 0;
    reg [9:0]  vc = 0;

    wire [9:0] h_next = (hc == H_TOTAL - 1) ? 10'd0 : (hc + 10'd1);
    wire [9:0] v_next = (hc == H_TOTAL - 1)
                      ? ((vc == V_TOTAL - 1) ? 10'd0 : (vc + 10'd1))
                      : vc;

    wire in_hs = (hc >= (H_VIS + 10'd16)) && (hc < (H_VIS + 10'd16 + 10'd96));
    wire in_vs = (vc >= (V_VIS + 10'd10)) && (vc < (V_VIS + 10'd10 + 10'd2));

    wire de = (hc < H_VIS) && (vc < V_VIS);

    wire [9:0] px = hc;
    wire [9:0] py = vc;

    wire       end_frame = px_tick && (hc == H_TOTAL - 1) && (vc == V_TOTAL - 1);

    reg [9:0]  parallax_far  = 0;
    reg [9:0]  parallax_mid  = 0;
    reg [9:0]  parallax_near = 0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            parallax_far  <= 0;
            parallax_mid  <= 0;
            parallax_near <= 0;
        end else if (end_frame) begin
            parallax_far  <= parallax_far  + 10'd1;
            parallax_mid  <= parallax_mid  + 10'd2;
            parallax_near <= parallax_near + (10'd2 + world_offset[2:0]);
        end
    end

    wire [15:0] world_x_px = world_offset + {6'b0, px};
    wire [3:0]  cur_tile;

    gd_level_rom u_vis_tile (
        .world_x_px (world_x_px),
        .world_y_px (py),
        .tile_type  (cur_tile)
    );

    wire [4:0]  tlx = world_x_px[4:0];
    wire [4:0]  tly = py[4:0];

    wire in_player = de && (px >= PL_X) && (px < PL_X + PL_W)
                   && (py >= player_y) && (py < player_y + PL_H);

    wire in_proj = de && proj_active
                && (px >= proj_x) && (px < proj_x + 10'd10)
                && (py >= proj_y) && (py < proj_y + 10'd6);

    wire in_enemy = de && enemy_active
                 && (px >= enemy_x) && (px < enemy_x + 10'd22)
                 && (py >= enemy_y) && (py < enemy_y + 10'd24);

    function [4:0] digit_row;
        input [3:0] d;
        input [2:0] r;
        begin
            case (d)
                4'd0: case (r)
                    3'd0: digit_row = 5'b11111;
                    3'd1: digit_row = 5'b10001;
                    3'd2: digit_row = 5'b10001;
                    3'd3: digit_row = 5'b10001;
                    3'd4: digit_row = 5'b10001;
                    3'd5: digit_row = 5'b10001;
                    default: digit_row = 5'b11111;
                endcase
                4'd1: case (r)
                    3'd0: digit_row = 5'b01100;
                    3'd1: digit_row = 5'b11100;
                    default: digit_row = 5'b11110;
                endcase
                4'd2: case (r)
                    3'd0: digit_row = 5'b11111;
                    3'd1: digit_row = 5'b00001;
                    3'd3: digit_row = 5'b11111;
                    default: digit_row = 5'b11111;
                endcase
                4'd3: case (r)
                    3'd0: digit_row = 5'b11111;
                    3'd3: digit_row = 5'b01111;
                    default: digit_row = 5'b11111;
                endcase
                4'd4: case (r)
                    3'd3: digit_row = 5'b11111;
                    default: digit_row = 5'b00001;
                endcase
                4'd5: case (r)
                    3'd0: digit_row = 5'b11111;
                    3'd3: digit_row = 5'b11111;
                    default: digit_row = 5'b11111;
                endcase
                4'd6: case (r)
                    3'd0: digit_row = 5'b01111;
                    3'd3: digit_row = 5'b11111;
                    default: digit_row = 5'b01111;
                endcase
                4'd7: case (r)
                    3'd0: digit_row = 5'b11111;
                    default: digit_row = 5'b00100;
                endcase
                4'd8: case (r)
                    3'd0: digit_row = 5'b11111;
                    3'd3: digit_row = 5'b11111;
                    default: digit_row = 5'b11111;
                endcase
                default: digit_row = 5'b11110;
            endcase
        end
    endfunction

    function in_digit;
        input [9:0] x;
        input [9:0] y;
        input [9:0] ox;
        input [9:0] oy_in;
        input [3:0] digit;
        reg [4:0]   rowpat;
        reg [9:0]   dx;
        reg [9:0]   ydiff;
        reg [2:0]   rrow;
        begin
            if (y < oy_in || y >= oy_in + 10'd7 || x < ox || x >= ox + 10'd5)
                in_digit = 0;
            else begin
                ydiff  = y - oy_in;
                rrow   = ydiff[2:0];
                rowpat = digit_row(digit, rrow);
                dx     = x - ox;
                case (dx)
                    10'd0: in_digit = rowpat[4];
                    10'd1: in_digit = rowpat[3];
                    10'd2: in_digit = rowpat[2];
                    10'd3: in_digit = rowpat[1];
                    default: in_digit = rowpat[0];
                endcase
            end
        end
    endfunction

    wire [9:0] shot_c = (shot_count > 8'd199) ? 10'd199 : {2'b0, shot_count};
    wire [3:0] shot_0 = shot_c % 10;
    wire [3:0] shot_1 = (shot_c / 10) % 10;
    wire [3:0] shot_2 = shot_c / 100;

    wire [3:0] ammo_0 = ammo % 10;
    wire [3:0] ammo_1 = ammo / 10;

    wire hud_zone = de && (py < 10'd26);

    wire pix_score_h = in_digit(px, py, 10'd8,  10'd4, shot_2);
    wire pix_score_t = in_digit(px, py, 10'd16, 10'd4, shot_1);
    wire pix_score_o = in_digit(px, py, 10'd24, 10'd4, shot_0);

    wire pix_ammo_t = in_digit(px, py, 10'd552, 10'd4, ammo_1);
    wire pix_ammo_o = in_digit(px, py, 10'd560, 10'd4, ammo_0);

    wire pix_qdot = de && quantum_mode && (px >= 10'd304) && (px < 10'd312)
                  && (py >= 10'd4) && (py < 10'd12);

    wire pix_play_dot = de && game_en && (px >= 10'd292) && (px < 10'd296)
                      && (py >= 10'd14) && (py < 10'd18);

    reg [3:0] pr, pg, pb;
    reg [9:0] sx;

    wire [9:0] stripe_far  = px + parallax_far + world_offset[9:0];
    wire [9:0] stripe_mid  = px + parallax_mid;
    wire [9:0] stripe_near = px + parallax_near;

    wire [5:0] sp_up = {1'b0, tly} - 6'd8;
    wire spike_up_hit = (cur_tile == 4'd2) && (tly >= 5'd8)
        && (tlx >= sp_up[4:0]) && ((5'd31 - tlx) >= sp_up[4:0]);
    wire [5:0] sp_dn = 6'd24 - {1'b0, tly};
    wire spike_dn_hit = (cur_tile == 4'd3) && (tly <= 5'd24)
        && (tlx >= sp_dn[4:0]) && ((5'd31 - tlx) >= sp_dn[4:0]);

    always @(*) begin
        pr = 4'h0;
        pg = 4'h0;
        pb = 4'h0;
        if (flash_active) begin
            pr = 4'hF; pg = 4'hF; pb = 4'hF;
        end else if (!de) begin
            pr = 0; pg = 0; pb = 0;
        end else if (hud_zone) begin
            pr = 4'h1; pg = 4'h1; pb = 4'h4;
            pg = game_en ? 4'h2 : 4'h1;
            if (pix_score_h | pix_score_t | pix_score_o | pix_ammo_t | pix_ammo_o) begin
                pr = 4'hE; pg = 4'hE; pb = 4'hF;
            end
            if (pix_qdot) begin
                pr = 4'hF; pg = 4'h2; pb = 4'h2;
            end
            if (pix_play_dot) begin
                pr = 4'h2; pg = 4'hD; pb = 4'h2;
            end
            if (py >= 10'd18 && py < 10'd22) begin
                sx = (ammo > 8'd100) ? 10'd200 : (10'd200 * {2'b0, ammo}) / 10'd100;
                if (px >= 10'd400 && px < 10'd400 + sx) begin
                    pr = 4'hF; pg = 4'h8; pb = 4'h0;
                end
            end
            if (px >= 10'd520 && px < 10'd528 && py >= 10'd4 && py < 10'd12)
                case (play_mode)
                    2'd0: begin pr = 4'h2; pg = 4'hE; pb = 4'h2; end
                    2'd1: begin pr = 4'hE; pg = 4'hC; pb = 4'h2; end
                    default: begin pr = 4'h9; pg = 4'h4; pb = 4'hE; end
                endcase
        end else begin
            if (py > 10'd420) begin
                pr = quantum_mode ? 4'h6 : 4'h2;
                pg = quantum_mode ? 4'h2 : 4'h4;
                pb = quantum_mode ? 4'h2 : 4'h8;
                if (stripe_near[4] ^ stripe_near[8]) begin
                    pr = pr >> 1; pg = pg >> 1; pb = pb >> 1;
                end
            end else if (py < 10'd100) begin
                pr = quantum_mode ? 4'h5 : 4'h1;
                pg = quantum_mode ? 4'h2 : 4'h3;
                pb = quantum_mode ? 4'h3 : 4'h7;
                if (stripe_far[3] ^ stripe_far[7]) begin
                    pr = pr >> 1; pb = pb >> 1;
                end
            end else begin
                pr = quantum_mode ? 4'h4 : 4'h0;
                pg = quantum_mode ? 4'h1 : 4'h2;
                pb = quantum_mode ? 4'h2 : 4'h5;
                if (stripe_mid[2] ^ stripe_mid[6]) begin
                    pr = pr + 4'h1;
                end
            end

            if (cur_tile == 4'd1) begin
                if (tlx <= 5'd1 || tlx >= 5'd30 || tly <= 5'd1 || tly >= 5'd30) begin
                    pr = quantum_mode ? 4'hE : 4'h6;
                    pg = quantum_mode ? 4'h6 : 4'hD;
                    pb = quantum_mode ? 4'h2 : 4'hF;
                end else begin
                    pr = quantum_mode ? 4'h7 : 4'h2;
                    pg = quantum_mode ? 4'h3 : 4'h6;
                    pb = quantum_mode ? 4'h1 : 4'hA;
                end
            end else if (cur_tile == 4'd2 && spike_up_hit) begin
                pr = quantum_mode ? 4'hB : 4'hD;
                pg = quantum_mode ? 4'h2 : 4'h2;
                pb = quantum_mode ? 4'hE : 4'hF;
            end else if (cur_tile == 4'd3 && spike_dn_hit) begin
                pr = quantum_mode ? 4'hB : 4'hD;
                pg = quantum_mode ? 4'h2 : 4'h2;
                pb = quantum_mode ? 4'hE : 4'hF;
            end else if (cur_tile == 4'd4 || cur_tile == 4'd5
                       || cur_tile == 4'd6 || cur_tile == 4'd7) begin
                pr = 4'h8; pg = 4'hF; pb = 4'h4;
            end else if (cur_tile == 4'd8) begin
                pr = 4'h2; pg = 4'hF; pb = 4'h6;
            end else if (cur_tile == 4'd9) begin
                pr = 4'hF; pg = 4'h3; pb = 4'h3;
            end else if (cur_tile == 4'd10) begin
                pr = 4'h2; pg = 4'hE; pb = 4'h4;
            end

            if (py >= 10'd424 && py < 10'd428 && cur_tile == 4'd0 && px < 10'd600) begin
                pr = quantum_mode ? 4'h8 : 4'h4;
                pg = quantum_mode ? 4'h4 : 4'h8;
                pb = quantum_mode ? 4'h3 : 4'hC;
            end

            if (in_enemy) begin
                pr = 4'hC; pg = 4'h2; pb = 4'h2;
            end
            if (in_proj) begin
                pr = 4'hF; pg = 4'hE; pb = 4'h0;
            end
            if (in_player) begin
                case (play_mode)
                    2'd0: begin
                        pr = quantum_mode ? 4'hD : 4'hF;
                        pg = quantum_mode ? 4'h5 : 4'hF;
                        pb = quantum_mode ? 4'hB : 4'hF;
                    end
                    2'd1: begin
                        pr = quantum_mode ? 4'hE : 4'hF;
                        pg = quantum_mode ? 4'hA : 4'hD;
                        pb = quantum_mode ? 4'h2 : 4'h4;
                    end
                    default: begin
                        pr = quantum_mode ? 4'h9 : 4'hB;
                        pg = quantum_mode ? 4'h3 : 4'h6;
                        pb = quantum_mode ? 4'hD : 4'hF;
                    end
                endcase
            end
        end
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
`ifndef SIMULATION
            px_div     <= 0;
`endif
            hc         <= 0;
            vc         <= 0;
            vga_hs     <= 1;
            vga_vs     <= 1;
            vga_r      <= 0;
            vga_g      <= 0;
            vga_b      <= 0;
            frame_tick <= 0;
        end else begin
            frame_tick <= end_frame;
`ifndef SIMULATION
            px_div     <= px_tick ? 2'd0 : (px_div + 1);
`endif
            if (px_tick) begin
                hc <= h_next;
                vc <= v_next;
                vga_hs <= ~in_hs;
                vga_vs <= ~in_vs;
                vga_r  <= pr;
                vga_g  <= pg;
                vga_b  <= pb;
            end
        end
    end

endmodule
