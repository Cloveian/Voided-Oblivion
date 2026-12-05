use <outline.scad>
include <parts.scad>
include <magnet-insert.scad>
include <bottom-art.scad>
// generated, rerun bake-pockets.py after changing parts.scad, the sheaths or pogo pins
use <pockets.scad>
// generated, rerun bake-gasket.py after changing anything the bottom of the top cuts
use <gasket.scad>
use <../deps/Void_Switch/scad/sheath_negative.scad>

RENDER = "top"; // [top, bottom, bottom deep, bottom shallow, bottom colours, insert, top with inserts, insert middle, top with pcb, top with key up, top with key down, gasket]
SHOW_PCB = true; // pcb in the key up and key down renders

// BODY_HEIGHT echoed by Void_Switch/scad/void_switch.scad (8.4 at TOTAL_TRAVEL = 2)
TOP_HEIGHT = 8.4; // [4:0.01:15]
// DIN 965 M2 head is 1.2 tall
BOTTOM_HEIGHT = 1; // [0.4:0.01:5]
// through holes in the four corners that the rubber feet sit in
FOOT_HOLE_D = 5; // [0:0.01:10]
// hole centre from the board edges
FOOT_HOLE_INSET = 4; // [3:0.1:15]
// swirl and name cut into the outside of the bottom (graphics/bottom-art.svg, size and text are in bake-art.py), 0 for a plain one
BOTTOM_ART_DEPTH = 0.4; // [0:0.05:1]
// the emoticons from the pcb, shallower than the swirl so they read as another level. 0 for none
BOTTOM_EMOTICON_DEPTH = 0.2; // [0:0.05:1]
POGO_HEIGHT = 2.5; // [0:0.01:5]
// TPU between the pcb and the top, the bottom of the top with the islands gone
GASKET_HEIGHT = 0.6; // [0.1:0.05:2]
// 45 on the top outside rim, size along each face
TOP_CHAMFER = 1; // [0:0.01:3]
// radius on both creases of the chamfer, capped at 1.71 * TOP_CHAMFER
TOP_CHAMFER_FILLET = 0.5; // [0:0.01:5]
// per side, on top of the courtyard
POGO_TOLERANCE = 0.2; // [0:0.01:1]

// tile to tile magnets, N52, rows alternate NS/SN
// rows, cols on the first and last 19.05 slot of each edge, 0 for none
EDGE_MAGNET_OUTER = [2, 3];
// rows, cols in the middle of each edge. on the left and right it lands on the screws at y 57.15
EDGE_MAGNET_MIDDLE = [0, 0];EDGE_MAGNET_DIAMETER = 3; // [1:0.01:6]
// along its axis, into the edge
EDGE_MAGNET_HEIGHT = 2; // [0.5:0.01:5]
// on the diameter
EDGE_MAGNET_TOLERANCE = 0.2; // [0:0.01:1]
// TPU over the magnet face, per tile so the gap between two tiles is double
EDGE_MAGNET_CAP = 0.1; // [0:0.01:0.5]
// gap between neighbouring magnets, 0 = touching
EDGE_MAGNET_SPACING = 0; // [0:0.01:4]
// radius on the notches between magnets, 0 = sharp
EDGE_MAGNET_SMOOTH = 1; // [0:0.01:3]
// diameter of the TPU post where four magnets meet, 0 = none. 3 mm magnets leave 1.04 there, keep a ring around it
EDGE_MAGNET_POST = 0.6; // [0:0.01:2]

// 72D TPU insert holding one magnet group, slides into the top from the PCB side
// dovetail, narrow at the edge face so the magnet pull can't drag it out. degrees off the edge normal
INSERT_FLARE = 15; // [0:1:30]
// TPU around the outer magnets along the edge, the rest of the insert height is split top and bottom
INSERT_WALL = 0.8; // [0.4:0.01:2]
// PETG left over the slot on the top face
INSERT_ROOF = 0.4; // [0.2:0.01:1]
// open behind the magnet, the back of the slot closes it
INSERT_BACK = 0.2; // [0:0.01:1]
// per side, slot over insert. below INSERT_SLOT_TOLERANCE the insert grows to close the gap, the slot stays
INSERT_TOLERANCE = 0.1; // [0:0.01:0.4]
// what the slots in the chassis were cut with, keep it at what was printed so only the insert changes
INSERT_SLOT_TOLERANCE = 0.1; // [0:0.01:0.4]
// shaved off the magnet face of the insert, its sides keep the width they had so the flare wedges it back that far. the skin stays EDGE_MAGNET_CAP, the pocket gets this much shallower
INSERT_INSET = 0; // [0:0.01:0.3]
// chamfer on the two back corners of the dovetail (75 at the default flare), along each side
INSERT_CHAMFER = 0.8; // [0:0.01:1.5]

