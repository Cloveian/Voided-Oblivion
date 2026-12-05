// PCB part heights and the pocket each one needs, baked into pockets.scad by bake-pockets.py
use <outline.scad>

POCKET_CLEARANCE = 0.3;
LAYER_HEIGHT = 0.2;
// added to every part height except the ones at the board edge
COMPONENT_EXTRA = 0.5;

// Slice from level - LAYER_HEIGHT to level
module part(level, height) {
    if (height + POCKET_CLEARANCE > level - LAYER_HEIGHT) children();
}

USB_HEIGHT = 2.81;
// Fillet on the edge where the USB-C cutouts' side walls meet the ceiling, 0 for square
USB_FILLET = 1;
// how far back from the board edge the fillet runs along the side walls
USB_FILLET_LENGTH = 2;
// total, taken off the width of each cutout (half per side), the length stays
USB_NARROW = 0.5;

// usb() narrower across the edge. The top one is cut along x and the left one along y
module usb_narrow() {
    s = USB_NARROW / 2;
    intersection() {
        translate([12, 50]) square(200);
        translate([-s, 0]) usb();
        translate([s, 0]) usb();
    }
    intersection() {
        square([12, 50]);
        translate([0, -s]) usb();
        translate([0, s]) usb();
    }
}

// The pocket was cut in whole layers, so its ceiling is the top of the last one
function usb_ceiling() = LAYER_HEIGHT * ceil((USB_HEIGHT + POCKET_CLEARANCE) / LAYER_HEIGHT);

// The board edge carried on outside, so the fillet's ball isn't stopped at the mouth
module usb_mouth() {
    intersection() {
        difference() {
            offset(delta = 3) board();
            offset(delta = -0.05) board();
        }
        offset(delta = 3) usb_narrow();
    }
}

// usb() carried on past the board edge and past the back wall, so only the side walls get the fillet
module usb_open() {
    usb_narrow();
    usb_mouth();
    // the back is the end away from the edge, along y for the one on the top edge and x for the one on the left
    for (b = [[[0, 100], [0, -8]], [[-5, 0], [8, 0]]])
        hull() for (d = [[0, 0], b[1]])
            translate(d) intersection() {
                usb_narrow();
                translate(b[0]) square(30);
            }
}

// The USB-C cutouts, not baked into pockets.scad. A ball rolled round the inside of the pocket rounds
// the edge where the side walls meet the ceiling. A cutter like the rest, so the cutouts after it cut through
module usb_cavity() {
    intersection() {
        // 0.01 over so it overlaps the baked pockets it touches
        // and 0.01 past the board edge so the mouth cuts clean through. Nothing wider than the pocket there
        translate([0, 0, -0.01]) linear_extrude(usb_ceiling() + 0.01) offset(delta = 0.01) usb_narrow();
        if (USB_FILLET > 0 && USB_FILLET_LENGTH > 0)
            union() {
                minkowski() {
                    translate([0, 0, -2 * USB_FILLET]) linear_extrude(usb_ceiling() + USB_FILLET)
                        offset(delta = -USB_FILLET) usb_open();
                    sphere(USB_FILLET, $fn = 48);
                }
                // square past the front USB_FILLET_LENGTH
                translate([0, 0, -1]) linear_extrude(usb_ceiling() + 2)
                    difference() {
                        offset(delta = 10) board();
                        difference() {
                            board();
                            offset(delta = -USB_FILLET_LENGTH) board();
                        }
                    }
            }
    }
}

// Same as part() with COMPONENT_EXTRA on top
module inner(level, height) {
    part(level, height + COMPONENT_EXTRA) children();
}

// component heights, the usb and the buttons are at the board edge so they keep theirs. The usb is cut by usb_cavity() instead
// Inside the sheath cutouts, so the teal boxes ignore them
module sheath_parts(level) {
    inner(level, 1.0) leds();
    inner(level, 1.2) hall_sensors();
}

module boxed_parts(level) {
    inner(level, 0.5) passives_0402();
    inner(level, 0.57) usb_mux();
    inner(level, 1.6) passives_1206();
    inner(level, 1.2) sot23_misc();
    inner(level, 1.55) sot23_5();
    inner(level, 1.55) sot23_6();
    inner(level, 1.2) sot23_8();
    inner(level, 1.1) sot363();
    inner(level, 0.63) sot553();
    inner(level, 1.6) mosfets();
    inner(level, 2.1) mux();
    inner(level, 2.16) flash();
    inner(level, 0.8) pd_chips();
    inner(level, 0.9) rp2350b();
    inner(level, 0.85) level_shifter();
    inner(level, 0.82) ldo_3v3();
    inner(level, 1.25) l1();
    inner(level, 2.8) coils();
    inner(level, 1.4) diode();
    inner(level, 0.64) crystal();
    part(level, 1.35) button_bodies();
    part(level, 1.2) button_fronts();
}

// Hulls against copies pushed far off along each axis give the x and y extents
module bounding_box() {
    intersection() {
        hull() {
            translate([0, -1000]) children();
            translate([0, 1000]) children();
        }
        hull() {
            translate([-1000, 0]) children();
            translate([1000, 0]) children();
        }
    }
}

// On each layer a box cuts the bounding box of its parts that reach that layer, stretched
// out to any edge drawn into a sheath cutout so no spike is left between them
module merged(level) {
    sides = [[-1, 0], [0, -1], [1, 0], [0, 1]];
    for (r = merged_rects())
        intersection() {
            box(r);
            hull() for (d = concat([[0, 0]], [for (i = [0:3]) if (r[4 + i] == 1) sides[i]]))
                translate(d * 1000) bounding_box() intersection() {
                    box(r);
                    boxed_parts(level);
                }
        }
}

module box(r) {
    translate([r[0], r[1]]) square([r[2] - r[0], r[3] - r[1]]);
}

module cut(level) {
    sheath_parts(level);
    boxed_parts(level);
    merged(level);
}
