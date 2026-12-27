#!/usr/bin/env python3
"""Plays a built ROM without a window and writes screenshots, to test what the player sees.

    play.py ROM SHEET STEP... [--sav IN] [--state IN] [--save-sav OUT] [--save-state OUT] [--seconds 50]

Needs py-desmume and Pillow: python3 -m venv .venv && .venv/bin/pip install py-desmume pillow

The steps run in order:

    KEYS:HOLD:WAIT[:s]  holds KEYS (joined by +, as SELECT+R) for HOLD frames, lets go and waits WAIT frames; - is no
                        key. With s, takes a screenshot at the end
    touch:X:Y:HOLD:WAIT[:s]  the same with the touch screen
    mash:N[:KEY]        presses KEY (A) N times, 40 frames apart, with a screenshot every 40 presses
    intro               a new game, up to where the player can move. Slow, about 80 seconds
    continue            from the title screen into the game of --sav, to where the player can move
    @NAME               the steps of a line of --steps-file (NAME: STEP...)

SHEET is a PNG of the screenshots, six to a row, with one of the end last. The run stops after --seconds, says so and
still writes its outputs, so a long one can go on from its --save-state.

DeSmuME's own files go to a folder of the run's, not ~/.config/desmume, where it would keep a save by the ROM's name.
A battery save (--sav, a raw .sav) works with any build that keeps the save format. A state (--state) holds the code that was in
memory, so it is only good for the exact ROM that made it: after a rebuild, start again from the save. Tests that start
from the same save or state can run at the same time.
"""
import argparse
import os
import shutil
import sys
import tempfile
import time
from pathlib import Path

os.environ.setdefault("SDL_VIDEODRIVER", "dummy")
os.environ.setdefault("SDL_AUDIODRIVER", "dummy")

SCREEN = (256, 384)
COLUMNS = 6


class OutOfTime(Exception):
    pass


class Player:
    def __init__(self, rom: Path, seconds: float):
        from desmume.controls import Keys, keymask
        from desmume.emulator import DeSmuME

        self.keys = lambda names: sum(keymask(getattr(Keys, f"KEY_{name}")) for name in names.split("+"))
        self.emulator = DeSmuME()
        self.emulator.open(str(rom))
        self.emulator.volume_set(0)
        self.end = time.monotonic() + seconds
        self.frames = 0
        self.shots = []

    def run(self, frames: int):
        for _ in range(frames):
            self.emulator.cycle(False)
        self.frames += frames

    def shot(self):
        self.shots.append(self.emulator.screenshot().convert("RGB"))

    def press(self, keys: str, hold: int, wait: int):
        if keys != "-":
            self.emulator.input.keypad_add_key(self.keys(keys))
        self.run(hold)
        self.emulator.input.keypad_update(0)
        self.run(wait)

    def mash(self, count: int, keys: list[str]):
        for i in range(count):
            self.check_time()
            self.press(keys[i % len(keys)], 6, 34)
            if i % 40 == 39:
                self.shot()

    def check_time(self):
        if time.monotonic() > self.end:
            raise OutOfTime

    def step(self, step: str):
        self.check_time()
        kind, *args = step.split(":")
        if kind == "mash":
            self.mash(int(args[0]), [args[1] if len(args) > 1 else "A"])
        elif kind == "intro":
            # START and A in turn, since the name entry needs START
            self.press("-", 600, 0)
            self.mash(200, ["START", "A"])
            self.mash(150, ["A"])
            self.press("-", 200, 0)
        elif kind == "continue":
            self.press("-", 600, 0)
            self.mash(24, ["A"])
            self.press("-", 300, 0)
        elif kind == "touch":
            x, y, hold, wait = map(int, args[:4])
            self.emulator.input.touch_set_pos(x, y)
            self.run(hold)
            self.emulator.input.touch_release()
            self.run(wait)
            if args[4:] == ["s"]:
                self.shot()
        else:
            self.press(kind, int(args[0]), int(args[1]))
            if args[2:] == ["s"]:
                self.shot()

    def sheet(self, path: Path):
        from PIL import Image

        self.shot()
        rows = (len(self.shots) + COLUMNS - 1) // COLUMNS
        sheet = Image.new("RGB", (COLUMNS * SCREEN[0], rows * SCREEN[1]))
        for i, shot in enumerate(self.shots):
            sheet.paste(shot, (i % COLUMNS * SCREEN[0], i // COLUMNS * SCREEN[1]))
        sheet.save(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("rom", type=Path)
    parser.add_argument("sheet", type=Path)
    parser.add_argument("steps", nargs="*")
    parser.add_argument("--sav", type=Path)
    parser.add_argument("--state", type=Path)
    parser.add_argument("--save-sav", type=Path)
    parser.add_argument("--save-state", type=Path)
    parser.add_argument("--steps-file", type=Path)
    parser.add_argument("--seconds", type=float, default=50)
    # "-:60:0", a wait, looks like an option to argparse
    args = parser.parse_args([f" {arg}" if arg.startswith("-:") else arg for arg in sys.argv[1:]])
    if args.save_sav and args.save_sav.suffix != ".sav":
        sys.exit("--save-sav writes a .sav only")
    for path in (args.rom, args.sav, args.state):
        if path and not path.exists():
            sys.exit(f"{path} not found")
    named = {}
    if args.steps_file:
        named = dict(line.split(":", 1) for line in args.steps_file.read_text().splitlines() if ":" in line)
    steps = []
    for step in map(str.strip, args.steps):
        steps += named[step[1:]].split() if step.startswith("@") else [step]

    config = tempfile.mkdtemp(prefix="play_")
    os.environ["XDG_CONFIG_HOME"] = config
    player = Player(args.rom, args.seconds)
    if args.sav and not player.emulator.backup.import_file(str(args.sav)):
        sys.exit(f"{args.sav} could not be read")
    if args.state:
        player.run(1)
        player.emulator.savestate.load_file(str(args.state))
    left = 0
    for i, step in enumerate(steps):
        try:
            player.step(step)
        except OutOfTime:
            left = len(steps) - i
            break
    player.sheet(args.sheet)
    if args.save_state:
        player.emulator.savestate.save_file(str(args.save_state))
    if args.save_sav and not player.emulator.backup.export_file(str(args.save_sav)):
        sys.exit(f"{args.save_sav} could not be written")
    shutil.rmtree(config, ignore_errors=True)
    print(f"\nplayed {player.frames} frames, {len(player.shots)} screenshots in {args.sheet}")
    if left:
        print(f"OUT OF TIME with {left} steps left, from {steps[-left]}")
    sys.stdout.flush()
    # DeSmuME can crash as Python unloads it
    os._exit(1 if left else 0)


if __name__ == "__main__":
    main()
