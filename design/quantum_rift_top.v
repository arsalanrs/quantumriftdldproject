// ============================================================
// quantum_rift_top.v — Geometry Dash style + quantum portals + IR
// sw[15]=rst, btnC=start, sw[0]=force death demo
// sw[3]=IR polarity; sw[8]=1: force normal world (quantum_mode=0); sw[9]=1: force quantum (overrides)
// sw[10]=1: dimension_timer drives quantum; sw[10]=0: portal tiles — both ignored if sw[8]|sw[9]
// sw[11]=0: LED bar (quantum countdown); sw[11]=1: human-readable LED map (below)
// sw[14:12]: 7-seg debug view (3-bit value 0–7; not “one switch”—use SW14,13,12)
// JB stick: tap/move UP = jump/thrust (active-low microswitch to jb_u_n)
//
// Human LED map (sw[11]=1): led[0]=play_mode[0] led[1]=play_mode[1] led[2]=quantum_mode
//   led[3]=enemy_active led[4]=ir_active led[5]=game_en led[6]=proj_active
//   led[7]=show_dead led[15]=shot_active led[14:8]=0 (always off)
//   Many LEDs on during PLAY is normal; led[4] off if IR not triggered; led[7] on = death screen.
// ============================================================

module quantum_rift_top (
    input  wire        clk,

    input  wire        btnC,
    input  wire        btnU,
    input  wire        btnL,
    input  wire        btnR,
    input  wire        btnD,

    input  wire [15:0] sw,

    input  wire        ja_ir,

    input  wire        jb_u_n,
    input  wire        jb_d_n,
    input  wire        jb_l_n,
    input  wire        jb_r_n,

    output wire        jc_buzzer,

    output wire [15:0] led,
    output wire  [6:0] seg,
    output wire  [3:0] an,

    output wire        vga_hs,
    output wire        vga_vs,
    output wire  [3:0] vga_r,
    output wire  [3:0] vga_g,
    output wire  [3:0] vga_b
);

    reg sw_r  = 0;
    reg sw_rr = 0;
    always @(posedge clk) begin
        sw_r  <= sw[15];
        sw_rr <= sw_r;
    end
    wire rst = sw_rr;

    wire [9:0]  joy_x, joy_y;

    wire        btn_start_clean;

    wire        move_left, move_right, move_up, move_down, jump;
    wire [2:0]  move_speed;

    wire        quantum_timer;
    wire        flash_dim;
    wire        dim_flip_pulse;
    wire [9:0]  frames_left;
    wire [4:0]  leds_lit;

    wire        quantum_portal;
    wire [1:0]  play_mode_portal;
    wire        portal_pulse;

    wire        quantum_mode = sw[9] ? 1'b1
                          : (sw[8] ? 1'b0 : (sw[10] ? quantum_timer : quantum_portal));
    wire [1:0]  play_mode    = play_mode_portal;

    wire        game_en;
    wire        show_title, show_dead, show_win;
    wire [1:0]  current_level;

    wire        ir_active;
    wire        shoot_pulse_unused;

    wire [7:0]  shot_count;
    wire        shot_active;

    wire [7:0]  ammo;
    wire        proj_active;
    wire [9:0]  proj_x;
    wire [9:0]  proj_y;

    wire        enemy_active;
    wire [9:0]  enemy_x;
    wire [9:0]  enemy_y;

    wire [15:0] world_offset;
    wire        vsync_tick;

    wire [9:0]  player_y;
    wire        player_jumping_unused;

    wire [3:0]  tile_feet;
    wire [3:0]  tile_head;
    wire [3:0]  tile_mid;

    wire        grounded;
    wire        ceiling_hit;
    wire        tile_kill;
    wire        at_goal;

    wire        timer_freeze = 1'b0;
    wire        game_en_timer = game_en & sw[10];

    reg         game_en_d = 0;
    always @(posedge clk or posedge rst) begin
        if (rst)
            game_en_d <= 0;
        else
            game_en_d <= game_en;
    end
    wire level_arm = game_en && !game_en_d;

    reg [3:0] portal_flash_cnt = 0;
    always @(posedge clk or posedge rst) begin
        if (rst)
            portal_flash_cnt <= 0;
        else if (portal_pulse && !sw[10])
            portal_flash_cnt <= 4'd6;
        else if (vsync_tick && (portal_flash_cnt != 0))
            portal_flash_cnt <= portal_flash_cnt - 1;
    end

    wire flash_active = sw[10] ? flash_dim : (portal_flash_cnt != 0);

    wire combat_hit = proj_active && enemy_active
        && (proj_x + 10'd10 >= enemy_x)
        && (proj_x < enemy_x + 10'd22)
        && (proj_y + 10'd6 >= enemy_y)
        && (proj_y < enemy_y + 10'd24);

    localparam PL_X = 10'd92;
    localparam PL_W = 10'd16;

    wire enemy_touch = enemy_active
        && (enemy_x < PL_X + PL_W)
        && (enemy_x + 10'd22 > PL_X)
        && (player_y + 10'd16 > enemy_y)
        && (player_y < enemy_y + 10'd24);

    wire player_dead = tile_kill | enemy_touch | (sw[0] & game_en);
    wire level_complete = at_goal || (world_offset >= 16'd5500);

    reg [3:0] tile_feet_prev = 0;
    reg       ammo_pickup_pulse = 0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            tile_feet_prev     <= 0;
            ammo_pickup_pulse  <= 0;
        end else begin
            ammo_pickup_pulse <= 0;
            if (vsync_tick && game_en) begin
                if (tile_feet == 4'd10 && tile_feet_prev != 4'd10)
                    ammo_pickup_pulse <= 1;
                tile_feet_prev <= tile_feet;
            end
        end
    end

    wire [15:0] wx_p = world_offset + 16'd100;

    gd_level_rom r_feet (.world_x_px(wx_p), .world_y_px(player_y + 10'd14), .tile_type(tile_feet));
    gd_level_rom r_head (.world_x_px(wx_p), .world_y_px(player_y + 10'd2),  .tile_type(tile_head));
    gd_level_rom r_mid  (.world_x_px(wx_p), .world_y_px(player_y + 10'd8),  .tile_type(tile_mid));

    gd_collision u_col (
        .world_offset (world_offset),
        .player_y     (player_y),
        .tile_feet    (tile_feet),
        .tile_head    (tile_head),
        .tile_mid     (tile_mid),
        .grounded     (grounded),
        .ceiling_hit  (ceiling_hit),
        .tile_kill    (tile_kill),
        .at_goal      (at_goal)
    );

    gd_world_scroller u_scroll (
        .clk           (clk),
        .rst           (rst),
        .game_en       (game_en),
        .vsync_tick    (vsync_tick),
        .level_arm     (level_arm),
        .world_offset  (world_offset)
    );

    gd_portal_sync u_portal (
        .clk            (clk),
        .rst            (rst),
        .game_en        (game_en),
        .vsync_tick     (vsync_tick),
        .level_arm      (level_arm),
        .world_offset   (world_offset),
        .quantum_portal (quantum_portal),
        .play_mode_reg  (play_mode_portal),
        .portal_pulse   (portal_pulse)
    );

    wire move_action = move_up | jump;

    gd_physics u_phys (
        .clk            (clk),
        .rst            (rst),
        .game_en        (game_en),
        .vsync_tick     (vsync_tick),
        .level_arm      (level_arm),
        .quantum_mode   (quantum_mode),
        .play_mode      (play_mode),
        .move_up        (move_action),
        .grounded       (grounded),
        .ceiling_hit    (ceiling_hit),
        .tile_feet      (tile_feet),
        .player_y       (player_y),
        .player_jumping (player_jumping_unused)
    );

    gd_enemy u_enemy (
        .clk           (clk),
        .rst           (rst),
        .game_en       (game_en),
        .vsync_tick    (vsync_tick),
        .level_arm     (level_arm),
        .quantum_mode  (quantum_mode),
        .world_offset  (world_offset),
        .combat_hit    (combat_hit),
        .enemy_active  (enemy_active),
        .enemy_x       (enemy_x),
        .enemy_y       (enemy_y)
    );

    projectile_gd u_proj (
        .clk               (clk),
        .rst               (rst),
        .game_en           (game_en),
        .vsync_tick        (vsync_tick),
        .ir_active         (ir_active),
        .ammo_pickup_pulse (ammo_pickup_pulse),
        .combat_hit        (combat_hit),
        .player_y          (player_y),
        .proj_active       (proj_active),
        .proj_x            (proj_x),
        .proj_y            (proj_y),
        .ammo              (ammo),
        .shot_count        (shot_count),
        .shot_active       (shot_active)
    );

    vga_runner u_vga (
        .clk            (clk),
        .rst            (rst),
        .quantum_mode   (quantum_mode),
        .flash_active   (flash_active),
        .game_en        (game_en),
        .play_mode      (play_mode),
        .world_offset   (world_offset),
        .player_y       (player_y),
        .proj_active    (proj_active),
        .proj_x         (proj_x),
        .proj_y         (proj_y),
        .enemy_active   (enemy_active),
        .enemy_x        (enemy_x),
        .enemy_y        (enemy_y),
        .ammo           (ammo),
        .shot_count     (shot_count),
        .vga_hs         (vga_hs),
        .vga_vs         (vga_vs),
        .vga_r          (vga_r),
        .vga_g          (vga_g),
        .vga_b          (vga_b),
        .frame_tick     (vsync_tick)
    );

    reg [20:0] buzz_cnt = 0;
    always @(posedge clk or posedge rst) begin
        if (rst)
            buzz_cnt <= 0;
        else if (dim_flip_pulse || portal_pulse)
`ifdef SIMULATION
            buzz_cnt <= 21'd400;
`else
            buzz_cnt <= 21'd2_000_000;
`endif
        else if (buzz_cnt != 0)
            buzz_cnt <= buzz_cnt - 1;
    end
    assign jc_buzzer = buzz_cnt != 0;

    digital_arcade_joystick u_joy_dig (
        .clk        (clk),
        .l_n_raw    (jb_l_n),
        .r_n_raw    (jb_r_n),
        .u_n_raw    (jb_u_n),
        .d_n_raw    (jb_d_n),
        .move_left  (move_left),
        .move_right (move_right),
        .move_up    (move_up),
        .move_down  (move_down),
        .jump       (jump),
        .move_speed (move_speed),
        .joy_x      (joy_x),
        .joy_y      (joy_y)
    );

    debounce u_dbnc_start (
        .clk       (clk),
        .btn_raw   (btnC),
        .btn_clean (btn_start_clean)
    );

    ir_sensor u_ir (
        .clk         (clk),
        .rst         (rst),
        .ir_raw      (ja_ir),
        .active_low  (~sw[3]),
        .shoot_pulse (shoot_pulse_unused),
        .ir_active   (ir_active)
    );

    mode_controller u_mode (
        .clk            (clk),
        .rst            (rst),
        .btn_start      (btn_start_clean),
        .player_dead    (player_dead),
        .level_complete (level_complete),
        .vsync_tick     (vsync_tick),
        .game_en        (game_en),
        .show_title     (show_title),
        .show_dead      (show_dead),
        .show_win       (show_win),
        .current_level  (current_level)
    );

    dimension_timer u_dim_time (
        .clk            (clk),
        .rst            (rst),
        .game_en        (game_en_timer),
        .vsync_tick     (vsync_tick),
        .timer_freeze   (timer_freeze),
        .period_sel     (sw[2:0]),
        .quantum_mode   (quantum_timer),
        .flash_active   (flash_dim),
        .dim_flip_pulse (dim_flip_pulse),
        .frames_left    (frames_left),
        .leds_lit       (leds_lit)
    );

    wire [15:0] led_bar;
    led_countdown u_led (
        .clk          (clk),
        .leds_lit     (leds_lit),
        .quantum_mode (quantum_mode),
        .flash_active (flash_active),
        .shot_active  (shot_active),
        .led          (led_bar)
    );

    wire [15:0] led_human;
    assign led_human[0]  = play_mode[0];
    assign led_human[1]  = play_mode[1];
    assign led_human[2]  = quantum_mode;
    assign led_human[3]  = enemy_active;
    assign led_human[4]  = ir_active;
    assign led_human[5]  = game_en;
    assign led_human[6]  = proj_active;
    assign led_human[7]  = show_dead;
    assign led_human[14:8] = 7'b0;
    assign led_human[15] = shot_active;

    assign led = sw[11] ? led_human : led_bar;

    wire [3:0] mode_digit = show_title ? 4'd0
                          : show_dead  ? 4'd2
                          : show_win   ? 4'd3
                                       : 4'd1;

    wire [2:0] dbg_view = sw[14:12];

    wire [7:0] shot_c  = (shot_count > 8'd99) ? 8'd99 : shot_count;
    wire [7:0] ammo_c  = (ammo       > 8'd99) ? 8'd99 : ammo;

    reg [3:0] d0, d1, d2, d3;
    always @(*) begin
        case (dbg_view)
            3'd1: begin
                d0 = {2'b0, play_mode};
                d1 = ammo[3:0];
                d2 = ammo[7:4];
                d3 = {2'b0, quantum_mode, proj_active};
            end
            3'd2: begin
                d0 = world_offset[3:0];
                d1 = world_offset[7:4];
                d2 = world_offset[11:8];
                d3 = world_offset[15:12];
            end
            3'd3: begin
                d0 = frames_left[3:0];
                d1 = frames_left[7:4];
                d2 = {2'b0, frames_left[9:8]};
                d3 = {1'b0, quantum_mode, flash_active, leds_lit[4]};
            end
            3'd4: begin
                d0 = joy_x[3:0];
                d1 = joy_x[7:4];
                d2 = {2'b0, joy_x[9:8]};
                d3 = 4'h0;
            end
            3'd5: begin
                d0 = joy_y[3:0];
                d1 = joy_y[7:4];
                d2 = {2'b0, joy_y[9:8]};
                d3 = {3'b0, ir_active};
            end
            3'd6: begin
                d3 = mode_digit;
                d2 = shot_c / 4'd10;
                d1 = shot_c % 4'd10;
                d0 = {2'b0, play_mode};
            end
            3'd7: begin
                d3 = mode_digit;
                d2 = ammo_c / 4'd10;
                d1 = ammo_c % 4'd10;
                d0 = {2'b0, play_mode};
            end
            default: begin
                d0 = mode_digit;
                d1 = {2'b0, current_level};
                d2 = shot_count[3:0];
                d3 = shot_count[7:4];
            end
        endcase
    end

    seg_scanner u_seg (
        .clk   (clk),
        .rst   (rst),
        .digit0(d0),
        .digit1(d1),
        .digit2(d2),
        .digit3(d3),
        .seg   (seg),
        .an    (an)
    );

endmodule
