// the Void_Switch sheath with the bites out of it for one key (sheath-cuts.scad), as it prints. export-sheaths.py makes the stl for each key
// the Void_Switch preset is passed as -D by that script, this file's customizer only has the key
include <../deps/Void_Switch/scad/void_switch.scad>
include <sheath-cuts.scad>

RENDER = []; // void_switch.scad draws nothing
CUT_COL = 0; // [0:4]
CUT_ROW = 1; // [0:5]
// same as chassis.scad, the sheath cover sits on it
TOP_HEIGHT = 8.9;

// where the key up sheath is drawn in void_switch.scad's visualize_keyup
sheath_visual_height = (SHEATH_LENGTH+TOTAL_TRAVEL-BODY_MAGNET_COVER_THICKNESS+
    STEM_MAGNET_HEIGHT+MAGNET_WALL_THICKNESS*2+MAGNET_TOLERANCE+MAGNET_VOID+COVER_THICKNESS)/2-SHEATH_LIP_HEIGHT+BODY_MAGNET_HEIGHT/2-0.01;

// the sheath item of void_switch.scad
module printed_sheath() {
    sheath_cherry_cross(SHEATH_LENGTH, STEM_DIAMETER, TOTAL_TRAVEL, COVER_THICKNESS,
        stem_tolerance=STEM_TOLERANCE,
        sheath_tolerance=SHEATH_TOLERANCE,
        wall_thickness=SHEATH_WALL_THICKNESS,
        lip_height=SHEATH_LIP_HEIGHT,
        lip_overhang=SHEATH_LIP_OVERHANG,
        top_magnet_height=BODY_MAGNET_HEIGHT,
        top_magnet_diameter=BODY_MAGNET_DIAMETER,
        top_magnet_cover_thickness=BODY_MAGNET_COVER_THICKNESS,
        magnet_height=STEM_MAGNET_HEIGHT,
        magnet_diameter=STEM_MAGNET_DIAMETER,
        magnet_tolerance=MAGNET_TOLERANCE,
        magnet_diameter_tolerance=SHEATH_MAGNET_DIAMETER_TOLERANCE,
        magnet_lip=SHEATH_MAGNET_LIP,
        magnet_wall_thickness=SHEATH_MAGNET_WALL_THICKNESS,
        end_stop_thickness=SHEATH_END_STOP_THICKNESS,
        magnet_void=MAGNET_VOID,
        snap_pip_height=SHEATH_CLIP_HEIGHT,
        snap_pip_length=SHEATH_CLIP_LENGTH,
        snap_pip_width=SHEATH_CLIP_WIDTH,
        notch_angle=SHEATH_NOTCH_ANGLE,
        bottom_clip_width=SHEATH_BOTTOM_CLIP_WIDTH,
        snug_magnet=SHEATH_HOLDS_MAGNET,
        mark_tolerance=SHEATH_TOLERANCE_TEXT,
        tolerance_text_size=SHEATH_TOLERANCE_TEXT_SIZE,
        tolerance_text_offset_lr=SHEATH_TOLERANCE_TEXT_OFFSET_LR,
        tolerance_text_offset_ud=SHEATH_TOLERANCE_TEXT_OFFSET_UD,
        magnet_offset=SHEATH_MAGNET_OFFSET,
        bridge_offset=SHEATH_BRIDGE_OFFSET, lip_clearance=SHEATH_LIP_CLEARANCE);
}

// the chassis frame boxes back to the sheath's own frame, undoing what visualize_keyup and chassis.scad do to it
module chassis_to_sheath() {
    rotate([-90, 0, 0]) rotate([0, 0, -45])
        translate([sheath_visual_offset, -sheath_visual_offset, -sheath_visual_height])
            rotate([0, 0, 90]) rotate([0, 180, 0]) translate([0, 0, -TOP_HEIGHT]) children();
}

difference() {
    rotate([0, 0, 180]) printed_sheath();
    rotate([0, 0, 180]) chassis_to_sheath() sheath_cuts(CUT_COL, CUT_ROW);
}
