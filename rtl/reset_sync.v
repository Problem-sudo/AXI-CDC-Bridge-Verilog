`timescale 1ns/1ps
//--------------DESCRIPTION-----------------
// Reset synchronizer. Reset starts immediately (asynchronous) but ends
// on a clock edge (synchronous), so all flip-flops leave reset together.
//-------------------------------------------

module reset_sync(
    input clk,          // Clock of the domain that uses this reset
    input arst_n,       // Asynchronous reset input (active low)
    output rst_n        // Synchronized reset output (active low)
    );

    (* ASYNC_REG = "TRUE" *) reg q1, q2;

    always @(posedge clk or negedge arst_n) begin
        if (!arst_n)
            {q2, q1} <= 2'b00;          // Enter reset at once
        else
            {q2, q1} <= {q1, 1'b1};     // Leave reset after two clock edges
    end

    assign rst_n = q2;

endmodule
