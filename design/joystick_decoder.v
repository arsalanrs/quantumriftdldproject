// ============================================================
// joystick_decoder.v
// Converts PmodJSTK raw values into Quantum Rift game signals
//
// Joystick center = ~512 on both axes (0-1023 range)
// Dead zone: ±80 around center to prevent drift
// ============================================================

module joystick_decoder (
    input  wire        clk,
    input  wire        rst,

    // From SPI master
    input  wire [9:0]  joy_x,     // 0=full left, 1023=full right
    input  wire [9:0]  joy_y,     // 0=full down,  1023=full up
    input  wire        btn1,      // joystick button 1
    input  wire        btn2,      // joystick button 2
    input  wire        data_valid,

    // Game signals (four-way stick + optional jump button)
    output reg         move_left,
    output reg         move_right,
    output reg         move_up,
    output reg         move_down,
    output reg         jump,           // btn1 edge — optional extra jump
    output reg  [2:0]  move_speed      // from horizontal deflection
);

// Dead zone boundaries
localparam CENTER     = 10'd512;
localparam DEAD_LOW   = 10'd432;   // center - 80
localparam DEAD_HIGH  = 10'd592;   // center + 80

// Speed thresholds — further from center = faster
localparam SPEED1 = 10'd80;   // >80 from center = speed 1 (slow walk)
localparam SPEED2 = 10'd200;  // >200 = speed 2
localparam SPEED3 = 10'd350;  // >350 = speed 3 (run)

// Jump edge detection
reg btn1_prev = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        move_left  <= 0;
        move_right <= 0;
        move_up    <= 0;
        move_down  <= 0;
        jump       <= 0;
        move_speed <= 0;
        btn1_prev  <= 0;
    end else begin

        jump <= 0;  // default: no jump this cycle

        if (data_valid) begin

            // ---- Horizontal movement ----
            if (joy_x < DEAD_LOW) begin
                move_left  <= 1;
                move_right <= 0;
                // Speed = how far left from dead zone
                if      ((CENTER - joy_x) > SPEED3) move_speed <= 3'd3;
                else if ((CENTER - joy_x) > SPEED2) move_speed <= 3'd2;
                else                                 move_speed <= 3'd1;
            end else if (joy_x > DEAD_HIGH) begin
                move_left  <= 0;
                move_right <= 1;
                if      ((joy_x - CENTER) > SPEED3) move_speed <= 3'd3;
                else if ((joy_x - CENTER) > SPEED2) move_speed <= 3'd2;
                else                                 move_speed <= 3'd1;
            end else begin
                // In dead zone — no horizontal movement
                move_left  <= 0;
                move_right <= 0;
                move_speed <= 3'd0;
            end

            // ---- Vertical (runner: jump / duck from stick) ----
            if (joy_y > DEAD_HIGH) begin
                move_up   <= 1;
                move_down <= 0;
            end else if (joy_y < DEAD_LOW) begin
                move_up   <= 0;
                move_down <= 1;
            end else begin
                move_up   <= 0;
                move_down <= 0;
            end

            // ---- Jump: rising edge of btn1 ----
            if (btn1 && !btn1_prev)
                jump <= 1;
            btn1_prev <= btn1;

        end
    end
end

endmodule
