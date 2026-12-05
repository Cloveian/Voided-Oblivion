# usage: python3 scad/helper-scripts/deps.py [release --fetch]
#   deps/ holds the Void_Switch and keycap_playground the scad files and scripts build against. Run it with no arguments once to link deps/ to the repos next to this one
#   with --fetch it clones the commits the release names in releases.json into deps/.cache and links deps/ to those
import json
import subprocess
import sys
from pathlib import Path

import preset

ROOT = Path(__file__).resolve().parent.parent.parent
DEPS = ROOT / "deps"
NAMES = ("Void_Switch", "keycap_playground")


def point(name, target):
    link = DEPS / name
    if link.is_symlink():
        link.unlink()
    elif link.exists():
        raise RuntimeError(f"{link} is a real folder, move it before linking")
    link.symlink_to(target)
    print(f"deps/{name} -> {target}")


def ensure(release=None, fetch=False):
    DEPS.mkdir(exist_ok=True)
    for name in NAMES:
        if not fetch:
            sibling = ROOT.parent / name
            if not sibling.is_dir():
                raise RuntimeError(f"no {sibling}, use --fetch to clone the pinned commit")
            point(name, sibling)
            continue
        pin = preset.release(release)["deps"][name]
        cache = DEPS / ".cache" / f"{name}-{pin['commit'][:7]}"
        if not cache.exists():
            cache.parent.mkdir(exist_ok=True)
            # no blobs until the checkout, the stl history is big
            subprocess.run(["git", "clone", "-q", "--filter=blob:none", "--no-checkout", pin["url"], str(cache)], check=True)
            subprocess.run(["git", "-C", str(cache), "checkout", "-q", pin["commit"]], check=True)
        point(name, cache)


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--fetch"]
    ensure(args[0] if args else None, "--fetch" in sys.argv)
