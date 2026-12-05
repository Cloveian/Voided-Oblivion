# /// script
# requires-python = ">=3.11"
# dependencies = ["shapely>=2", "numpy", "svgelements"]
# ///
# usage: uv run scad/helper-scripts/bake-art.py
#   the bottom plate art as one svg, graphics/bottom-art.svg, read from below like the back of the pcb
#   "deep" is the spiral with the emoticons cut out of it plus the handwritten name (graphics/name-source.svg), "shallow" is the emoticons
#   the spiral is the pcb silk's vortex.py with a min line and gap for the nozzle. rerun after changing anything here

import re
import xml.etree.ElementTree as ET
from pathlib import Path

import numpy as np
import preset
from shapely import LineString, Point, Polygon, affinity, union_all
from svgelements import SVG
from svgelements import Path as SvgPath

HERE = Path(__file__).resolve().parent.parent  # scad/
GRAPHICS = HERE.parent / "graphics"
OUT = GRAPHICS / "bottom-art.svg"

BOARD = (95.25, 114.3)
MIDDLE = (BOARD[0] / 2, BOARD[1] / 2)

# the spiral, blades along a log spiral that taper to a tip
SPIRAL_R = 43  # mm, outermost blade
KW = 0.02  # head half width as a fraction of its radius
TAIL = 55  # blade length, degrees
GAP = 4  # degrees from a tip to the next blade's head
SHRINK = 0.11  # radius lost per turn
OFFSET = 125  # degrees
MIN_LINE = 0.4  # mm, a tip is this wide. 0.25 nozzle
MIN_GAP = 0.4  # mm between lines
BLADE_STEPS = 48

# emoticons sit where they are on the pcb, spread out from the old swirl middle by this
OLD_MIDDLE = (BOARD[0] - 46.9415, 56.7975)
EMOTICON_GROW = 1.5
EMOTICON_STROKE = 0.7  # mm, line width on the plate
EMOTICON_CLEAR = 0.4  # mm of void kept off the strokes
# nudges by group label, in the svg's y down, after the grow
MOVE = {"OwO": (0, 2), ">///<": (3.9, 6.8)}
SAMPLE = 0.05  # mm between points along a curve

SCREW_MARGIN = 0.8  # mm of plate left round a countersink or foot hole that the art keeps out of

# the name is handwritten in graphics/name-source.svg, strokes cut as wide as they are drawn

# bake.sub and bake.pieces live in bake-pockets.py
bake = preset.load("bake-pockets")


def scad_number(name):
    return float(re.search(rf"^{name} = ([\d.]+);", (HERE / "chassis.scad").read_text(), re.M).group(1))


def spiral():
    # vortex.py's blades, the stroke is a buffer here
    b = -np.log(1 - SHRINK) / (2 * np.pi)
    step = np.radians(TAIL + GAP)
    need = MIN_LINE + MIN_GAP
    r_min = max(need / (SHRINK - 2 * KW), need / np.radians(GAP))
    turns = np.log(SPIRAL_R / r_min) / b
    blades = []
    for i in range(int(turns / step)):
        ts = np.linspace(0, 1, BLADE_STEPS)
        theta = i * step + ts * np.radians(TAIL)
        angle = theta + np.radians(OFFSET)
        r = SPIRAL_R * np.exp(-b * theta)
        radial = np.stack([np.cos(angle), np.sin(angle)], axis=1)
        spine = MIDDLE + radial * r[:, None]
        width = KW * r[0] * np.cos(ts * np.pi / 2)
        width[-1] = 0
        outer = spine + radial * width[:, None]
        inner = spine - radial * width[:, None]
        # round head, a half circle back along the spine
        tangent = (spine[1] - spine[0]) / np.linalg.norm(spine[1] - spine[0])
        cap = [spine[0] + width[0] * (np.sin(s) * radial[0] - np.cos(s) * tangent) for s in np.radians(np.linspace(-90, 90, 16))]
        blades.append(Polygon([*cap, *outer[1:], *inner[::-1][1:-1]]).buffer(MIN_LINE / 2, quad_segs=8))
    print(f"spiral: eye r {r_min:.1f} mm, {len(blades)} blades, {turns / (2 * np.pi):.1f} turns")
    return union_all(blades)