SCREW_BOSS_D = 4.3; // [2:0.01:8]
SCREW_PILOT_D = 1.7; // [1:0.01:3]
// From the PCB side; M2x8 countersunk leaves 5.2 in the top after the bottom and PCB
SCREW_HOLE_DEPTH = 6; // [1:0.01:10]
SCREW_CLEARANCE_D = 2.2; // [1.5:0.01:3]
SCREW_HEAD_D = 3.8; // [2:0.01:6]

// Copy from void_switch.scad (must match the switches being printed)
MAGNET_DIAMETER = 3; // [3:1:5]
MAGNET_WALL_THICKNESS = 0.5; // [0.1:0.01:2]
STEM_DIAMETER = 4.75; // [3:0.01:8]
SHEATH_LENGTH = 0.1; // [0:0.01:2]
SHEATH_TOLERANCE = 0.15; // [0:0.01:0.5]
STEM_TOLERANCE = 0.06; // [0.01:0.01:0.3]
SHEATH_CLIP_WIDTH = 1.5; // [0.5:0.01:3]
SHEATH_WALL_THICKNESS = 1.2; // [0.4:0.01:3]

// Undercut under the top skin so the side pips snap under it, same as LEDGE in sheath_negative_thick_thin.scad
// COVER_THICKNESS in void_switch.scad, the skin left on the top face at the pocket wall
SHEATH_SKIN = 0.5; // [0.2:0.01:2]
// the rest of the top stands this much taller than the sheath top, so the sheath sits in a recess and the ledge ends up this far under the top face
SHEATH_LEDGE_DROP = 0.8; // [0:0.01:2]
// recess past the hole wall, on every side
SHEATH_RECESS_MARGIN = 1; // [0:0.01:3]
// how far the side pips stick out
SHEATH_CLIP_HEIGHT = 0.5; // [0:0.01:2]
// per pip, past the clip height
SHEATH_CLIP_TOLERANCE = 0.25; // [0:0.01:1]
// total, on top of the pips' room
SHEATH_UNDERCUT_EXTRA = 0; // [0:0.01:3]
// per side, how far the undercut under the skin goes past the magnet holder
MAGNET_UNDERCUT_EXTRA = 0.75; // [0:0.01:3]
// PETG left between the undercut and the edge magnet slots
SHEATH_UNDERCUT_WALL = 0.8; // [0.4:0.01:2]

KEY_UNIT = 19.05;
COLUMNS = 5;
ROWS = 6;

$fn = 32;

module through(height) {
    translate([0, 0, -0.01]) linear_extrude(height + 0.02) children();
}

module pogo_cutouts() {
    offset(delta = POGO_TOLERANCE) pogo_pins();
}

// inset of the rim at depth h below the top face, s=0 on the side.
// fillet centres at (f, c + f(√2-1)) and (c + f(√2-1), f), each touches the chamfer f(1 - 1/√2) along from the crease
function rim_inset(h, c, f) =
    let(k = f * (sqrt(2) - 1), t = f * (1 - 1 / sqrt(2)))
    h >= c + k ? 0
    : h >= c - t ? f - sqrt(max(0, f * f - pow(h - (c + k), 2)))
    : h >= t ? c - h
    : c + k - sqrt(max(0, f * f - pow(h - f, 2)));

// TOP_HEIGHT is the sheath top, the rest of the top is taller by SHEATH_LEDGE_DROP
function body_height() = TOP_HEIGHT + SHEATH_LEDGE_DROP;

// the board is convex, so a hull of inset slices is the chamfered block
module top_body() {
    c = TOP_CHAMFER;
    f = min(TOP_CHAMFER_FILLET, c / (2 - sqrt(2)));
    k = f * (sqrt(2) - 1);
    // slices by angle round both 45 degree arcs, the hull draws the flat between them
    n = 8;
    hs = concat([for (i = [0:n]) f - f * cos(45 * i / n)], [for (i = [0:n]) c + k - f * sin(45 * (n - i) / n)]);
    if (c <= 0) linear_extrude(body_height()) board();
    else hull() {
        linear_extrude(body_height() - c - k) board();
        for (h = hs)
            translate([0, 0, body_height() - h - 0.001]) linear_extrude(0.001) offset(r = -rim_inset(h, c, f)) board();
    }
}

