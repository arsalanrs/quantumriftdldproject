// ============================================================
// ir_sensor.v — TCRT5000 / FC-51 style reflective IR (digital DO)
// Synchronise, debounce, emit one-cycle shoot_pulse on detect edge.
// Many modules: obstacle = active LOW on DO.
// ============================================================

module ir_sensor (
    input  wire clk,
    input  wire rst,

    input  wire ir_raw,           // PMOD JA — tie to sensor DO
    input  wire active_low,       // 1 = obstacle pulls line low

    output reg  shoot_pulse,      // edge pulse (debug / legacy)
    output wire ir_active         // debounced level: object in proximity
);

    reg ir_sync  = 0;
    reg ir_sync2 = 0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            ir_sync  <= 0;
            ir_sync2 <= 0;
        end else begin
            ir_sync  <= ir_raw;
            ir_sync2 <= ir_sync;
        end
    end

    wire ir_level = active_low ? ~ir_sync2 : ir_sync2;

`ifdef SIMULATION
    localparam STABLE = 64;  // bench only
`else
    localparam STABLE = 1_500_000;  // 15 ms @ 100 MHz
`endif
    reg [20:0] cnt = 0;
    reg        clean = 0;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cnt   <= 0;
            clean <= 0;
        end else begin
            if (ir_level == clean)
                cnt <= 0;
            else if (cnt == STABLE - 1) begin
                clean <= ir_level;
                cnt   <= 0;
            end else
                cnt <= cnt + 1;
        end
    end

    reg clean_prev = 0;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            clean_prev  <= 0;
            shoot_pulse <= 0;
        end else begin
            clean_prev  <= clean;
            shoot_pulse <= clean && !clean_prev;
        end
    end

    assign ir_active = clean;

endmodule
