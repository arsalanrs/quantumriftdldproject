// ============================================================
// pmod_jstk_stub.v — simulation-only model of PmodJSTK MISO data
// MSB-first; bytes: X[9:2], Y[9:2], {6'b0,btn2,btn1}, 0, 0
// ============================================================

module pmod_jstk_stub (
    input  wire sck,
    input  wire ss,
    output wire miso
);

    reg [39:0] shift;

    initial shift = {8'h80, 8'h80, 8'h00, 8'h00, 8'h00};

    always @(posedge ss) begin
        shift <= {8'h80, 8'h80, 8'h00, 8'h00, 8'h00};
    end

    always @(negedge sck) begin
        if (!ss)
            shift <= {shift[38:0], 1'b0};
    end

    assign miso = ss ? 1'b0 : shift[39];

endmodule
