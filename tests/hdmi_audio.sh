#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
verilator --binary --timing -j 2 --top-module hdmi_audio_tb --Mdir "$tmp" \
    -Wno-fatal -Wno-BLKANDNBLK -Wno-WIDTHEXPAND -Wno-TIMESCALEMOD \
    src/nes2hdmi.sv src/hdmi2/packet_picker.sv src/hdmi2/audio*.sv \
    src/hdmi2/*information_info_frame.sv src/hdmi2/source_product_description_info_frame.sv \
    tests/hdmi_audio_tb.sv
"$tmp/Vhdmi_audio_tb"
