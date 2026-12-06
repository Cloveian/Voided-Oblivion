#!/usr/bin/env python3
"""Whatever you type on the Voided Oblivion comes out as "this is a voided oblivion keyboard".

Every key press types the next letter of the phrase. When the phrase is finished it
lets go of the keyboard and exits (--loop keeps going, with a space between repeats).
Presses that land within --window seconds of the last counted press (two keys hit
with one finger, or a bounce) count as one letter. Holding several keys is fine.

The tile is grabbed while this runs, so its real keys do nothing. To stop it:
press Esc three times quickly, press Ctrl+C from a different keyboard, or pass --seconds.

Linux only, standard library only. Needs read access to /dev/input/event* and write
access to /dev/uinput (being in the `input` group is enough on most setups).
"""
import argparse
import fcntl
import os
import select
import struct
import sys
import time

PHRASE = "this is a voided oblivion keyboard"

EV_SYN, EV_KEY = 0, 1
KEY_ESC = 1

CODES = {
    "q": 16, "w": 17, "e": 18, "r": 19, "t": 20, "y": 21, "u": 22, "i": 23, "o": 24, "p": 25,
    "a": 30, "s": 31, "d": 32, "f": 33, "g": 34, "h": 35, "j": 36, "k": 37, "l": 38,
    "z": 44, "x": 45, "c": 46, "v": 47, "b": 48, "n": 49, "m": 50,
    " ": 57,
}

EVENT = struct.Struct("llHHi")
EVIOCGRAB = 0x40044590
UI_SET_EVBIT = 0x40045564
UI_SET_KEYBIT = 0x40045565
UI_DEV_CREATE = 0x5501
UI_DEV_DESTROY = 0x5502


class Typer:
    """Decides which letter, if any, a physical key press should produce."""

    def __init__(self, phrase=PHRASE, window=0.03, loop=False):
        self.cycle = phrase + " " if loop else phrase
        self.loop = loop
        self.window = window
        self.i = 0
        self.held = set()
        self.last_counted = -1e9

    def press(self, code, now):
        if code in self.held:
            return None
        self.held.add(code)
        if now - self.last_counted < self.window:
            return None
        self.last_counted = now
        ch = self.cycle[self.i]
        self.i = (self.i + 1) % len(self.cycle) if self.loop else self.i + 1
        return CODES[ch]

    @property
    def done(self):
        return not self.loop and self.i >= len(self.cycle)

    def release(self, code, now):
        self.held.discard(code)


def find_devices(name):
    found = []
    with open("/proc/bus/input/devices") as f:
        blocks = f.read().split("\n\n")
    for b in blocks:
        if f'Name="' not in b or name.lower() not in b.lower():
            continue
        for line in b.splitlines():
            if line.startswith("H: Handlers="):
                for word in line.split():
                    if word.startswith("event"):
                        found.append("/dev/input/" + word)
    return found


def make_uinput():
    ufd = os.open("/dev/uinput", os.O_WRONLY | os.O_NONBLOCK)
    fcntl.ioctl(ufd, UI_SET_EVBIT, EV_KEY)
    for code in CODES.values():
        fcntl.ioctl(ufd, UI_SET_KEYBIT, code)
    dev = struct.pack("80sHHHHI", b"phrase-typer", 0x03, 0x1209, 0x0001, 1, 0) + b"\0" * (256 * 4)
    os.write(ufd, dev)
    fcntl.ioctl(ufd, UI_DEV_CREATE)
    time.sleep(0.2)
    return ufd


def emit(ufd, type_, code, value):
    os.write(ufd, EVENT.pack(0, 0, type_, code, value))


def tap(ufd, code):
    emit(ufd, EV_KEY, code, 1)
    emit(ufd, EV_SYN, 0, 0)
    emit(ufd, EV_KEY, code, 0)
    emit(ufd, EV_SYN, 0, 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--name", default="Voided Oblivion", help="input device name to grab (default: %(default)s)")
    ap.add_argument("--device", action="append", help="grab this /dev/input/eventN instead of searching by name")
    ap.add_argument("--window", type=float, default=0.03, help="presses closer together than this count as one letter, in seconds (default: %(default)s)")
    ap.add_argument("--loop", action="store_true", help="keep going from the start after the phrase ends")
    ap.add_argument("--seconds", type=float, help="stop on its own after this many seconds")
    args = ap.parse_args()

    paths = args.device or find_devices(args.name)
    if not paths:
        sys.exit(f"no input device with {args.name!r} in its name, is the tile plugged in?")

    typer = Typer(window=args.window, loop=args.loop)
    ufd = make_uinput()
    fds = {}
    try:
        for p in paths:
            fd = os.open(p, os.O_RDONLY)
            fcntl.ioctl(fd, EVIOCGRAB, 1)
            fds[fd] = p
        print("grabbed:", ", ".join(fds.values()), "(Esc x3 to stop)", file=sys.stderr)
        deadline = time.monotonic() + args.seconds if args.seconds else None
        esc_times = []
        while True:
            timeout = None if deadline is None else max(0.0, deadline - time.monotonic())
            ready, _, _ = select.select(list(fds), [], [], timeout)
            if not ready:
                break
            for fd in ready:
                data = os.read(fd, EVENT.size * 64)
                for off in range(0, len(data) - EVENT.size + 1, EVENT.size):
                    _, _, etype, code, value = EVENT.unpack_from(data, off)
                    if etype != EV_KEY or value == 2:
                        continue
                    now = time.monotonic()
                    if value == 0:
                        typer.release(code, now)
                        continue
                    if code == KEY_ESC:
                        esc_times = [t for t in esc_times if now - t < 1.5] + [now]
                        if len(esc_times) >= 3:
                            return
                    out = typer.press(code, now)
                    if out is not None:
                        tap(ufd, out)
                        if typer.done:
                            return
    except KeyboardInterrupt:
        pass
    finally:
        for fd in fds:
            try:
                fcntl.ioctl(fd, EVIOCGRAB, 0)
            except OSError:
                pass
            os.close(fd)
        fcntl.ioctl(ufd, UI_DEV_DESTROY)
        os.close(ufd)


if __name__ == "__main__":
    main()
