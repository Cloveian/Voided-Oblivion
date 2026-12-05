# /// script
# requires-python = ">=3.11"
# dependencies = ["trimesh", "numpy", "lxml", "networkx"]
# ///
# usage: uv run scad/helper-scripts/bottom-3mf.py plate.stl deep.stl shallow.stl out.3mf
#   the three bottom bodies as separate objects in one 3mf, each its own colour, for a multicolour printer

import sys

import trimesh

COLOURS = {"plate": [255, 255, 255, 255], "deep": [0, 0, 0, 255], "shallow": [204, 0, 0, 255]}


def main():
    scene = trimesh.Scene()
    for name, path in zip(COLOURS, sys.argv[1:4]):
        mesh = trimesh.load(path)
        mesh.visual.face_colors = COLOURS[name]
        scene.add_geometry(mesh, node_name=name, geom_name=name)
    scene.export(sys.argv[4], file_type="3mf")


if __name__ == "__main__":
    main()
