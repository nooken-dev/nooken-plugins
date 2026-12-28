"""Bake the Christmas collection with Blender in background mode."""

import json
import sys
from pathlib import Path

here = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path[:0] = [str(here), str(here.parent / "scenery")]

import craft

root = here.parents[1]
craft.out = root / "plugins/christmas/godot/meshes"
craft.out.mkdir(parents=True, exist_ok=True)
catalog = json.loads((root / "platform/bridge/catalog.json").read_text())
models = [key for key, spec in catalog.items() if spec["section"] == "Christmas"]
selected = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if selected == ["--list"]:
    print(" ".join(models))
else:
    import village
    import parlour
    import keepsakes

    for key in selected or models:
        if key not in models:
            raise ValueError(key)
        craft.reset(key)
        next(getattr(m, key) for m in (village, parlour, keepsakes) if hasattr(m, key))()
        craft.bake(key, 12, min(.19, catalog[key]["size"][0] * .15), .47)
