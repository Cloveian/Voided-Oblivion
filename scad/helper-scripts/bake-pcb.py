# usage: freecadcmd scad/helper-scripts/bake-pcb.py   (from the repo root, needs FreeCAD)
#   the kicad step as scad/pcb.stl, for the "top with pcb" renders. pcb.stl is kept in git, only rerrun this after exporting the step again
#   coming out of kicad it's x right, y up with the board hanging below y 0, and the top of the board at z 1.6. chassis.scad's pcb() moves that to chassis coordinates

import FreeCAD
import Part
import MeshPart

shape = Part.read("Voided-Oblivion/Voided-Oblivion.step")
mesh = MeshPart.meshFromShape(Shape=shape, LinearDeflection=0.05, AngularDeflection=0.5)
mesh.write("scad/pcb.stl")
print(f"wrote scad/pcb.stl, {mesh.CountFacets} facets")
