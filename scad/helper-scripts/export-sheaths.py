# usage: python3 scad/helper-scripts/export-sheaths.py [preset] [out folder]
#   one stl per key in SHEATH_CUTS (sheath-cuts.scad), sheath-c<col>r<row>.stl, rendered from sheath-cut.scad with the Void_Switch preset (what i printed, here)

import re
import subprocess
import sys
from pathlib import Path

import preset

HERE = Path(__file__).resolve().parent.parent  # scad/


def export(name, folder):
    defines = preset.resolve("switch", name)
    cuts = (HERE / "sheath-cuts.scad").read_text()
    keys = sorted(set(re.findall(r"^\s*\[(\d+), (\d+),", cuts, re.M)))
    for c, r in keys:
        out = Path(folder) / f"sheath-c{c}r{r}.stl"
        res = subprocess.run(["openscad", "-o", str(out), *defines, "-D", f"CUT_COL={c}", "-D", f"CUT_ROW={r}", str(HERE / "sheath-cut.scad")], capture_output=True, text=True)
        if not out.exists():
            raise RuntimeError(res.stderr)
        print(f"wrote {out.name}")
    return len(keys)


if __name__ == "__main__":
    export(sys.argv[1] if len(sys.argv) > 1 else "what i printed", sys.argv[2] if len(sys.argv) > 2 else HERE)
