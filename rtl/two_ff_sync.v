`timescale 1ns/1ps
// -----------------DESCRIPTION------------------
// This is a 2-flip-flop synchronizer.
// ----------------------------------------------

// -------------PARAMETERS------------
// SIZE: Size of the input data bus
// -----------------------------------

module two_ff_sync #(parameter SIZE = 4)( 
    (* ASYNC_REG = "TRUE" *) output reg [SIZE-1:0] q2,   // Output of the second flip-flop
    input [SIZE-1:0] din,       // Input data
    input clk, rst_n            // Clock and reset
    );

    // ASYNC_REG tells Vivado these are synchronizer flip-flops: place them close together
    (* ASYNC_REG = "TRUE" *) reg [SIZE-1:0] q1; // Output of the first flip-flop

`ifdef CDC_JITTER
    // SIMULATION ONLY. In real hardware, a bit that changes just before the clock
    // edge can be captured as its old OR its new value. Normal simulation never
    // shows this. Here, a bit that changed in the last 1.5 ns picks one randomly.
    reg [SIZE-1:0] din_old;     // din as it was 1.5 ns ago
    reg [SIZE-1:0] pick_old;    // random choice for each bit
    initial begin din_old = 0; pick_old = 0; end
    always @(din) din_old <= #1.5 din;
    always @(negedge clk) pick_old <= $random;
    wire [SIZE-1:0] din_s = (din & ~pick_old) | (din_old & pick_old);
`else
    wire [SIZE-1:0] din_s = din;
`endif

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) 
            {q2, q1} <= 0;          // Reset both flip-flops
        else 
            {q2, q1} <= {q1, din_s};  // Shift the data
    end 

endmodule

// ---------------------------EXPLANATION---------------------------------
// The module has two flip-flops, q1 and q2, which store the input data. 
// On each clock cycle, the data is shifted from q1 to q2, and new data 
// is loaded into q1. The reset signal (rst_n) is active low, meaning the 
// flip-flops are cleared when rst_n is low.  
// -----------------------------------------------------------------------
