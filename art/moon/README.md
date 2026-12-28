# Moon workshop

Open [LunarWorkshop.blend](LunarWorkshop.blend) in Blender 5.2.3 LTS. Each collection groups a model with its moving parts. Vertex groups select the fittings, folds and trim. The studio lights and preview materials show the first Moon livery.

## Editing

- Use metres. Blender +Z points up and −Y faces forward. Edit in local coordinates. The exporter ignores the display layout and the four linked wheel previews. Keep the object name and `assembly` property together.
- Keep the local origins of the hatches, receiver and wheel hubs. The helmet shell and visor share the head joint origin. [Models](../../plugins/moon/godot/models.gd) and [Kit](../../plugins/moon/godot/kit.gd) supply their placement and motion.
- Painted parts use the `Glaze` UV layer and a linear `Underpaint` color on each vertex. U is the pigment index plus 0.25. Blender V is 1 − (finish index + 0.25). Use one pair per face. The [game shader](https://github.com/nooken-dev/nooken/blob/main/game/features/objects/glaze.gdshader) reads these tags for all six paint schemes.
- Keep basalt inside its unit sphere so the rover clears every rock. [Terrain](../../plugins/moon/godot/terrain.gd) sets each instance's size, orientation and color.
- The [engine controller](../../plugins/moon/godot/engines.gd) positions the dust, embers and jet. In the exported `Jet` UV layer, V runs from 0 at the nozzle to 0.5 at the tip. The caps occupy the other half of the map. Blender displays V inverted.

## Surface and sky

Use [Observatory.blend](Observatory.blend) for the six assemblies in [horizon.glb](../../plugins/moon/godot/horizon.glb). Keep the full-precision import and the authored vertex density along the ridges. Lower-detail substitutions can put the wheels, tracks or build grid under the soil.

- `regolith` is a sculpted globe with a radius of 60/π metres at the construction belt. The six `Survey` charts and linear colour wash follow the same relief. The [surface shader](../../plugins/moon/godot/regolith.gdshader) adds small craters in three projections. A wash value of 0.5 preserves the local colour.
- Keep the relief aligned with `Terrain.elevation` and the [tread shader](../../plugins/moon/godot/rover_tracks.gdshader). The rover uses the shared `tread` mesh, its shoulder vertices and the `Tread` unwrap to follow ridges. A stamp's custom data stores the time and three rotation components.
- Keep `firmament` outside the comet trail. `conduit` uses its `Pulse` seam to carry the transfer light. `helmet_fit` and `visor_fit` give the game compact clearance meshes for the shell and glass.

Run the [Moon suite](https://github.com/nooken-dev/nooken/blob/main/tests/game/moon_test.gd) after a change. It samples the imported ground at face centres and edge midpoints, checks the construction belt and highlands, and verifies the tread axes while driving over the map seam.

## Export

Run these commands from the plugin repository root. The first updates [lunar.glb](../../plugins/moon/godot/lunar.glb) and [horizon.glb](../../plugins/moon/godot/horizon.glb). The second compares both exports byte for byte.

```sh
blender --background --factory-startup --disable-autoexec --threads 2 --python-exit-code 1 -P art/moon/export.py
blender --background --factory-startup --disable-autoexec --threads 2 --python-exit-code 1 -P art/moon/export.py -- --check
node tests/assets/test-glb.mjs
```

Keep the source and exported GLB together. Preserve its import settings for one surface per assembly. Review the [Moon tests and Builder miniature workflow](../../plugins/moon/README.md) after changing the models.
