# Christmas in Nooken

The [Blender masters and exporter](../README.md) are the source for the 24 painted pieces and snow globe glass. The procedural scripts here document the original designs. Running the superseded `bake.py` overwrites the edited GLBs. The optional extension uses the exported meshes and portraits in `plugins/christmas/godot`. Playing the game needs no Blender installation.

## Portraits and game checks

Use a game checkout with the native bridge built from the current catalog. Rebuild the portraits on a graphical display, then run the collection test with a disposable QA profile.

```sh
godot --headless --path game --import
godot --path game --script res://qa/miniatures.gd -- --christmas
godot --headless --path game --import
godot --headless --path game --resolution 1920x1080 --script res://qa/christmas_test.gd
```

Keep portrait IDs in the same order in `kit.gd`. The six finishes each use three rows of nine cells, including the three arrangements.