/* replaced by magnet-insert.scad
// teardrop, the point goes toward the PCB which is up when the top prints face down
module magnet_hole() {
    d = EDGE_MAGNET_DIAMETER + EDGE_MAGNET_TOLERANCE;
    // tip where the two roof lines meet
    hull() {
        circle(d = d);
        translate([0, -d / 2 / cos(EDGE_MAGNET_TEARDROP)]) square(0.01, center = true);
    }
}

// in an edge with +y pointing out, u along the edge from its middle
module magnet_group(rows, cols, u) {
    d = EDGE_MAGNET_DIAMETER + EDGE_MAGNET_TOLERANCE;
    pitch = d + EDGE_MAGNET_SPACING;
    top = TOP_HEIGHT - EDGE_MAGNET_TOP - d / 2;
    left = u - (cols - 1) / 2 * pitch;
    smooth = EDGE_MAGNET_OPEN ? EDGE_MAGNET_SMOOTH : 0;
    translate([0, 0.01, 0]) rotate([90, 0, 0]) linear_extrude(EDGE_MAGNET_HEIGHT + EDGE_MAGNET_CAP + 0.01)
        offset(r = -smooth) offset(r = smooth) {
            for (r = [0:rows - 1], c = [0:cols - 1])
                translate([left + c * pitch, top - r * pitch]) magnet_hole();
            if (EDGE_MAGNET_OPEN) group_middle(rows, cols, left, top, d, pitch);
        }
}

// everything between the hole centres. the bottom stays a V between teardrops,
// straight across would be a flat roof once it's printed face down
module group_middle(rows, cols, left, top, d, pitch) {
    right = left + (cols - 1) * pitch;
    bottom = top - (rows - 1) * pitch;
    tip = bottom - d / 2 / cos(EDGE_MAGNET_TEARDROP);
    // where neighbouring roof lines cross, kept under the centre line (only steeper)
    meet = min(tip + pitch / 2 * tan(EDGE_MAGNET_TEARDROP), bottom);
    vs = [for (c = [cols - 1:-1:0]) each concat([[left + c * pitch, tip]], c > 0 ? [[left + (c - 0.5) * pitch, meet]] : [])];
    polygon(concat([[left, top], [right, top], [right, bottom]], vs, [[left, bottom]]));
}
*/

// children sit at each magnet group, with $rows and $cols set
module edge_groups() {
    w = COLUMNS * KEY_UNIT;
    h = ROWS * KEY_UNIT;
    // [rows, cols, t], t 0 = first slot, 0.5 = middle, 1 = last slot
    groups = [
        for (g = [[EDGE_MAGNET_OUTER, 0], [EDGE_MAGNET_MIDDLE, 0.5], [EDGE_MAGNET_OUTER, 1]])
            if (g[0][0] > 0 && g[0][1] > 0) [g[0][0], g[0][1], g[1]]
    ];
    // [middle, turn so +y points out, length]
    for (e = [[[w / 2, 0], 180, w], [[w / 2, h], 0, w], [[0, h / 2], 90, h], [[w, h / 2], -90, h]])
        translate(e[0]) rotate([0, 0, e[1]])
            for (g = groups)
                translate([(g[2] - 0.5) * (e[2] - KEY_UNIT), 0, 0]) {
                    $rows = g[0];
                    $cols = g[1];
                    children();
                }
}

module edge_magnets() {
    edge_groups() magnet_slot($cols, body_height() - INSERT_ROOF);
}

module edge_inserts() {
    edge_groups() magnet_insert($rows, $cols, body_height() - INSERT_ROOF);
}

