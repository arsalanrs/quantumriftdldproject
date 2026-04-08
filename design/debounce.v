// ============================================================
// debounce.v
// Generic stable-window debouncer (parameterized cycle count).
// Default STABLE_CYCLES = 2_000_000 → 20 ms at 100 MHz (board buttons).
// Arcade sticks: use a smaller STABLE_CYCLES in the instance (digital_arcade_joystick).
// SIMULATION: fixed short count (ignores parameter) for fast benches.
// ============================================================

module debounce #(
    parameter integer STABLE_CYCLES = 2_000_000
) (
    input  wire clk,
    input  wire btn_raw,
    output reg  btn_clean
);

`ifdef SIMULATION
localparam integer STABLE_COUNT = 80;
`else
localparam integer STABLE_COUNT = STABLE_CYCLES;
`endif

reg [23:0] cnt = 0;
reg        btn_sync = 0;

always @(posedge clk) begin
    btn_sync <= btn_raw;   // synchronise to clock domain

    if (btn_sync == btn_clean) begin
        // Input matches output — reset counter
        cnt <= 0;
    end else begin
        // Input differs — count toward stable threshold
        if (cnt == STABLE_COUNT - 1) begin
            btn_clean <= btn_sync;  // stable — update output
            cnt <= 0;
        end else
            cnt <= cnt + 1;
    end
end

endmodule
