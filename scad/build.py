# usage: python3 scad/build.py [preset] [out folder] [--fetch] [--publish] [--previews]
#   every part to print as an stl in stl/<preset>/ (not in git), from the release of that name in releases.json (a preset of that name in each tool's own json if there is no release)
#   --publish writes to stl/pregenerated/<preset>/ instead, the finished files that are in git for download. Only for a release that is done
#   --fetch builds from the Void_Switch and keycap_playground commits the release pins (deps.py), without it from the repos next to this one
#   --previews also bakes what the key up, key down and gasket renders in chassis.scad use. pcb.stl is kept in git, helper-scripts/bake-pcb.py remakes it
#   rebakes pockets.scad for the preset and graphics/bottom-art.svg first, neither is kept in git, the chassis needs them. The gasket is left out

import subprocess
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "helper-scripts"))
import deps  # noqa: E402
import preset  # noqa: E402

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
HELPERS = HERE / "helper-scripts"
SWITCH = ROOT / "deps" / "Void_Switch" / "scad"
KEYCAP = ROOT / "deps" / "keycap_playground"
ARGS = [a for a in sys.argv[1:] if not a.startswith("--")]
NAME = ARGS[0] if ARGS else "v0.0.1"
FOLDER = Path(ARGS[1]) if len(ARGS) > 1 else ROOT / "stl" / ("pregenerated" if "--publish" in sys.argv else "") / NAME


def openscad(out, scad, *args):
    r = subprocess.run(["openscad", "-o", str(out), *args, str(scad)], capture_output=True, text=True)
    if not Path(out).exists():
        raise RuntimeError(f"{out.name}:\n{r.stderr}")
    print(f"  {out.name}")


def uv(script, *args):
    subprocess.run(["uv", "run", str(HELPERS / script), *args], check=True, capture_output=True)


def main():
    deps.ensure(NAME, "--fetch" in sys.argv)
    FOLDER.mkdir(parents=True, exist_ok=True)

    print("baking art")
    uv("bake-art.py")

    if "--previews" in sys.argv:
        print("baking previews")
        uv("bake-switch.py", NAME)
        uv("bake-gasket.py", NAME)

    print("baking pockets")
    uv("bake-pockets.py", NAME)

    chassis = preset.resolve("chassis", NAME, skip=("RENDER",))
    print("chassis")
    parts = ["top", "bottom", "insert"]
    # the middle insert is empty with no middle group
    if "EDGE_MAGNET_MIDDLE=[0, 0]" not in chassis:
        parts.append("insert middle")
    for part in parts:
        openscad(FOLDER / f"chassis-{part.replace(' ', '-')}.stl", HERE / "chassis.scad", *chassis, "-D", f'RENDER="{part}"')

    # the bottom as plate, deep art and shallow art, three objects in one 3mf for a multicolour printer
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)
        for body in ("bottom", "bottom deep", "bottom shallow"):
            openscad(tmp / f"{body.replace(' ', '-')}.stl", HERE / "chassis.scad", *chassis, "-D", f'RENDER="{body}"')
        uv("bottom-3mf.py", *(str(tmp / f"{n}.stl") for n in ("bottom", "bottom-deep", "bottom-shallow")), str(FOLDER / "chassis-bottom-colours.3mf"))

    print("switch")
    switch = preset.resolve("switch", NAME)
    openscad(FOLDER / "sheath.stl", SWITCH / "void_switch.scad", *switch, "-D", 'RENDER=["sheath"]')
    openscad(FOLDER / "stem.stl", SWITCH / "void_switch.scad", *switch, "-D", 'RENDER=["stem"]')
    preset.load("export-sheaths").export(NAME, FOLDER)

    print("keycap")
    openscad(FOLDER / "keycap.stl", KEYCAP / "keycap_playground.scad", *preset.resolve("keycap", NAME), "-D", 'RENDER=["keycap","stem"]')


if __name__ == "__main__":
    main()