/* replaced by bake-pockets.py
MIN_WALL = 0.8;
NECK = 2.5;
KEEP = 3;

// Closing fills every gap narrower than gap
module closing(gap) {
    offset(delta = -gap / 2) offset(delta = gap / 2) children();
}

module sheath_outlines() {
    projection(cut = true) sheaths();
}

// The intersection keeps the fill to gaps that touch a pocket so sheath clips elsewhere survive
module closed(level, gap) {
    intersection() {
        closing(gap) {
            cut(level);
            sheath_outlines();
            difference() {
                offset(delta = gap) board();
                board();
            }
        }
        offset(delta = gap) cut(level);
    }
}

// Plus everything it walls in. The rest of each layer reaches the board edge so it never gets filled
module walled(level, gap) {
    fill() {
        closed(level, gap);
        sheath_outlines();
    }
}

// The ones with no room for a KEEP square
module small() {
    difference() {
        children();
        offset(delta = KEEP / 2) offset(delta = -KEEP / 2) children();
    }
}

// Islands, and the small hanging pieces along with their neck
module printable(level) {
    difference() {
        union() {
            walled(level, MIN_WALL);
            intersection() {
                walled(level, NECK);
                // pieces on a neck under NECK
                offset(delta = NECK) small() difference() {
                    walled(level, NECK);
                    closed(level, NECK);
                    sheath_outlines();
                }
            }
        }
        // cut by sheaths() in 3D, keeps the slabs light. 0.01 overlap or a 0 mm skin is left
        offset(delta = -0.01) sheath_outlines();
    }
}

module pockets() {
    for (level = [LAYER_HEIGHT : LAYER_HEIGHT : TOP_HEIGHT])
        translate([0, 0, level - LAYER_HEIGHT - 0.01])
            linear_extrude(LAYER_HEIGHT + 0.02) printable(level);
}
*/

// children are the pocket outline in 2D, z centred on the top like the sheaths. Flat ceiling is the ledge
module ledge_pocket() {
    ledge = TOP_HEIGHT / 2 - SHEATH_SKIN;
    translate([0, 0, -TOP_HEIGHT / 2 - 0.01]) linear_extrude(ledge + TOP_HEIGHT / 2 + 0.01) children();
}

// The sheath module puts the magnet at (-,-); the hall sensors are at (+,-)
module sheath_hole() {
    rotate([0, 0, 90])
        void_sheath_negative(MAGNET_DIAMETER, MAGNET_WALL_THICKNESS, TOP_HEIGHT, STEM_DIAMETER,
            SHEATH_LENGTH, SHEATH_TOLERANCE, STEM_TOLERANCE, SHEATH_CLIP_WIDTH);
}

// pip pocket, x along the sheath and y across the two pip faces. Lines up with void_sheath_negative()
function pip_width() = STEM_DIAMETER + SHEATH_WALL_THICKNESS * 2;
function pip_length() = pip_width() + SHEATH_TOLERANCE * 2;
function pip_wide() = pip_length() + 2 * (SHEATH_CLIP_HEIGHT + SHEATH_CLIP_TOLERANCE) + SHEATH_UNDERCUT_EXTRA;
function pip_shift() = (5.35 / 2 - SHEATH_WALL_THICKNESS / 2) * 1.45 + STEM_TOLERANCE * 1.5; // 5.35 whatever STEM_DIAMETER is, same as the library
module pip_frame() rotate([0, 0, 45]) translate([-pip_length() / 2 + pip_shift(), 0, 0]) children();
// sheath hole at mid height, the magnet holder bulges out of the -x end
module pip_hole_2d() {
    translate([pip_length() / 2 - pip_shift(), 0]) rotate(-45) projection(cut = true)
        void_sheath_negative(MAGNET_DIAMETER, MAGNET_WALL_THICKNESS, TOP_HEIGHT, STEM_DIAMETER,
            SHEATH_LENGTH, SHEATH_TOLERANCE, STEM_TOLERANCE, SHEATH_CLIP_WIDTH);
}

// the raised top cut back to TOP_HEIGHT, SHEATH_RECESS_MARGIN past the two pip faces, flush with the hole at the back, straight lines from the shoulders to the end of the magnet holder
module sheath_recess() {
    base = TOP_HEIGHT / 2;
    side = pip_length() / 2 + SHEATH_RECESS_MARGIN;
    if (SHEATH_LEDGE_DROP > 0)
        pip_frame() translate([0, 0, base - 0.01]) linear_extrude(SHEATH_LEDGE_DROP + 0.12) hull() {
            translate([-pip_length() / 2, -side]) square([pip_length(), side * 2]);
            pip_hole_2d();
        }
}

// Wider on the two pip faces from the PCB side up to the ledge, carried round the magnet holder in straight lines.
module sheath_undercut() {
    pip_frame() ledge_pocket() {
        // nothing past the hole on the end opposite the magnet
        intersection() {
            hull() {
                translate([-pip_length() / 2, -pip_wide() / 2]) square([pip_length(), pip_wide()]);
                offset(delta = MAGNET_UNDERCUT_EXTRA) pip_hole_2d();
            }
            translate([-50, -50]) square([50 + pip_length() / 2, 100]);
        }
    }
}

