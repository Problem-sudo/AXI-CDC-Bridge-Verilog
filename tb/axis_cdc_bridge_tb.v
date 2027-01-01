`timescale 1ns/1ps
//--------------DESCRIPTION--------------
// Self-checking testbench for axis_cdc_bridge.
// Every word sent is saved in an array. Every word received is compared with
// that array, so lost, repeated, changed or reordered data is an error.
//
// Options: +WPER=<write period in ps> +RPER=<read period in ps> +SEED=<number> +VCD
//---------------------------------------

module axis_cdc_bridge_tb;

    parameter DATA_W = 32;
    parameter ASIZE  = 4;
    parameter DEPTH  = 1 << ASIZE;

    reg aresetn;
    reg wclk, rclk;
    reg s_valid, s_last;
    reg [DATA_W-1:0] s_data;
    wire s_ready;
    wire m_valid, m_last;
    wire [DATA_W-1:0] m_data;
    reg m_ready;

    axis_cdc_bridge #(DATA_W, ASIZE) dut (
        .aresetn(aresetn),
        .s_axis_aclk(wclk), .s_axis_tvalid(s_valid), .s_axis_tready(s_ready),
        .s_axis_tdata(s_data), .s_axis_tlast(s_last),
        .m_axis_aclk(rclk), .m_axis_tvalid(m_valid), .m_axis_tready(m_ready),
        .m_axis_tdata(m_data), .m_axis_tlast(m_last)
    );

    //------------- Options and clocks -------------
    integer wper, rper, seed;
    initial begin
        if (!$value$plusargs("WPER=%d", wper)) wper = 10000;
        if (!$value$plusargs("RPER=%d", rper)) rper = 15000;
        if (!$value$plusargs("SEED=%d", seed)) seed = 1;
        if ($test$plusargs("VCD")) begin
            $dumpfile("wave.vcd");
            $dumpvars(0, axis_cdc_bridge_tb);
        end
    end
    initial begin wclk = 0; #1;   forever #(wper/2000.0) wclk = ~wclk; end
    initial begin rclk = 0; #2.3; forever #(rper/2000.0) rclk = ~rclk; end

    //------------- Scoreboard -------------
    reg [DATA_W:0] sent_data [0:65535];     // Every {tlast, tdata} that was sent
    integer sent, got, errors;
    integer seen_full, seen_empty, seen_stall;

    // Write side: save each accepted word
    always @(posedge wclk) if (aresetn) begin
        if (s_valid && !s_ready) seen_full = seen_full + 1;
        if (s_valid && s_ready) begin
            sent_data[sent] = {s_last, s_data};
            sent = sent + 1;
            if (sent - got > DEPTH) begin
                errors = errors + 1;
                $display("ERROR overflow: %0d words in a %0d-deep FIFO at %0t", sent-got, DEPTH, $time);
                if (errors > 5) finish_test;
            end
        end
    end

    // Read side: compare each word that comes out
    always @(posedge rclk) if (aresetn) begin
        if (m_ready && !m_valid) seen_empty = seen_empty + 1;
        if (m_valid && !m_ready) seen_stall = seen_stall + 1;
        if (m_valid && m_ready) begin
            if (got == sent) begin
                errors = errors + 1;
                $display("ERROR underflow: data came out of an empty FIFO at %0t", $time);
            end
            else begin
                if (sent_data[got] !== {m_last, m_data}) begin
                    errors = errors + 1;
                    $display("ERROR data: expected %h got %h at %0t", sent_data[got], {m_last, m_data}, $time);
                end
                got = got + 1;
            end
            if (errors > 5) finish_test;
        end
    end

    // AXI rule: once tvalid is high, tvalid and the data must stay until tready
    reg was_waiting;
    reg [DATA_W:0] held_data;
    always @(posedge rclk or negedge aresetn) begin
        if (!aresetn) was_waiting <= 0;
        else begin
            if (was_waiting && (!m_valid || held_data !== {m_last, m_data})) begin
                errors = errors + 1;
                $display("ERROR AXI hold: tvalid or data changed before tready at %0t", $time);
                if (errors > 5) finish_test;
            end
            was_waiting <= m_valid && !m_ready;
            held_data   <= {m_last, m_data};
        end
    end

    //------------- Random sender and receiver -------------
    reg sending;
    integer valid_pct, ready_pct;       // How often valid / ready is high (percent)

    always @(posedge wclk or negedge aresetn) begin
        if (!aresetn) s_valid <= 0;
        else if (!s_valid || s_ready) begin     // Keep the word until it is accepted
            s_valid <= sending && ($unsigned($random(seed)) % 100 < valid_pct);
            s_data  <= $random(seed);
            s_last  <= ($unsigned($random(seed)) % 8 == 0);
        end
    end

    always @(posedge rclk or negedge aresetn) begin
        if (!aresetn) m_ready <= 0;
        else          m_ready <= ($unsigned($random(seed)) % 100 < ready_pct);
    end

    //------------- Tasks -------------
    integer target, wait_count;

    task do_reset;
        begin
            aresetn = 0;
            repeat (4) @(posedge wclk);
            repeat (4) @(posedge rclk);
            sent = 0; got = 0;              // Words inside the FIFO are dropped by reset
            #0.4 aresetn = 1;
            repeat (6) @(posedge wclk);
            repeat (6) @(posedge rclk);
        end
    endtask

    // Send "count" words, then wait until all of them have come out
    task run_test(input integer v_pct, input integer r_pct, input integer count);
        begin
            valid_pct = v_pct; ready_pct = r_pct;
            target = sent + count; sending = 1; wait_count = 0;
            while (sent < target && wait_count < count*400 + 2000) begin
                @(posedge wclk); wait_count = wait_count + 1;
            end
            sending = 0; ready_pct = 100; wait_count = 0;
            while ((s_valid || got != sent || sent < target) && wait_count < 2000) begin
                @(posedge rclk); wait_count = wait_count + 1;
            end
            if (got != sent || sent < target) begin
                errors = errors + 1;
                $display("ERROR: sent %0d, received %0d, wanted %0d", sent, got, target);
                finish_test;
            end
            repeat (10) @(posedge rclk);
            total = total + count;
        end
    endtask

    integer total;
    task finish_test;
        begin
            if (errors == 0 && (seen_full == 0 || seen_empty == 0 || seen_stall == 0)) begin
                errors = 1;
                $display("ERROR: full, empty or stall was never tested");
            end
            if (errors == 0) $display("RESULT PASS wper=%0d rper=%0d words>=%0d", wper, rper, total);
            else             $display("RESULT FAIL wper=%0d rper=%0d errors=%0d", wper, rper, errors);
            $finish;
        end
    endtask

    //------------- Tests -------------
    initial begin
        errors = 0; total = 0; sent = 0; got = 0;
        seen_full = 0; seen_empty = 0; seen_stall = 0;
        sending = 0; valid_pct = 0; ready_pct = 0;
        s_valid = 0; s_data = 0; s_last = 0; m_ready = 0; was_waiting = 0; held_data = 0;
        aresetn = 1; #0.5;

        do_reset;
        run_test( 50,  50, 2000);   // TEST 1: random traffic
        run_test(100,  10,  500);   // TEST 2: slow receiver, FIFO becomes full
        run_test( 10, 100,  500);   // TEST 3: slow sender, FIFO becomes empty
        run_test(100, 100, 2000);   // TEST 4: full speed

        // TEST 5: reset in the middle of traffic, then send again
        sending = 1; valid_pct = 100; ready_pct = 30;
        repeat (37) @(posedge wclk);
        sending = 0;
        do_reset;
        run_test( 70,  70, 2000);

        finish_test;
    end

endmodule
