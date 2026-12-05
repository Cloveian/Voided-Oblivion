// TPU magnet insert and its slot in the top, params in chassis.scad
// edge frame, +y out of the tile, u along the edge from its middle, z up. edge face is y = 0

function magnet_hole_d() = EDGE_MAGNET_DIAMETER + EDGE_MAGNET_TOLERANCE;
// magnets, not holes, so 0 spacing is exactly touching and the hole circles overlap
function magnet_pitch() = EDGE_MAGNET_DIAMETER + EDGE_MAGNET_SPACING;
function insert_depth() = EDGE_MAGNET_CAP + EDGE_MAGNET_HEIGHT + INSERT_BACK;
// per side, what the insert has over the dovetail
function insert_grow() = INSERT_SLOT_TOLERANCE - INSERT_TOLERANCE;
// at the edge face
function insert_width(cols) = (cols - 1) * magnet_pitch() + magnet_hole_d() + 2 * INSERT_WALL;

module dovetail(cols) {
    w = insert_width(cols);
    depth = insert_depth();
    back = w / 2 + depth * tan(INSERT_FLARE);
    c = INSERT_CHAMFER;
    // chamfer points, one on the back wall and one up the side
    polygon([
        [-w / 2, 0], [w / 2, 0],
        [back - c * sin(INSERT_FLARE), -depth + c * cos(INSERT_FLARE)], [back - c, -depth],
        [c - back, -depth], [c * sin(INSERT_FLARE) - back, -depth + c * cos(INSERT_FLARE)]
    ]);
}

// u, z from the middle of the top row, the top row is the origin
module magnet_cavity(rows, cols) {
    p = magnet_pitch();
    difference() {
        offset(r = -EDGE_MAGNET_SMOOTH) offset(r = EDGE_MAGNET_SMOOTH) {
            for (r = [0:rows - 1], c = [0:cols - 1])
                translate([(c - (cols - 1) / 2) * p, -r * p]) circle(d = magnet_hole_d());
            // the gap where four holes meet is cut too, a post is only what EDGE_MAGNET_POST puts back
            for (r = [0:rows - 2], c = [0:cols - 2])
                translate([(c + 0.5 - (cols - 1) / 2) * p, -(r + 0.5) * p]) square(p, center = true);
        }
        if (EDGE_MAGNET_POST > 0)
            for (r = [0:rows - 2], c = [0:cols - 2])
                translate([(c + 0.5 - (cols - 1) / 2) * p, -(r + 0.5) * p]) circle(d = EDGE_MAGNET_POST);
    }
}

// everything under the top end, which slopes INSERT_FLARE like the sides so it wedges toward the back. highest at the back wall
module slanted_top(top) {
    d = insert_depth();
    t = tan(INSERT_FLARE);
    rotate([90, 0, 90]) linear_extrude(200, center = true)
        polygon([[-d - 1, -1], [1, -1], [1, top - (d + 1) * t], [-d - 1, top + t]]);
}

// prints edge face down, the pocket opens upward. magnets centred in the height
module magnet_insert(rows, cols, top) {
    difference() {
        // grown by what the slot has over INSERT_TOLERANCE, cut back INSERT_INSET from the edge face. the magnets move back with it so the skin stays EDGE_MAGNET_CAP
        intersection() {
            linear_extrude(top + 1) offset(delta = insert_grow()) dovetail(cols);
            slanted_top(top + insert_grow());
            translate([-100, -100, -1]) cube([200, 100 - INSERT_INSET, top + 10]);
        }
        // the back stays where it was so the inset cuts into the pocket depth, magnet height ignored
        translate([0, -EDGE_MAGNET_CAP - INSERT_INSET, top / 2 + (rows - 1) * magnet_pitch() / 2]) rotate([90, 0, 0])
            linear_extrude(insert_depth() + insert_grow() - EDGE_MAGNET_CAP - INSERT_INSET + 0.01) magnet_cavity(rows, cols);
    }
}

// blind at top, opens on the PCB side and the edge face
module magnet_slot(cols, top) {
    intersection() {
        through(top + 1) offset(delta = INSERT_SLOT_TOLERANCE) dovetail(cols);
        slanted_top(top + INSERT_SLOT_TOLERANCE);
    }
}
