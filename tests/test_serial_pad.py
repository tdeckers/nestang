"""Linux host smoke test. Run with python -m unittest discover -s tests."""
import os
import unittest
from collections import defaultdict
from unittest.mock import patch


@unittest.skipUnless(os.name == "posix", "requires a pseudo-terminal")
class KeyboardTest(unittest.TestCase):
    def test_press_focus_loss_and_quit(self):
        import pty
        import select

        import pygame as pg
        import serial
        from tools.serial_pad import play

        master, slave = pty.openpty()
        self.addCleanup(os.close, master)
        self.addCleanup(os.close, slave)
        self.enterContext(patch.dict(os.environ, SDL_VIDEODRIVER="dummy"))
        events = [[pg.event.Event(pg.KEYDOWN, key=pg.K_m)], [], [pg.event.Event(pg.QUIT)]]
        self.enterContext(patch.object(pg.event, "get", side_effect=events))
        self.enterContext(patch.object(pg.key, "get_focused", side_effect=[True, False]))
        keys = {pg.K_x, pg.K_RIGHT, pg.K_RETURN}
        state = defaultdict(bool, dict.fromkeys(keys, True))
        self.enterContext(patch.object(pg.key, "get_pressed", return_value=state))

        with serial.Serial(os.ttyname(slave), 115200, write_timeout=0.25) as port:
            play(port)
        received = b""
        while len(received) < 15 and select.select([master], [], [], 1)[0]:
            received += os.read(master, 128)
        self.assertEqual(received, bytes.fromhex("e24d00 e24d01 a859c1 a050c0 a050c0"))
