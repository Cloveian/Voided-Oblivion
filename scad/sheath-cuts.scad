// bites out of the sheath bottom where it hit pcb parts, [col, row, x0, y0, x1, y1, top z]. Offsets from the middle of the switch in chassis x and y, z up from the board top. Hit boxes from the step plus 0.3 clearance
SHEATH_CUTS = [
    [0, 1, -2.68, -3.72, -1.33, -2.37, 3.45], // usb c
    [0, 1, -0.88, 3.52, 1.54, 5.03, 1.89], // soic
    [2, 0, -5.03, -2.45, -2.55, 1.77, 1.89], // soic
    [1, 4, 0.67, 1.98, 3.07, 4.38, 2.46], // soic
];

// the boxes for one switch, in the chassis frame
module sheath_cuts(c, r) {
    for (cut = SHEATH_CUTS)
        if (cut[0] == c && cut[1] == r)
            translate([cut[2], cut[3], -1]) cube([cut[4] - cut[2], cut[5] - cut[3], cut[6] + 1]);
}
