// ============================================================
// seg_scanner.v — 4-digit hex multiplexer for Basys-3 7-segment
// Active-low seg and an (digit enable low = on)
// ============================================================

module seg_scanner (
    input  wire        clk,
    input  wire        rst,

    input  wire [3:0]  digit0,
    input  wire [3:0]  digit1,
    input  wire [3:0]  digit2,
    input  wire [3:0]  digit3,

    output reg  [6:0]  seg,
    output reg  [3:0]  an
);

    reg [19:0] refresh_cnt = 0;
    always @(posedge clk or posedge rst) begin
        if (rst)
            refresh_cnt <= 0;
        else
            refresh_cnt <= refresh_cnt + 1;
    end

    wire [1:0] sel = refresh_cnt[17:16];

    reg [3:0] hex_val;
    always @(*) begin
        case (sel)
            2'd0: hex_val = digit0;
            2'd1: hex_val = digit1;
            2'd2: hex_val = digit2;
            default: hex_val = digit3;
        endcase
    end

    always @(*) begin
        case (sel)
            2'd0: an = 4'b1110;
            2'd1: an = 4'b1101;
            2'd2: an = 4'b1011;
            default: an = 4'b0111;
        endcase
    end

    always @(*) begin
        case (hex_val)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            default: seg = 7'b0001110;
        endcase
    end

endmodule
