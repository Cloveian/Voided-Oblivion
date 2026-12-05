# How to use

Want the files without building anything? They are in `stl/pregenerated/`.

1. Install OpenSCAD, git, Python 3.11 or newer and [uv](https://docs.astral.sh/uv/).
2. Clone this repo and go into it: `git clone https://github.com/Cloveian/Voided-Oblivion.git` then `cd Voided-Oblivion`.
3. Build everything: `python3 scad/build.py v0.0.2 --fetch`.
4. Wait a few minutes, the first run downloads Void_Switch and keycap_playground.
5. Your files are in `stl/v0.0.2/`.

To open `chassis.scad` in the OpenSCAD GUI, do step 3 once first.

If you keep Void_Switch and keycap_playground next to this repo, leave off `--fetch` to use those instead.
