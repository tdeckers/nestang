// Three tagged nibbles per update: A<high> 5<low> C<high XOR low>.
// Only complete updates refresh the watchdog. A new A tag always resyncs.
module serial_pad #(
    parameter integer CLOCK_HZ = 21_600_000,
    parameter integer TIMEOUT = CLOCK_HZ / 4
) (
    input wire clk, resetn, rx,
    output reg [7:0] buttons,
    output reg muted
);
    wire [7:0] data;
    wire valid;
    async_receiver #(.ClkFrequency(CLOCK_HZ), .Baud(115200)) uart (
        .clk(clk), .RxD(rx), .RxD_data(data), .RxD_data_ready(valid),
        .RxD_idle(), .RxD_endofpacket()
    );

    reg [15:0] history;
    reg [$clog2(TIMEOUT+1)-1:0] remaining;
    wire complete = history[15:12] == 4'ha && history[7:4] == 4'h5 &&
                    data == {4'hc, history[11:8] ^ history[3:0]};

    always @(posedge clk) begin
        if (!resetn) begin
            muted <= 0;
            history <= 0;
            buttons <= 0;
            remaining <= 0;
        end else begin
            if (valid)
                history <= {history[7:0], data};
            // Mute stays latched across controller disconnects.
            if (valid && history == 16'he24d && data[7:1] == 0)
                muted <= data[0];
            if (valid && complete) begin
                buttons <= {history[11:8], history[3:0]};
                remaining <= TIMEOUT;
            end else if (remaining != 0) begin
                remaining <= remaining - 1'b1;
                if (remaining == 1) begin
                    buttons <= 0;
                    history <= 0;
                end
            end
        end
    end
endmodule
