"""Bake the Christmas collection with Blender in background mode."""

import sys
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parents[2]
game = root.parent
sys.dont_write_bytecode = True
sys.path[:0] = [str(here), str(game / "scripts/scenery")]

import craft

craft.out = root / "plugins/christmas/godot/meshes"
import keepsakes
import parlour
import village

recipes = (village, parlour, keepsakes)
models = {
    master.stem: recipe
    for master in sorted(here.parent.glob("*.blend"))
    for module in recipes
    if callable(recipe := getattr(module, master.stem, None))
}
selected = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if selected == ["--list"]:
    print(" ".join(models))
else:
    for key in selected or models:
        if key not in models:
            raise ValueError(key)
        craft.reset(key)
        models[key]()