def emoticons():
    # the hand drawn strokes from the inkscape file, board coords. Strokes are drawn at what the plate needs, the dots are fills
    source = GRAPHICS / "emoticons-source.svg"
    # each path's emoticon, by the label on its group
    ns = {"svg": "http://www.w3.org/2000/svg"}
    label = "{http://www.inkscape.org/namespaces/inkscape}label"
    names = {p.get("id"): g.get(label) for g in ET.parse(source).iterfind(".//svg:g", ns) for p in g.iterfind(".//svg:path", ns)}
    parts = {}
    # ppi 25.4 so a user unit stays a mm
    for e in SVG.parse(source, reify=True, ppi=25.4).elements():
        if not isinstance(e, SvgPath):
            continue
        for sub in e.as_subpaths():
            sub = SvgPath(sub)
            pts = sub.npoint(np.linspace(0, 1, max(int(sub.length() / SAMPLE) + 2, 8)))
            parts.setdefault(names.get(e.id), []).append(Polygon(pts).buffer(0) if e.fill.value is not None else LineString(pts))
    faces = []
    for name, geoms in parts.items():
        g = affinity.scale(union_all(geoms), EMOTICON_GROW, EMOTICON_GROW, origin=OLD_MIDDLE)
        dx, dy = MOVE.get(name, (0, 0))
        faces.append(affinity.translate(g, MIDDLE[0] - OLD_MIDDLE[0] + dx, MIDDLE[1] - OLD_MIDDLE[1] + dy))
    return union_all(faces).buffer(EMOTICON_STROKE / 2, quad_segs=6)


def keep_out():
    # screw countersinks and the feet holes, board coords y down
    outline = (HERE / "outline.scad").read_text()
    screws = re.search(r"function screw_hole_centres\(\) = \[(.*?)\];", outline, re.S).group(1)
    holes = re.findall(r"\[([-\d.]+),([-\d.]+)\]", screws)
    # only the bottom plate's holes cut through the art
    keep = [int(i) for i in re.search(r"BOTTOM_SCREWS = \[(.*?)\];", outline).group(1).split(",")]
    spots = [(float(holes[i][0]), BOARD[1] - float(holes[i][1]), scad_number("SCREW_HEAD_D") / 2) for i in keep]
    inset, d = scad_number("FOOT_HOLE_INSET"), scad_number("FOOT_HOLE_D")
    spots += [(x, y, d / 2) for x in (inset, BOARD[0] - inset) for y in (inset, BOARD[1] - inset)]
    return union_all([Point(x, y).buffer(r + SCREW_MARGIN) for x, y, r in spots])


def arc(cx, cy, rx, ry, a0, a1):
    a = np.radians(np.linspace(a0, a1, 32))
    return list(zip(cx + rx * np.cos(a), cy + ry * np.sin(a)))


def name():
    # the handwritten strokes from the inkscape file, already in the svg's orientation. reify applies their transforms and scales the widths
    shapes = []
    for e in SVG.parse(GRAPHICS / "name-source.svg", reify=True, ppi=25.4).elements():
        if not isinstance(e, SvgPath):
            continue
        for sub in e.as_subpaths():
            sub = SvgPath(sub)
            pts = sub.npoint(np.linspace(0, 1, max(int(sub.length() / SAMPLE) + 2, 8)))
            shapes.append(LineString(pts).buffer(e.stroke_width / 2, quad_segs=6))
    print(f"name: {len(shapes)} strokes")
    return union_all(shapes)


def path(g):
    out = []
    for p in bake.pieces(g.simplify(0.001)):
        for ring in [p.exterior, *p.interiors]:
            out.append("M" + " L".join(f"{x:.3f},{y:.3f}" for x, y in list(ring.coords)[:-1]) + " Z")
    return " ".join(out)


def main():
    # from below, x runs the other way. The emoticons are drawn that way already
    def flip(g):
        return affinity.scale(g, -1, 1, origin=(BOARD[0] / 2, 0))

    faces = emoticons()
    away = flip(keep_out())
    # cutting the emoticons out leaves slivers, opening by half a line drops what's narrower
    r = MIN_LINE / 2 - 0.01
    deep = bake.sub(flip(spiral()), faces.buffer(EMOTICON_CLEAR), away).buffer(-r).buffer(r)
    deep = bake.sub(deep.union(name()), away)
    shallow = bake.sub(faces, away)

    w, h = BOARD
    OUT.write_text(
        f'<?xml version="1.0" encoding="UTF-8"?>\n'
        f"<!-- generated by bake-art.py, don't edit. Orientation: back (reads as seen looking at the back of the board). 1 SVG user unit = 1 mm -->\n"
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}mm" height="{h}mm" viewBox="0 0 {w} {h}">\n'
        f'  <path id="deep" fill="#000" fill-rule="evenodd" d="{path(deep)}"/>\n'
        f'  <path id="shallow" fill="#c00" fill-rule="evenodd" d="{path(shallow)}"/>\n'
        f"</svg>\n"
    )
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
