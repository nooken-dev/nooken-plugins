# Miniature print platform

Open [print_bed.blend](print_bed.blend) in Blender 5.2.3. The model file prop uses this shared platform when it has a preview of the player's print. Keep the active mesh named `PrintBed`, its object transform applied and the foot on Z = 0. Its finished dimensions are 540 × 370 × 64 mm. The [preview controller](../../snapmaker/godot/miniature.gd) positions the print independently.

Keep the linear `Underpaint` channel and the UV islands for the platform, inset and brass. The [shader](../../snapmaker/godot/bed.gdshader) places the 55 mm grid from the UVs on the working surface. Its centre after the glTF V flip is (0.5, 0.25). The brass occupies V from 0.5 to 0.57. The shader filters the marks by projected size.

From the repository root, compare the exported GLB with [the installed model](../../snapmaker/godot/print_bed.glb). Omit `-- --check` to update it.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P art/snapmaker/export.py -- --check
```
