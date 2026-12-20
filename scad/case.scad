use <outline.scad>

// base and lid of the carry case, the board lies keys up. Frame as chassis.scad, x right, y up, origin lower-left of the board, z 0 is the case's outer floor
RENDER = "base"; // [base, lid, preview open, preview closed]

// from the release
BOTTOM_HEIGHT = 1.2;
PCB_THICKNESS = 1.6;
TOP_HEIGHT = 8.9;
// keycap tops over the chassis top face with the keys up, an estimate from the stem and keycap models
KEY_ABOVE_FACE = 7.3; // [3:0.1:15]
// how far the lid presses the keys down when closed, the travel is 2.7
KEY_PRESS = 2; // [0:0.1:2.5]
LID_CLEARANCE = 0.3; // [0:0.05:1]
// per side around the board
BOARD_CLEARANCE = 0.6; // [0:0.05:2]
// extra room round the edge pogo pins so the walls never push them
POGO_RELIEF = 1.5; // [0:0.1:4]

WALL = 2.4; // [1.2:0.1:4]
FLOOR = 1.6; // [0.8:0.1:4]
ROOF = 1.6; // [0.8:0.1:4]
// the bump on the lid's seam face and the groove it clicks into in the base
// the sides are 45 degrees, so it is about half as tall as wide
LIP_WIDTH = 1.4; // [0.6:0.1:2.2]
// radius of the rounded tip
LIP_TIP = 0.3; // [0.1:0.05:0.6]
LIP_FIT = 0.15; // [0:0.05:0.4]

// hinge on the bottom edge, two M3 screws from the outer ends, no nuts
// each screw runs through base, lid, base knuckles, the lid's two are spaced apart
HINGE_R = 4.5; // [3:0.1:7]
SCREW_LENGTH = 25; // [16:1:40]
// base knuckles barely touch the threads, the lid's don't touch
BASE_HOLE = 2.9; // [2.5:0.05:3.2]
LID_HOLE = 3.4; // [3.1:0.05:4]
KNUCKLE_GAP = 0.4; // [0.2:0.05:1]
HINGE_END = 3; // [1:0.5:8]

BOARD_W = 95.25;
DECK = BOTTOM_HEIGHT + PCB_THICKNESS + TOP_HEIGHT;
INNER_H = DECK + KEY_ABOVE_FACE - KEY_PRESS + LID_CLEARANCE;
// base and lid walls are the same height
SEAM = FLOOR + INNER_H / 2;
ROOF_Z = FLOOR + INNER_H;
HINGE_Y = -(max(POGO_RELIEF, BOARD_CLEARANCE) + WALL) - HINGE_R + 0.5;

module pocket() {
    union() {
        offset(delta = BOARD_CLEARANCE) board();
        offset(delta = POGO_RELIEF) pogo_pins();
    }
}

module ring(from, to) {
    difference() {
        offset(delta = to) pocket();
        offset(delta = from) pocket();
    }
}

module slab(z0, z1) translate([0, 0, z0]) linear_extrude(z1 - z0) children();

// a screw ends 1 short of the far face
GROUP_L = SCREW_LENGTH - 1;
HINGE_MIDDLE = BOARD_W - 2 * HINGE_END - 2 * GROUP_L;
// the lid's knuckle is twice as wide as each of the base's
LID_KNUCKLE_W = (GROUP_L - 2 * KNUCKLE_GAP) / 2;
BASE_KNUCKLE_W = LID_KNUCKLE_W / 2;
// knuckle j (0 to 2) of group g (0 left, 1 right), the middle one is the lid's
function knuckle_x(g, j) = HINGE_END + g * (GROUP_L + HINGE_MIDDLE) + (j == 0 ? 0 : BASE_KNUCKLE_W + KNUCKLE_GAP + (j == 2 ? LID_KNUCKLE_W + KNUCKLE_GAP : 0));

// the knuckles stop just inside the wall's outer face, so they stay outside the pocket and clear of the lip
KNUCKLE_END_Y = -(BOARD_CLEARANCE + WALL / 2) - LIP_WIDTH / 2 - LIP_FIT * 1.5 - 0.1;

module knuckles(base) {
    w = base ? BASE_KNUCKLE_W : LID_KNUCKLE_W;
    for (g = [0, 1], j = base ? [0, 2] : [1]) {
        hull() {
            translate([knuckle_x(g, j), HINGE_Y, SEAM]) rotate([0, 90, 0]) cylinder(r = HINGE_R, h = w, $fn = 96);
            translate([knuckle_x(g, j), HINGE_Y, base ? FLOOR : SEAM]) cube([w, KNUCKLE_END_Y - HINGE_Y, base ? SEAM - FLOOR : ROOF_Z - SEAM + ROOF]);
        }
    }
}

// screws go in from the outer ends
module pin_hole(d) {
    for (g = [0, 1]) {
        x0 = HINGE_END + g * (GROUP_L + HINGE_MIDDLE);
        translate([x0 - 1, HINGE_Y, SEAM]) rotate([0, 90, 0]) cylinder(d = d, h = GROUP_L + 2, $fn = 64);
    }
}

// rounded triangle with 45 degree sides, wide at the seam and pointing down, grown by extra for the groove
module lip_profile(extra = 0) {
    hull() {
        translate([0, 0, -LIP_WIDTH / 2 + LIP_TIP * sqrt(2)]) sphere(r = LIP_TIP + extra, $fn = 24);
        translate([0, 0, -0.01]) cylinder(r = LIP_WIDTH / 2 + extra * sqrt(2), h = 0.01, $fn = 24);
    }
}

// the profile swept along the middle of the wall
module lip(extra = 0) {
    intersection() {
        minkowski() {
            slab(SEAM, SEAM + 0.01) ring(WALL / 2 - 0.005, WALL / 2 + 0.005);
            lip_profile(extra);
        }
        translate([-50, -50, SEAM - 10]) cube([200, 250, 10]);
    }
}

module base() {
    difference() {
        union() {
            slab(0, FLOOR) offset(delta = WALL) pocket();
            slab(FLOOR, SEAM) ring(0, WALL);
            knuckles(true);
        }
        lip(LIP_FIT);
        pin_hole(BASE_HOLE);
    }
}

module lid() {
    difference() {
        union() {
            slab(ROOF_Z, ROOF_Z + ROOF) offset(delta = WALL) pocket();
            slab(SEAM, ROOF_Z) ring(0, WALL);
            lip();
            knuckles(false);
        }
        pin_hole(LID_HOLE);
    }
}

if (RENDER == "base") base();
// roof down on the bed
else if (RENDER == "lid") translate([0, 114.3, ROOF_Z + ROOF]) rotate([180, 0, 0]) lid();
else if (RENDER == "preview open") {
    color("white") base();
    color("lightblue") translate([0, HINGE_Y, SEAM]) rotate([-180, 0, 0]) translate([0, -HINGE_Y, -SEAM]) lid();
}
else {
    color("white") base();
    color("lightblue") lid();
}
