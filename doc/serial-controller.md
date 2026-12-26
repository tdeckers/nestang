# Play from a laptop on the Tang Nano 20K

The `nano20k_serial` target uses the board's USB-C debugger UART for player one.
The normal `nano20k` target uses that UART for TangCore's BL616 protocol.
These modes require separate FPGA builds.

## Try it without replacing the factory image

Use a Nano 20K with the debugger in its normal USB serial mode and the
[standalone v0.12 firmware](https://github.com/nand2mario/nestang/releases/tag/v0.12)
already in SPI flash at `0x500000`. The November 8, 2024 menu is consistent
with that firmware. A TangCore-only installation may lack it.
The serial build runs the menu on PicoRV32 and loads games from microSD.
Connect HDMI and insert your usual microSD card.

From the repository root, build with Gowin's `gw_sh` and load into volatile SRAM.

```sh
gw_sh build.tcl nano20k_serial
openFPGALoader -b tangnano20k impl/pnr/nestang_nano20k_serial.fs
```

Leave off `-f` to preserve flash. Power cycling restores the installed build.
The stock FPGA image cannot decode the keyboard packets on its own.

## Start the keyboard window

Close any serial terminal using the port. On Linux, look under
`/dev/serial/by-id/` or use the same port as your other FPGA serial projects.
With [uv](https://docs.astral.sh/uv/), run

```sh
uv run tools/serial_pad.py /dev/ttyACM0
```

Alternatively, use `python3 -m pip install pygame pyserial` in a virtual
environment and run `python3 tools/serial_pad.py /dev/ttyACM0`.
On Windows, use `py -m pip install pygame pyserial` and
`py tools/serial_pad.py COM4`, substituting your actual port.
If USB is attached to WSL, run the sender there or return the device to Windows first.

Keep the keyboard window focused. The picture stays on HDMI.
Press **X** to confirm a menu choice or load the highlighted game.
Use **Enter** for Start once the game is running.

| Laptop | Player one |
| --- | --- |
| Arrow keys | D-pad |
| X / Z | A / B |
| Enter / Right Shift | Start / Select |
| Right Shift + Right | Open the in-game menu |
| M | Mute or unmute HDMI audio |
| Esc | Close the sender |

Add `--mute` to the launch command to start with sound off. Muting keeps
the game running and persists if the sender disconnects. The sender sets
the sound state again when it opens. The audio controls need a bitstream
built with mute support.

Physical controllers keep working. Inputs are combined with a bitwise OR.
Losing focus sends a neutral state. After 250 ms without a valid update,
the FPGA clears only the laptop buttons.

## Wire format and test

Use 115200 baud, 8N1, without flow control. Send the entire state at about
120 Hz. Bits 0 to 7 are A, B, Select, Start, Up, Down, Left, Right.
For high and low nibbles H and L, send three bytes
`0xA0 | H`, `0x50 | L`, `0xC0 | (H ^ L)`. Right + A is `A8 51 C9`.
Release all with `A0 50 C0`. Use `E2 4D 01` to mute and `E2 4D 00` to unmute.
These commands leave button states and the input timeout unchanged. The laptop can ignore the firmware debug output.

Run `tests/serial_pad.sh` with Python 3 and Icarus Verilog on PATH.
It feeds the Python encoder's output through the UART at the Nano's clock rate.
For a Linux pseudo-terminal smoke test, run
`python3 -m unittest discover -s tests` with Python 3.11+, pygame and pyserial.

Run `tests/reset_phase.sh` with Verilator 5.055 and a C++ compiler to check
CPU and PPU startup after varying the ROM loading time. Each of the 12
possible divider phases must produce the same first two CPU cycles.

Run `tests/hdmi_audio.sh` with Verilator and a C++ compiler to check 48 kHz
sample timing, left and right channel data, HDMI clock regeneration and
the transition to silence.