module sheaths() {
    for (c = [0:COLUMNS - 1], r = [0:ROWS - 1])
        translate([(c + 0.5) * KEY_UNIT, (r + 0.5) * KEY_UNIT, TOP_HEIGHT / 2]) sheath_hole();
    // the magnet end of the undercut gets close to the slots of the keys by the edge, the recess too
    difference() {
        for (c = [0:COLUMNS - 1], r = [0:ROWS - 1])
            translate([(c + 0.5) * KEY_UNIT, (r + 0.5) * KEY_UNIT, TOP_HEIGHT / 2]) {
                rotate([0, 0, 90]) { sheath_undercut(); sheath_recess(); }
            }
        linear_extrude(TOP_HEIGHT * 4, center = true) offset(delta = SHEATH_UNDERCUT_WALL) projection() edge_magnets();
    }
}

// from bake-pcb.py, board top on z 0 where the top sits on it, x and y the same as the board outline
module pcb() translate([0, 114.3, -1.6]) import("pcb.stl");

// from bake-switch.py, the top face on TOP_HEIGHT
module switches(file) {
    for (c = [0:COLUMNS - 1], r = [0:ROWS - 1])
        translate([(c + 0.5) * KEY_UNIT, (r + 0.5) * KEY_UNIT, TOP_HEIGHT]) import(file);
}

module top() {
    difference() {
        union() {
            difference() {
                top_body();
                usb_cavity();
                pockets();
                sheaths();
                through(POGO_HEIGHT + POCKET_CLEARANCE) pogo_cutouts();
            }
            // the ones by the edge would stand up out of the chamfer
            intersection() {
                for (p = screw_hole_centres())
                    translate(p) cylinder(d = SCREW_BOSS_D, h = body_height());
                top_body();
            }
        }
        for (p = screw_hole_centres())
            translate(p) through(SCREW_HOLE_DEPTH) circle(d = SCREW_PILOT_D);
        // after the bosses, a boss by the edge would fill them back in
        edge_magnets();
    }
}

module bottom() {
    countersink_depth = (SCREW_HEAD_D - SCREW_CLEARANCE_D) / 2;
    difference() {
        linear_extrude(BOTTOM_HEIGHT) board();
        for (p = bottom_screw_centres()) translate(p) {
            through(BOTTOM_HEIGHT) circle(d = SCREW_CLEARANCE_D);
            translate([0, 0, -0.01])
                cylinder(d1 = SCREW_HEAD_D, d2 = SCREW_CLEARANCE_D, h = countersink_depth + 0.01);
        }
        if (FOOT_HOLE_D > 0)
            for (x = [FOOT_HOLE_INSET, 95.25 - FOOT_HOLE_INSET], y = [FOOT_HOLE_INSET, 114.3 - FOOT_HOLE_INSET])
                translate([x, y]) through(BOTTOM_HEIGHT) circle(d = FOOT_HOLE_D);
        bottom_art();
    }
}

// the art filling the cuts in the bottom exactly, for a multicolour print
module bottom_fill_deep() intersection() { linear_extrude(BOTTOM_HEIGHT) board(); bottom_art_deep(); }
module bottom_fill_shallow() intersection() { linear_extrude(BOTTOM_HEIGHT) board(); bottom_art_shallow(); }

if (RENDER == "top") top();
else if (RENDER == "bottom") bottom();
else if (RENDER == "bottom deep") bottom_fill_deep();
else if (RENDER == "bottom shallow") bottom_fill_shallow();
else if (RENDER == "bottom colours") {
    color("white") bottom();
    color("black") bottom_fill_deep();
    color("red") bottom_fill_shallow();
}
else if (RENDER == "top with inserts") {
    top();
    color("orange") edge_inserts();
}
else if (RENDER == "top with pcb") {
    color("white", 0.4) top();
    color("seagreen") pcb();
}
else if (RENDER == "top with key up") {
    color("white", 0.4) top();
    color("lime") switches("switch-keyup.stl");
    if (SHOW_PCB) color("seagreen") pcb();
}
else if (RENDER == "top with key down") {
    color("white", 0.4) top();
    color("red") switches("switch-keydown.stl");
    if (SHOW_PCB) color("seagreen") pcb();
}
else if (RENDER == "gasket") gasket(GASKET_HEIGHT);
else if (RENDER == "insert") magnet_insert(EDGE_MAGNET_OUTER[0], EDGE_MAGNET_OUTER[1], body_height() - INSERT_ROOF);
else if (RENDER == "insert middle") magnet_insert(EDGE_MAGNET_MIDDLE[0], EDGE_MAGNET_MIDDLE[1], body_height() - INSERT_ROOF);
