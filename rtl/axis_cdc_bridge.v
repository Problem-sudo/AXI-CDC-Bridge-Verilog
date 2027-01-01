`timescale 1ns/1ps
//--------------DESCRIPTION-----------------
// AXI4-Stream clock domain crossing (CDC) bridge.
// It puts AXI4-Stream ports around the asynchronous FIFO, so a stream can
// move safely from s_axis_aclk to m_axis_aclk.
//-------------------------------------------

// -------------PARAMETERS------------
// DATA_W: Width of tdata
// ASIZE : Address bits. FIFO depth = 2^ASIZE (ASIZE must be 2 or more)
// -----------------------------------

module axis_cdc_bridge #(parameter DATA_W = 32,
    parameter ASIZE = 4)(
    input aresetn,                  // One reset for both sides (active low)

    // Slave side: data comes in here
    input s_axis_aclk,
    input s_axis_tvalid,            // Sender has data
    output s_axis_tready,           // We can accept data
    input [DATA_W-1:0] s_axis_tdata,
    input s_axis_tlast,             // Last word of a packet

    // Master side: data goes out here
    input m_axis_aclk,
    output m_axis_tvalid,           // We have data
    input m_axis_tready,            // Receiver can accept data
    output [DATA_W-1:0] m_axis_tdata,
    output m_axis_tlast
    );

    wire wrst_n, rrst_n;            // Reset for each clock domain
    wire wfull, rempty;

    reset_sync rst_w (.clk(s_axis_aclk), .arst_n(aresetn), .rst_n(wrst_n));
    reset_sync rst_r (.clk(m_axis_aclk), .arst_n(aresetn), .rst_n(rrst_n));

    assign s_axis_tready = wrst_n & ~wfull;     // Accept data when not in reset and not full
    assign m_axis_tvalid = ~rempty;             // Data is available when not empty

    // tlast is stored next to tdata, so the FIFO is DATA_W+1 bits wide
    FIFO #(DATA_W+1, ASIZE) fifo (
        .rdata({m_axis_tlast, m_axis_tdata}),
        .wfull(wfull),
        .rempty(rempty),
        .wdata({s_axis_tlast, s_axis_tdata}),
        .winc(s_axis_tvalid & s_axis_tready),   // Write on a handshake
        .wclk(s_axis_aclk),
        .wrst_n(wrst_n),
        .rinc(m_axis_tready),                   // FIFO ignores this when empty
        .rclk(m_axis_aclk),
        .rrst_n(rrst_n)
    );

endmodule
