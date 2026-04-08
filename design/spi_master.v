// ============================================================
// spi_master.v
// SPI Master for Digilent PmodJSTK
// Basys-3 / Artix-7 — 100 MHz system clock
//
// The PmodJSTK sends 5 bytes per transaction:
//   Byte 0: X[9:2]       (upper 8 bits of X)
//   Byte 1: Y[9:2]       (upper 8 bits of Y)
//   Byte 2: {6'b0, btn2, btn1}
//   Bytes 3-4: ignored
//
// SPI Mode 0 (CPOL=0, CPHA=0), ~66 kHz SCK
// SS held low for entire 5-byte transaction
// ============================================================

module spi_master (
    input  wire        clk,          // 100 MHz system clock
    input  wire        rst,          // active-high reset

    // SPI pins — connect to PMOD JB
    output reg         ss,           // chip select (active low)
    output wire        sck,          // SPI clock (~66 kHz)
    output reg         mosi,         // master out, slave in (send 0x00)
    input  wire        miso,         // master in, slave out (joystick data)

    // Decoded outputs
    output reg  [9:0]  joy_x,        // 0 = full left, 1023 = full right
    output reg  [9:0]  joy_y,        // 0 = full down,  1023 = full up
    output reg         btn1,         // joystick button 1
    output reg         btn2,         // joystick button 2
    output reg         data_valid    // pulses HIGH 1 cycle when new data ready
);

// ----------------------------------------------------------------
// Clock divider: 100 MHz / 1514 ≈ 66 kHz SCK
// ----------------------------------------------------------------
`ifdef SIMULATION
localparam CLK_DIV = 4;   // fast SPI for bench (not for hardware)
`else
localparam CLK_DIV = 757; // half-period
`endif

reg [9:0]  clk_cnt = 0;
reg        sck_reg = 0;

always @(posedge clk or posedge rst) begin
    if (rst) begin
        clk_cnt <= 0;
        sck_reg <= 0;
    end else begin
        if (clk_cnt == CLK_DIV - 1) begin
            clk_cnt <= 0;
            sck_reg <= ~sck_reg;
        end else
            clk_cnt <= clk_cnt + 1;
    end
end

assign sck = sck_reg & ~ss;  // only toggle SCK when SS is low

// ----------------------------------------------------------------
// Rising and falling edge detection on SCK
// ----------------------------------------------------------------
reg sck_prev = 0;
wire sck_rise = ( sck_reg & ~sck_prev);
wire sck_fall = (~sck_reg &  sck_prev);
always @(posedge clk) sck_prev <= sck_reg;

// ----------------------------------------------------------------
// Wait counter between transactions (~10 ms idle)
// ----------------------------------------------------------------
`ifdef SIMULATION
localparam WAIT_CYCLES = 40;  // bench only
`else
localparam WAIT_CYCLES = 1_000_000;  // 10 ms at 100 MHz
`endif
reg [19:0] wait_cnt = 0;

// ----------------------------------------------------------------
// Main state machine
// ----------------------------------------------------------------
localparam S_WAIT   = 2'd0,
           S_START  = 2'd1,
           S_XFER   = 2'd2,
           S_DONE   = 2'd3;

reg [1:0]  state    = S_WAIT;
reg [5:0]  bit_cnt  = 0;     // counts 0..39 (5 bytes × 8 bits)
reg [39:0] rx_shift = 0;     // shift register for received data

always @(posedge clk or posedge rst) begin
    if (rst) begin
        state     <= S_WAIT;
        ss        <= 1;
        mosi      <= 0;
        wait_cnt  <= 0;
        bit_cnt   <= 0;
        data_valid<= 0;
        joy_x     <= 10'd512;
        joy_y     <= 10'd512;
        btn1      <= 0;
        btn2      <= 0;
    end else begin

        data_valid <= 0; // default

        case (state)

            S_WAIT: begin
                ss <= 1;
                mosi <= 0;
                if (wait_cnt == WAIT_CYCLES - 1) begin
                    wait_cnt <= 0;
                    state    <= S_START;
                end else
                    wait_cnt <= wait_cnt + 1;
            end

            S_START: begin
                ss      <= 0;          // assert chip select
                bit_cnt <= 0;
                rx_shift<= 0;
                state   <= S_XFER;
            end

            S_XFER: begin
                // Sample MISO on rising edge
                if (sck_rise) begin
                    rx_shift <= {rx_shift[38:0], miso};
                end
                // Advance bit counter on falling edge
                if (sck_fall) begin
                    mosi <= 0;         // we always send 0x00 to the joystick
                    if (bit_cnt == 39) begin
                        state <= S_DONE;
                    end else
                        bit_cnt <= bit_cnt + 1;
                end
            end

            S_DONE: begin
                ss <= 1;   // de-assert chip select
                // Parse the 5 received bytes
                // Byte 0 [39:32] = X upper, Byte 1 [31:24] = Y upper
                // Byte 2 [23:16] = buttons in bits [1:0]
                joy_x      <= {rx_shift[39:32], 2'b00};  // 10-bit X
                joy_y      <= {rx_shift[31:24], 2'b00};  // 10-bit Y
                btn1       <= rx_shift[16];
                btn2       <= rx_shift[17];
                data_valid <= 1;
                state      <= S_WAIT;
            end

        endcase
    end
end

endmodule
