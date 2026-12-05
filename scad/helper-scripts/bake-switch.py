# /// script
# requires-python = ">=3.11"
# dependencies = ["trimesh", "numpy", "networkx"]
# ///
# usage: uv run scad/helper-scripts/bake-switch.py [release or void_switch.json preset]
#   the Void_Switch sheath, and its stem at key up and key down, as scad/switch-sheath.stl, switch-stem-up.stl and switch-stem-down.stl
#   flipped from Void_Switch's drawing so the cover is the top face at z 0 and the stem comes out of it. Rerun after changing the preset or the Void_Switch code

import json
import re
import sys
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import trimesh

import preset

HERE = Path(__file__).resolve().parent.parent  # scad/
SWITCH = HERE.parent / "deps" / "Void_Switch" / "scad"
PRESET = sys.argv[1] if len(sys.argv) > 1 else "what i printed"


def openscad(out, *args):
    r = subprocess.run(["openscad", "-o", str(out), *args, str(SWITCH / "void_switch.scad")], capture_output=True, text=True)
    if not Path(out).exists():
        raise RuntimeError(r.stderr)
    return r.stderr


def main():
    defs = preset.resolve("switch", PRESET)
    values = preset.values(defs)
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        echo = openscad(tmp / "body.stl", *defs, "-D", 'RENDER=["body"]')
        height = float(re.search(r"BODY_HEIGHT: ([\d.]+)", echo).group(1))
        openscad(tmp / "keyup.stl", *defs, "-D", 'RENDER=["visualize_keyup"]')
        openscad(tmp / "keydown.stl", *defs, "-D", 'RENDER=["visualize_keydown"]')
        up, down = trimesh.load(tmp / "keyup.stl"), trimesh.load(tmp / "keydown.stl")
    chassis = preset.values(preset.resolve("chassis", PRESET)) if PRESET in json.loads(preset.RELEASES.read_text()) else {}
    top = float(chassis.get("TOP_HEIGHT") or re.search(r"^TOP_HEIGHT = ([\d.]+);", (HERE / "chassis.scad").read_text(), re.M).group(1))
    if abs(height - top) > 0.05:
        print(f"warning: sheath is {height} mm tall, TOP_HEIGHT is {top}")

    # the text marks on the sheath come out as slivers
    sheath, stem = sorted((p for p in up.split(only_watertight=False) if len(p.faces) > 20), key=lambda p: abs(p.volume), reverse=True)
    # key down is the stem pushed in by the travel plus the magnet wall, less half the magnet tolerance (void_switch.scad)
    push = float(values["TOTAL_TRAVEL"]) + float(values["MAGNET_WALL_THICKNESS"]) - float(values["MAGNET_TOLERANCE"]) / 2
    # the key down drawing has the stem's low end where the key up one's is, pushed in
    print(f"stem low end {stem.bounds[0][2]:.3f} + {push:.3f} push, key down drawing's is {down.bounds[0][2]:.3f}")
    # turned over about y, x runs the other way and z is down
    flip = np.diag([-1.0, 1.0, -1.0, 1.0])
    for name, part, dz in (("sheath", sheath, 0), ("stem-up", stem, 0), ("stem-down", stem, push)):
        part = part.copy()
        part.apply_translation([0, 0, dz])
        part.apply_transform(flip)
        part.export(HERE / f"switch-{name}.stl")
        print(f"switch-{name}.stl z {part.bounds[0][2]:.2f} to {part.bounds[1][2]:.2f}")


if __name__ == "__main__":
    main()
