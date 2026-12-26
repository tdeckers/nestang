#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
python3 -B -c 'from tools.serial_pad import packet
for mask in range(256): print(packet(mask).hex())' > "$tmp/packets.hex"
iverilog -g2012 -s serial_pad_tb -o "$tmp/test" src/iosys/uart_fixed.v src/serial_pad.sv tests/serial_pad_tb.sv
(cd "$tmp" && vvp test)
