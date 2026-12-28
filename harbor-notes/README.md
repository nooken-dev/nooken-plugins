# Harbor Notes letter buoy

Open [marker.blend](marker.blend) in Blender 5.2.3 LTS. The envelope faces −Y in Blender and +Z in Godot, toward the player on placement. Keep the rubber foot at Z = 0 and the origin centered between the handles. The buoy measures 60 cm across, 30 cm deep and 30 cm high.

Edit the `HarborMarker` mesh with the named vertex groups for the letter, wax seal, anchor, grips, deck and lantern. The reliefs and open handles share edges with the hull. The `Enamel` face colors export as `COLOR_0`, and the `Marker` UV map has twelve islands. Press F12 to preview the paint under the studio lights.

From the repository root, check the [sample archive](../samples/harbor-notes.zip) against a fresh export.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P harbor-notes/pack.py -- --check
```

Omit `-- --check` to rebuild the ZIP. The packer exports only the mesh into a temporary directory and stores it alongside [plugin.json](plugin.json) and [README.txt](README.txt). Copy the printed SHA-256 into the [sample index](https://github.com/nooken-dev/nooken/blob/main/game/assets/art/samples/addons/README.md) and [QA fixture](https://github.com/nooken-dev/nooken/blob/main/tests/game/fixtures/sample_addons.gd) after changing the archive.
