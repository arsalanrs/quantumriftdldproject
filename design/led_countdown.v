// ============================================================
// led_countdown.v — 16-LED bar for dimension timer + quantum tint
// ============================================================

module led_countdown (
    input  wire        clk,
    input  wire [4:0]  leds_lit,     // 0–16
    input  wire        quantum_mode,
    input  wire        flash_active,
    input  wire        shot_active,  // lights MSB when firing

    output reg  [15:0] led
);

    reg [7:0] pwm_cnt = 0;
    always @(posedge clk) pwm_cnt <= pwm_cnt + 1;
    wire pwm_half = pwm_cnt[7];

    always @(*) begin
        if (flash_active)
            led = 16'hFFFF;
        else begin
            if (leds_lit >= 5'd16)
                led = 16'hFFFF;
            else if (leds_lit == 0)
                led = 16'h0000;
            else
                led = (16'd1 << leds_lit) - 16'd1;

            if (quantum_mode) begin
                if (pwm_half)
                    led = led & 16'h0FFF;
                else
                    led = led | 16'hF000;
            end

            if (shot_active)
                led = led | 16'h8000;
        end
    end

endmodule
