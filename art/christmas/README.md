# Christmas workshop

Use Blender 5.2.3 to edit the 24 painted pieces and the separate snow globe glass. Each file contains one mesh with named vertex groups for selecting details. Work in metres with Z up. Keep the object name, origin and applied transforms so the game can find the hinges, clock hands and other pivots after conversion to Y up.

## Paint and motion

Solid view shows the linear `Color` point attribute, including contact shading. Material Preview adds the evergreen and cranberry finish, peppermint bands and knitted rug. Check moving parts, cutaways and all six finishes in Godot.

The painted meshes are triangulated. Keep split vertices at UV seams. The `Island channels` UV layer stores the raw shader values. U is the tag divided by 32. Assign one tag per triangle.

| Tag | Surface | Tag | Surface |
|---|---|---|---|
| 0 | Painted | 8 | Flame |
| 1 | Dye | 9 | Steam |
| 2 | Ribbon | 10 | Falling snow |
| 3 | Metal | 11 | Firework |
| 4 | Lamp | 12 | Jacquard |
| 5 | Timber | 13 | Pine |
| 6 | Weave | 14 | Biscuit crumb |
| 7 | Window | 15 | Peppermint |

V stores a phase for lamps and particles or a continuous stripe coordinate for peppermint. Keep coincident particles with different phases separate. Negative V values select joints in [the shared motion shader](../../plugins/christmas/godot/motion.gdshaderinc).

| V | Part | V | Part |
|---|---|---|---|
| −1 | Door | −6 | Pendulum |
| −2 | Reindeer head | −7 | Minute hand |
| −3 | Tail | −8 | Biscuit |
| −4 | Bauble | −9 | Snowman head |
| −5 | Train | −10 | Hour hand |

`Surface normal` stores the weighted Z-up normals at full precision. Update these unit vectors when reshaping a surface, or remove the attribute to export Blender vertex normals. Clear custom split normals first if you want Blender to recalculate the shading. Check that each corner faces out of its triangle. The `Panel` attribute is a selection aid.

For `snow_globe_glass`, edit the cage and keep the subdivision modifier. Its `Glass halves` UV map uses conventional coordinates. [The kit](../../plugins/christmas/godot/kit.gd) mounts the glass 0.308 m above the base and sets the transparent material.

## Export

From the repository root, run the first command to write the collection or append asset names after `--` to update selected pieces. The second command checks every GLB byte for byte without writing files.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P art/christmas/export.py
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P art/christmas/export.py -- --check
```

Follow the [portrait and game checks](tools/README.md) after changing the artwork.
