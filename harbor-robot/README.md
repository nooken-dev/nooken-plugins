# Harbor Robot

Harbor Robot is a playable maintenance robot for Nooken 1.1.0 and later.
[Install the sample ZIP](https://github.com/nooken-dev/nooken-plugins/releases/download/harbor-robot-v1.1.3/harbor-robot.zip)
from Settings → Integrations → Plugins. Enable it, open Harbor Robot and
choose Preview → Play as character.

## Artwork and motion

Open [harbor-robot.blend](art/harbor-robot.blend)
and use the [character exporter](https://github.com/nooken-dev/nooken/blob/main/assets/characters/README.md)
with `-- harbor-robot` to update [harbor-robot.glb](harbor-robot.glb).
Version 1.1.2 adds a rain hood over a smiling visor, a signal panel,
striped cuffs and a numbered service plate. The painted panels share one
embedded PNG. Matching left and right pieces reuse the same UV islands.
The helmet uses the head joint. The arms, legs and other attachments move
with their parent nodes.

Keep the six attachment markers and the 31 named actions when exporting.
The [animation guide](https://github.com/nooken-dev/nooken/blob/main/docs/CharacterAnimations.md) covers rig setup,
clip names, sockets and export limits.

## Package the sample

Run `python3 harbor-robot/build.py` from the repository root.
It packages the current [manifest](plugin.json) and GLB at the ZIP root.
The [plugin test](https://github.com/nooken-dev/nooken/blob/main/tests/game/plugins_test.gd) installs the archive,
exercises the character and checks updates.

Choose a new package ID in the manifest before distributing your own
character. See [playable character packages](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md#playable-characters).
