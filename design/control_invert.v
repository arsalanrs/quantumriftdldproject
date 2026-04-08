// ============================================================
// control_invert.v — Quantum world inverts all stick directions
// Normal: L/R/U/D pass through. Quantum: L<->R, U<->D
// ============================================================

module control_invert (
    input  wire quantum_mode,
    input  wire move_left,
    input  wire move_right,
    input  wire move_up,
    input  wire move_down,
    output wire inv_left,
    output wire inv_right,
    output wire inv_up,
    output wire inv_down
);

    assign inv_left  = quantum_mode ? move_right : move_left;
    assign inv_right = quantum_mode ? move_left  : move_right;
    assign inv_up    = quantum_mode ? move_down  : move_up;
    assign inv_down  = quantum_mode ? move_up    : move_down;

endmodule
