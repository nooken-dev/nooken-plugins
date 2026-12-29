# Island Tutorial

The native tutorial runs on a practice island before **Enter island** opens your furnished village and the welcome page. It teaches walking, camera controls, Pockets, Builder, desktop apps and settings. The lessons available depend on the player and its installed apps. **Settings → Controls → Replay tutorial** starts the lessons on the current island.

The plugin requires Nooken 0.2.0-beta or later with tutorial API 1. The game loads the separately versioned `nooken-tutorial.zip` when it starts. Use the archive from an official release of this repository. With Nooken closed, replace the installed tutorial archive and start the game again. See the [installation paths](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md#island-tutorial) for each player. Tutorial progress stays in the island save.

Build the archive with `python3 scripts/package_tutorial.py target/plugin-releases` from this repository. The game opens the archive as a native Godot resource pack. The public plugin catalog’s ZIP installer handles sandboxed add-ons and does not load this package.

[Offline tutorial UI guide](guide.html#guide-tutorial)
