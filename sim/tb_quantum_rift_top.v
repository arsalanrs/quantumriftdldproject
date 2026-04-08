// ============================================================
// tb_quantum_rift_top.v — Full top + scripted “joystick play”
// Compile with: -DSIMULATION (fast debounce / vsync / IR)
//
// Watch in GTKWave: dut.game_en, dut.world_offset, dut.player_y,
//   dut.u_proj.shot_count, dut.u_enemy.enemy_x, jb_*_n, ja_ir
// ============================================================

`timescale 1ns / 1ps

module tb_quantum_rift_top;

    reg        clk = 0;
    reg [15:0] sw  = 0;
    reg        btnC = 0, btnU = 0, btnL = 0, btnR = 0, btnD = 0;
    reg        ja_ir = 1;
    reg        jb_u_n = 1, jb_d_n = 1, jb_l_n = 1, jb_r_n = 1;
    wire       jc_buzzer;
    wire [15:0] led;
    wire [6:0] seg;
    wire [3:0] an;
    wire       vga_hs, vga_vs;
    wire [3:0] vga_r, vga_g, vga_b;

    quantum_rift_top dut (
        .clk    (clk),
        .btnC   (btnC),
        .btnU   (btnU),
        .btnL   (btnL),
        .btnR   (btnR),
        .btnD   (btnD),
        .sw     (sw),
        .ja_ir  (ja_ir),
        .jb_u_n (jb_u_n),
        .jb_d_n (jb_d_n),
        .jb_l_n (jb_l_n),
        .jb_r_n (jb_r_n),
        .jc_buzzer(jc_buzzer),
        .led    (led),
        .seg    (seg),
        .an     (an),
        .vga_hs (vga_hs),
        .vga_vs (vga_vs),
        .vga_r  (vga_r),
        .vga_g  (vga_g),
        .vga_b  (vga_b)
    );

    always #5 clk = ~clk;

    // Active-low stick: hold low > debounce (80 clks in SIMULATION)
    task automatic stick_pulse(input reg l, r, u, d, input int unsigned hold);
        begin
            jb_l_n = l ? 1'b0 : 1'b1;
            jb_r_n = r ? 1'b0 : 1'b1;
            jb_u_n = u ? 1'b0 : 1'b1;
            jb_d_n = d ? 1'b0 : 1'b1;
            repeat (hold) @(posedge clk);
            jb_l_n = 1;
            jb_r_n = 1;
            jb_u_n = 1;
            jb_d_n = 1;
        end
    endtask

    task automatic neutral();
        begin
            jb_l_n = 1;
            jb_r_n = 1;
            jb_u_n = 1;
            jb_d_n = 1;
        end
    endtask

    initial begin
        $dumpfile("waves.vcd");
        $dumpvars(0, tb_quantum_rift_top);
    end

    initial begin
        neutral();
        sw    = 16'h8005;  // rst, fast dim period
        btnC  = 0;
        ja_ir = 1;
        repeat (40) @(posedge clk);

        sw[15] = 0;
        sw[2:0] = 3'd5;
        repeat (20_000) @(posedge clk);

        $display("[%0t] TB: pulse BTNC -> title -> play", $time);
        btnC = 1;
        repeat (500) @(posedge clk);
        btnC = 0;
        repeat (5_000) @(posedge clk);

        // --- “play” script (many VGA frames pass; SIM px_tick = every clk) ---
        $display("[%0t] TB: lane left", $time);
        stick_pulse(1, 0, 0, 0, 500);
        repeat (400_000) @(posedge clk);

        $display("[%0t] TB: lane right x2", $time);
        stick_pulse(0, 1, 0, 0, 500);
        repeat (200_000) @(posedge clk);
        stick_pulse(0, 1, 0, 0, 500);
        repeat (400_000) @(posedge clk);

        $display("[%0t] TB: jump (up pulse)", $time);
        stick_pulse(0, 0, 1, 0, 500);
        repeat (500_000) @(posedge clk);

        $display("[%0t] TB: duck (hold down)", $time);
        stick_pulse(0, 0, 0, 1, 800);
        neutral();
        repeat (400_000) @(posedge clk);

        $display("[%0t] TB: IR hold -> fire", $time);
        ja_ir = 0;
        repeat (50_000) @(posedge clk);
        ja_ir = 1;
        repeat (200_000) @(posedge clk);

        $display("[%0t] TB: free-run (dimension flips, obstacles)", $time);
        repeat (3_000_000) @(posedge clk);

        $display("[%0t] TB: done. Open waves.vcd in GTKWave.", $time);
        $finish;
    end

endmodule
