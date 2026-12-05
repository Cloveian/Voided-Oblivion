// the swirl, emoticons and name cut into the outside of the bottom, params in chassis.scad
// generated, rerun bake-art.py after changing the swirl, emoticons or name. The svg reads from below, x is flipped back here
module art(id) translate([95.25, 0]) mirror([1, 0]) import("../graphics/bottom-art.svg", id = id);

module bottom_art_deep() {
    if (BOTTOM_ART_DEPTH > 0)
        translate([0, 0, -0.01]) linear_extrude(BOTTOM_ART_DEPTH + 0.01) art("deep");
}

module bottom_art_shallow() {
    if (BOTTOM_EMOTICON_DEPTH > 0)
        translate([0, 0, -0.01]) linear_extrude(BOTTOM_EMOTICON_DEPTH + 0.01) art("shallow");
}

module bottom_art() {
    bottom_art_deep();
    bottom_art_shallow();
}
