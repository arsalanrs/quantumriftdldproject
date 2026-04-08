// ============================================================
// tb_dimension_timer.v — small FSM-only bench (no SPI)
// ============================================================

`timescale 1ns / 1ps

module tb_dimension_timer;

    reg clk = 0;
    reg rst = 1;
    reg game_en = 0;
    reg vsync_tick = 0;
    reg timer_freeze = 0;
    reg [2:0] period_sel = 3'd5;

    wire quantum_mode, flash_active, dim_flip_pulse;
    wire [9:0] frames_left;
    wire [4:0] leds_lit;

    dimension_timer uut (
        .clk            (clk),
        .rst            (rst),
        .game_en        (game_en),
        .vsync_tick     (vsync_tick),
        .timer_freeze   (timer_freeze),
        .period_sel     (period_sel),
        .quantum_mode   (quantum_mode),
        .flash_active   (flash_active),
        .dim_flip_pulse (dim_flip_pulse),
        .frames_left    (frames_left),
        .leds_lit       (leds_lit)
    );

    always #5 clk = ~clk;

    task pulse_vsync;
        begin
            @(posedge clk);
            vsync_tick = 1;
            @(posedge clk);
            vsync_tick = 0;
        end
    endtask

    integer n;
    initial begin
        $dumpfile("waves_timer.vcd");
        $dumpvars(0, tb_dimension_timer);
        repeat (5) @(posedge clk);
        rst     = 0;
        game_en = 0;
        repeat (3) @(posedge clk);
        game_en = 1;
        for (n = 0; n < 200; n = n + 1)
            pulse_vsync();
        $display("dimension_timer: quantum_mode=%b flips seen in VCD", quantum_mode);
        $finish;
    end

endmodule
