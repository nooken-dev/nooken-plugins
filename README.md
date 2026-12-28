# Nooken Plugins

Official extensions and installable add-ons for [Nooken](https://nooken.dev). Browse the [plugin catalog](https://plugins.nooken.dev/) or get a versioned package from [GitHub Releases](https://github.com/nooken-dev/nooken-plugins/releases).

| Installable ZIP | Build-time source extension |
| --- | --- |
| [Harbor Robot](harbor-robot/) | [Christmas](christmas/) |
| [Hermes Agent](hermes/) | [Moon](moon/) |
| [Neutral UI](neutral-theme/) | [Tailscale](tailscale/) |
| [Office](office/) | |

Search for installable plugins in **Settings → Integrations → Plugins → Browse plugins**, or run the install command from the catalog in a Linux or WSL terminal. Build-time extensions use the game’s internal Godot interfaces. To build with them, initialize the game’s pinned `plugins` submodule or unpack the versioned source ZIPs and point `NOOKEN_PLUGIN_SOURCE` to their parent directory. The [game plugin guide](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md) covers both paths.

[Snapmaker U1](https://github.com/milewski/nooken-snapmaker-u1-plugin) is published by milewski. Search for it in Nooken or run `nooken plugin install milewski-nooken-snapmaker-u1-plugin`.

## Build and release

Use Python 3.11+ and Rust 1.94+ with the `wasm32-unknown-unknown` target. Run these commands from this checkout.

```sh
python3 -m unittest discover -s tests
python3 scripts/build_releases.py target/plugin-releases
```

Cargo resolves the Rust SDK from crates.io using each plugin's lockfile. Rebuild the checked-in sample ZIPs in `samples/` when their contents change. Harbor Robot has its own packer. Neutral UI uses `scripts/package_interface_theme.py`. [Nooken SDK crate](https://crates.io/crates/nooken)

Each release uses the plugin’s manifest version and a `<slug>-v<version>` tag. Bump the version when the package changes and set `min_game_version` to the first compatible game release. The workflow validates all packages on pull requests and publishes versions with new tags from `main`. Update the catalog’s metadata after the release is available.
