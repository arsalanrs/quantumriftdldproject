// ============================================================
// dimension_timer.v — Automatic dimension flip (professor design)
// Counts down in frames at vsync_tick; LED bar mapping; flash + buzz.
// ============================================================

module dimension_timer (
    input  wire        clk,
    input  wire        rst,

    input  wire        game_en,
    input  wire        vsync_tick,
    input  wire        timer_freeze,  // stub 0 in top until shoot-freeze added

    input  wire [2:0]  period_sel,    // presets from switches

    output reg         quantum_mode,
    output reg         flash_active,
    output reg         dim_flip_pulse,

    output reg  [9:0]  frames_left,
    output wire [4:0]  leds_lit       // 0–16 for countdown bar
);

    localparam FLASH_FRAMES = 4'd4;

    localparam S_RUN   = 1'd0,
               S_FLASH = 1'd1;

    reg        state = S_RUN;
    reg [3:0]  flash_cnt = 0;
    reg [9:0]  period_frames = 10'd480;

    // Presets: 8s / 5s / 3s / 2s / 1s / fast @ 60 Hz
    always @(*) begin
        case (period_sel)
            3'd0: period_frames = 10'd480;
            3'd1: period_frames = 10'd300;
            3'd2: period_frames = 10'd180;
            3'd3: period_frames = 10'd120;
            3'd4: period_frames = 10'd60;
            3'd5: period_frames = 10'd30;
            default: period_frames = 10'd480;
        endcase
    end

    wire [14:0] led_num   = 15'(frames_left) * 15'd16 + 15'(period_frames) - 15'd1;
    wire [14:0] led_quot  = led_num / 15'(period_frames);

    // LEDs lit proportional to time remaining (all on at full period)
    assign leds_lit = (frames_left == 0) ? 5'd0
                     : (frames_left >= period_frames) ? 5'd16
                     : led_quot[4:0];

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state          <= S_RUN;
            quantum_mode   <= 0;
            flash_active   <= 0;
            dim_flip_pulse <= 0;
            frames_left    <= 10'd480;
            flash_cnt      <= 0;
        end else begin

            dim_flip_pulse <= 0;

            if (!game_en) begin
                state        <= S_RUN;
                flash_active <= 0;
                quantum_mode <= 0;
                frames_left  <= period_frames;
                flash_cnt    <= 0;
            end else begin

                case (state)

                    S_RUN: begin
                        flash_active <= 0;

                        if (vsync_tick && !timer_freeze) begin
                            if (frames_left > 10'd1)
                                frames_left <= frames_left - 10'd1;
                            else if (frames_left == 10'd1) begin
                                frames_left    <= 10'd0;
                                flash_active   <= 1;
                                flash_cnt      <= 0;
                                dim_flip_pulse <= 1;
                                state          <= S_FLASH;
                            end
                        end
                    end

                    S_FLASH: begin
                        flash_active <= 1;
                        if (vsync_tick) begin
                            if (flash_cnt == FLASH_FRAMES - 1) begin
                                flash_active <= 0;
                                quantum_mode <= ~quantum_mode;
                                frames_left  <= period_frames;
                                flash_cnt    <= 0;
                                state        <= S_RUN;
                            end else
                                flash_cnt <= flash_cnt + 1;
                        end
                    end

                endcase
            end
        end
    end

endmodule
