#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
verilator --binary --timing -j 2 --top-module reset_phase_tb --Mdir "$tmp" \
    -Wno-USEBEFOREDECL -Wno-fatal -Wno-PINMISSING -Wno-WIDTHEXPAND -Wno-CASEOVERLAP \
    src/apu.v src/cart.sv src/compat.v src/dpram.v src/EEPROM_24C0x.sv \
    src/nes.v src/ppu.v src/t65/T65_Pack.v src/t65/T65_ALU.v \
    src/t65/T65_MCode.v src/t65/T65.v src/mappers/*.sv src/mappers/iir_filter.v \
    tests/reset_phase_tb.sv
"$tmp/Vreset_phase_tb"
