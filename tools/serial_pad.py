# /// script
# requires-python = ">=3.9"
# dependencies = ["pygame>=2.1", "pyserial>=3.5"]
# ///
"""Drive NESTang player one from a focused keyboard window."""
import argparse


def packet(mask):
    high, low = mask >> 4, mask & 15
    return bytes((0xA0 | high, 0x50 | low, 0xC0 | (high ^ low)))


def audio_command(muted):
    return bytes((0xE2, 0x4D, int(muted)))


def play(port, muted=False):
    import pygame as pg

    pg.display.init()
    pg.font.init()
    try:
        screen = pg.display.set_mode((540, 160))
        pg.display.set_caption(f"NESTang   /   Player 1   /   {port.port}")
        font = pg.font.Font(None, 28)
        keys = (pg.K_x, pg.K_z, pg.K_RSHIFT, pg.K_RETURN,
                pg.K_UP, pg.K_DOWN, pg.K_LEFT, pg.K_RIGHT)
        labels = ("X   A", "Z   B", "RShift   Select", "Enter   Start",
                  "Up", "Down", "Left", "Right")
        clock = pg.time.Clock()
        previous = None
        port.write(audio_command(muted))
        while True:
            for event in pg.event.get():
                if event.type == pg.QUIT or (event.type == pg.KEYDOWN and event.key == pg.K_ESCAPE):
                    return
                if event.type == pg.KEYDOWN and event.key == pg.K_m:
                    muted = not muted
                    port.write(audio_command(muted))
            pressed = pg.key.get_pressed()
            focused = pg.key.get_focused()
            mask = sum(1 << i for i, key in enumerate(keys) if focused and pressed[key])
            port.write(packet(mask))
            if previous != (mask, focused, muted):
                screen.fill("#171922")
                for i, label in enumerate(labels):
                    color = "#6ef6b0" if mask & (1 << i) else "#eef0f4"
                    screen.blit(font.render(label, True, color), (18 + 130*(i % 4), 20 + 42*(i // 4)))
                sound = "M   Unmute" if muted else "M   Mute"
                status = f"{sound}     /     Esc quits" if focused else "Click to resume"
                screen.blit(font.render(status, True, "#a2b3d5"), (18, 115))
                pg.display.flip()
                previous = mask, focused
            clock.tick(120)
    finally:
        pg.quit()
        port.write(packet(0))
        port.flush()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("port", help="e.g. /dev/ttyACM0 or COM4")
    parser.add_argument("--mute", action="store_true", help="start with HDMI audio muted")
    args = parser.parse_args()
    import serial

    try:
        with serial.Serial(args.port, 115200, write_timeout=0.25) as port:
            play(port, args.mute)
    except serial.SerialException as exc:
        parser.exit(1, f"Serial port error: {exc}\n")
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
