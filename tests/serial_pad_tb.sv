module serial_pad_tb;
    reg clk = 0, resetn = 0, rx = 1;
    wire [7:0] buttons;
    wire muted;
    always #1 clk = ~clk;
    serial_pad #(.TIMEOUT(16000)) dut (.*);

    // Nano 20K: 21.6 MHz / 115200 = 187.5 clocks per bit.
    task send(input [7:0] value);
        reg [9:0] frame;
        frame = {1'b1, value, 1'b0};
        for (integer i = 0; i < 10; i++) begin
            rx = frame[i];
            repeat (187 + i%2) @(negedge clk);
        end
    endtask

    task check(input [7:0] expected);
        repeat (150) @(negedge clk); // allow for UART input filter latency
        if (buttons !== expected) $fatal(1, "expected %h, got %h", expected, buttons);
    endtask

    reg [23:0] vectors [0:255];
    initial begin
        $readmemh("packets.hex", vectors);
        repeat (1000) @(negedge clk);
        resetn = 1;
        check(0);
        for (integer i = 0; i < 256; i++) begin
            send(vectors[i][23:16]);
            send(vectors[i][15:8]);
            check(i == 0 ? 0 : i-1);
            send(vectors[i][7:0]);
            check(i);
        end
        send('ha0); send('h50); send('hc1); // bad checksum
        check('hff);
        send('haf); // truncated update
        send('ha8); send('h51); send('hc9);
        check('h81);
        repeat (16000) @(negedge clk);
        check(0);
        send('ha0); send('h58); send('hc8);
        check(8);
        send('he2); send('h4d); send('h01);
        check(8);
        if (muted !== 1) $fatal(1, "mute failed");
        repeat (16000) @(negedge clk);
        check(0);
        if (muted !== 1) $fatal(1, "disconnect cleared mute");
        send('he2); send('h4d); send('h00);
        check(0);
        if (muted !== 0) $fatal(1, "unmute failed");
        resetn = 0;
        @(negedge clk);
        check(0);
        $display("PASS: all 256 masks, corruption, resync, timeout, mute and reset");
        $finish;
    end
endmodule
