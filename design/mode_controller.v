// ============================================================
// mode_controller.v
// FSM 1 — Quantum Rift Game Mode Controller
//
// States:
//   TITLE    — title screen, waiting for start
//   PLAY     — game running
//   DEAD     — player died, death animation
//   WIN      — level complete
// ============================================================

module mode_controller (
    input  wire        clk,
    input  wire        rst,

    // Triggers
    input  wire        btn_start,     // debounced center button
    input  wire        player_dead,   // from physics engine
    input  wire        level_complete,// from collision (reached goal tile)

    // Timing
    input  wire        vsync_tick,

    // Outputs
    output reg         game_en,       // enables physics + dimension FSM
    output reg         show_title,
    output reg         show_dead,
    output reg         show_win,
    output reg  [1:0]  current_level  // 0,1,2
);

localparam S_TITLE = 2'd0,
           S_PLAY  = 2'd1,
           S_DEAD  = 2'd2,
           S_WIN   = 2'd3;

reg [1:0] state = S_TITLE;

// Death animation counter (hold DEAD screen for 2 seconds = 120 frames)
reg [7:0] dead_cnt = 0;
// Win screen counter
reg [7:0] win_cnt  = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state         <= S_TITLE;
        game_en       <= 0;
        show_title    <= 1;
        show_dead     <= 0;
        show_win      <= 0;
        current_level <= 0;
        dead_cnt      <= 0;
        win_cnt       <= 0;
    end else begin

        case (state)

            S_TITLE: begin
                game_en    <= 0;
                show_title <= 1;
                show_dead  <= 0;
                show_win   <= 0;
                // Any button press starts the game
                if (btn_start) begin
                    current_level <= 0;
                    state         <= S_PLAY;
                end
            end

            S_PLAY: begin
                game_en    <= 1;
                show_title <= 0;
                show_dead  <= 0;
                show_win   <= 0;

                if (player_dead) begin
                    game_en  <= 0;
                    dead_cnt <= 0;
                    state    <= S_DEAD;
                end else if (level_complete) begin
                    game_en <= 0;
                    win_cnt <= 0;
                    if (current_level == 2'd2)
                        state <= S_WIN;    // finished all levels
                    else begin
                        current_level <= current_level + 1;
                        state <= S_WIN;    // show win briefly then next level
                    end
                end
            end

            S_DEAD: begin
                game_en   <= 0;
                show_dead <= 1;
                if (vsync_tick) begin
                    if (dead_cnt == 8'd119) begin  // 2 seconds at 60Hz
                        // Return to start of current level
                        state    <= S_PLAY;
                        show_dead<= 0;
                    end else
                        dead_cnt <= dead_cnt + 1;
                end
            end

            S_WIN: begin
                game_en  <= 0;
                show_win <= 1;
                if (vsync_tick) begin
                    if (win_cnt == 8'd179) begin  // 3 seconds
                        show_win <= 0;
                        if (current_level == 2'd2)
                            state <= S_TITLE;      // back to title after all levels
                        else
                            state <= S_PLAY;       // load next level
                    end else
                        win_cnt <= win_cnt + 1;
                end
            end

        endcase
    end
end

endmodule
