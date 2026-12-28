# Nooken Plugins

Official extensions and installable add-ons for [Nooken](https://nooken.dev). Browse the [plugin catalog](https://plugins.nooken.dev/) or get a versioned package from [GitHub Releases](https://github.com/nooken-dev/nooken-plugins/releases).

| Installable ZIP | Build-time source extension |
| --- | --- |
| [Harbor Colors](harbor-colors/) | [Christmas](christmas/) |
| [Harbor Notes](harbor-notes/) | [Moon](moon/) |
| [Harbor Paint](harbor-paint/) | [Snapmaker U1](snapmaker/) |
| [Harbor Robot](harbor-robot/) | [Tailscale](tailscale/) |
| [Hermes Agent](hermes/) | |
| [Neutral UI](neutral-theme/) | |
| [Office](office/) | |

Install profile ZIPs from **Settings → Integrations → Plugins → Install from ZIP**. Build-time extensions use the game’s internal Godot interfaces. To build with them, initialize the game’s pinned `plugins` submodule or unpack the versioned source ZIPs and point `NOOKEN_PLUGIN_SOURCE` to their parent directory. The [game plugin guide](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md) covers both paths.

## Build and release

Use Python 3.11+ and Rust 1.94+ with the `wasm32-unknown-unknown` target. In a Nooken checkout with the plugin repository at `plugins/`, run:

```sh
python3 -m unittest discover -s plugins/tests
python3 plugins/scripts/build_releases.py target/plugin-releases
```

The Rust packages use the host SDK in the game checkout. CI builds against an explicit game revision in the release workflow. Rebuild the checked-in sample ZIPs in `samples/` when their contents change. Harbor Notes and Harbor Robot have their own packers. Neutral UI uses `scripts/package_interface_theme.py`. Harbor Colors and Harbor Paint contain the files from their source folders listed in the respective ZIPs.

Each release uses the plugin’s manifest version and a `<slug>-v<version>` tag. Bump the version when the package changes and set `min_game_version` to the first compatible game release. The workflow validates all packages on pull requests and publishes versions with new tags from `main`. Update the catalog’s metadata after the release is available.
