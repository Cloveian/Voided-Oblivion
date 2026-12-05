// 2D slices for bake-pockets.py
include <chassis.scad>

RENDER = "none";
MODE = "cut"; // "cut", "sheaths", "board", "info", "top", "gasket_info"
LEVEL = 0.2;

if (MODE == "cut") {
    cut(LEVEL);
    part(LEVEL, POGO_HEIGHT) pogo_cutouts();
}
if (MODE == "sheaths") {
    projection(cut = true) sheaths();
    // not baked, usb_cavity() cuts them. The bake still walls the pockets around them like the sheaths
    usb_narrow();
}
if (MODE == "board") board();
if (MODE == "info") echo(TOP_HEIGHT, LAYER_HEIGHT);
// the top as it is cut at LEVEL, for bake-gasket.py
if (MODE == "top") projection(cut = true) translate([0, 0, -LEVEL]) top();
if (MODE == "gasket_info") echo(GASKET_HEIGHT);
