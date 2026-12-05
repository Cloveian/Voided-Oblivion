# a customizer preset as openscad -D arguments. -P doesn't reach variables in an included file, -D does
import importlib.util
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent.parent  # scad/
RELEASES = HERE / "releases.json"
JSONS = {
    "chassis": HERE / "chassis.json",
    "switch": HERE.parent / "deps" / "Void_Switch" / "scad" / "void_switch.json",
    "keycap": HERE.parent / "deps" / "keycap_playground" / "keycap_playground.json",
}


def load(script):
    # scripts with a dash in the name cant be imported
    spec = importlib.util.spec_from_file_location(script.replace("-", "_"), HERE / "helper-scripts" / f"{script}.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def values(defs):
    # resolve() output back to {name: value}
    return dict(a.split("=", 1) for a in defs[1::2])


def define(k, v):
    # numbers, true/false and lists as they are, the rest (N52, cherry_cross) are strings
    return f"{k}={v}" if re.fullmatch(r"-?[\d.e+-]+|true|false|\[.*\]", v) else f'{k}="{v}"'


def defines(json_path, name, skip=()):
    values = json.loads(Path(json_path).read_text())["parameterSets"][name]
    return [a for k, v in values.items() if k not in skip for a in ("-D", define(k, v))]


def release(name):
    # releases.json: per tool values and the commits of the repos it builds from (deps), "shared" goes to the chassis and the switch, "base" is a release to start from
    releases = json.loads(RELEASES.read_text())
    merged = {"shared": {}, "chassis": {}, "switch": {}, "keycap": {}, "deps": {}}
    chain = []
    while name:
        chain.append(releases[name])
        name = releases[name].get("base")
    for r in reversed(chain):
        for section in merged:
            merged[section].update(r.get(section, {}))
    return merged


def resolve(tool, name, skip=()):
    # -D arguments for a tool from the release of that name, or its own json preset if there is no such release
    if name in json.loads(RELEASES.read_text()):
        r = release(name)
        values = {**(r["shared"] if tool in ("chassis", "switch") else {}), **r[tool]}
        return [a for k, v in values.items() if k not in skip for a in ("-D", define(k, v))]
    return defines(JSONS[tool], name, skip)
