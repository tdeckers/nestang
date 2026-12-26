`timescale 1ns/1ps
// The absolute time scale is arbitrary. The clock ratio is 21.6 : 74.25.
module hdmi_audio_tb;
    logic clk = 0, pixel = 0, resetn = 0;
    always #55 clk = ~clk;
    always #16 pixel = ~pixel;

    logic [15:0] sample = 0;
    wire [15:0] pcm;
    wire tick;
    nano_audio source(clk, pixel, resetn, sample, pcm, tick);

    // Reproduce the 720p packet slots and check the actual HDMI payload.
    integer x = 0, y = 0;
    wire slot = x >= 1294 && x < 1614 && (x - 1294) % 32 == 0;
    wire [4:0] position = 5'(x - 1295);
    wire [23:0] header;
    wire [55:0] sub [3:0];
    packet_picker #(.VIDEO_RATE(74.25e6), .AUDIO_RATE(48000), .AUDIO_BIT_WIDTH(16)) picker (
        .clk_pixel(pixel), .clk_audio(tick), .reset(!resetn),
        .video_field_end(x == 1279 && y == 719), .packet_enable(slot),
        .packet_pixel_counter(position), .audio_sample_word('{pcm,pcm}),
        .header(header), .sub(sub)
    );
    integer pixels = 0, last_tick = 0, produced = 0, sent = 0, acr = 0;
    logic [15:0] expected [0:1000];
    always @(posedge pixel) begin
        x <= x == 1649 ? 0 : x+1;
        if (x == 1649) y <= y == 749 ? 0 : y+1;
        pixels++;
        if (tick) begin
            if (produced > 0 && !(pixels-last_tick inside {1546,1547}))
                $fatal(1,"Invalid audio tick spacing %d",pixels-last_tick);
            if (produced >= 2 && produced < 480 && pcm != 14400)
                $fatal(1,"Unstable PCM value %d",pcm);
            if (produced >= 482 && pcm != 0)
                $fatal(1,"Nonzero PCM during silence");
            expected[produced] = pcm;
            last_tick = pixels;
            produced++;
        end
        if (x >= 1295 && x < 1615 && position == 0) begin
            if (header[7:0] == 1) begin
                if (acr > 0 && {sub[0][11:8],sub[0][23:16],sub[0][31:24]} != 20'd74250)
                    $fatal(1,"Incorrect clock timestamp");
                acr++;
            end
            if (header[7:0] == 2) begin
                for (integer i=0;i<4;i++) begin
                    if (sent >= produced || sub[i][47:0] !== {2{expected[sent],8'd0}})
                        $fatal(1,"Bad stereo sample %d",sent);
                    sent++;
                end
            end
        end
    end
    initial begin
        repeat (8) @(negedge clk);
        resetn = 1;
        sample = 16384;
        repeat (450*480) @(negedge clk);
        sample = 0;
        repeat (450*480 + 430) @(negedge clk);
        if (produced != 960 || sent != 960 || acr != 20)
            $fatal(1,"Produced %d, transmitted %d, clock packets %d",produced,sent,acr);
        $display("PASS: 960 stereo samples, 20 clock packets and silence");
        $finish;
    end
endmodule
