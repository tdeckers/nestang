module reset_phase_tb;
    reg clk=0, reset=1;
    always #1 clk=~clk;
    wire ce;
    wire [8:0] cycle;
    NES dut(.clk(clk), .cold_reset(1'b0), .reset_nes(reset), .sys_type(2'd0),
        .mapper_flags(64'h4100), .apu_ce(ce), .cycle(cycle),
        .cpumem_din(8'd0), .ppumem_din(8'd0), .joypad1_data(5'b0), .joypad2_data(5'b0),
        .diskside(2'd0), .fds_busy(1'b0), .fds_eject(1'b0), .bram_din(8'd0),
        .audio_channels(5'b11111), .int_audio(1'b1), .ext_audio(1'b0));
    integer failures=0;
    initial begin
        // Vary the load duration by one complete NTSC CPU period.
        // Observe two periods, sampling just before each positive edge.
        for(integer i=0;i<12;i++) begin
            reset=1;
            repeat(24+i) @(negedge clk);
            reset=0;
            for(integer j=1;j<=24;j++) begin
                if (ce !== (j%12==0) || cycle !== (j-1)/4) failures++;
                @(negedge clk);
            end
        end
        if(failures) $fatal(1,"%0d unexpected clock phases",failures);
        $display("PASS: CPU and PPU start in phase after all 12 reset lengths");
        $finish;
    end
endmodule
