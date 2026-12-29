<p align="center">
  <a href="https://github.com/nooken-dev/nooken"><img src="docs/assets/nooken-logo.svg" width="144" height="144" alt="Nooken"></a>
</p>

<h1 align="center">Nooken Plugins</h1>

<p align="center">
  Explore new places, bring an agent onto your island, and make your workspace your own.
</p>

<p align="center">
  <strong><a href="https://plugins.nooken.dev/">Browse the plugin catalog</a></strong>
  · <a href="https://github.com/nooken-dev/nooken-plugins/releases">GitHub Releases</a>
  · <a href="https://nooken.dev/">Nooken website</a>
</p>

## Installable plugins

In Nooken, open **Settings → Integrations → Plugins → Browse plugins**. On Linux or WSL, you can also run the install command from a plugin’s catalog page.

### Hermes Agent

[![Hermes beside the player on the island](plugins/hermes/media/hermes-island.webp)](plugins/hermes/)

See what Hermes is working on and open its dashboard from the island. [Setup guide](plugins/hermes/) · [Video demo](plugins/hermes/media/hermes-demo.mp4)

### Neutral UI

[![Neutral UI controls and panels in the light theme](plugins/neutral-theme/docs/media/readme/neutral-light.webp)](plugins/neutral-theme/)

Give Nooken a neutral palette, Geist typography, and clearer control states. [Setup guide](plugins/neutral-theme/) · [Download ZIP](https://github.com/nooken-dev/nooken-plugins/releases/download/neutral-theme-v1.0.4/neutral-theme.zip)

### Office

[![Office reception and lobby compass](plugins/office/docs/media/readme/office-lobby.webp)](plugins/office/)

Visit a waterfront workplace with two furnished floors. [Setup guide and screenshots](plugins/office/)

## System plugins

[Island Tutorial](plugins/tutorial/) is a native package that ships alongside Nooken. Its release archive updates the first-run and replay lessons independently of the game.

## Build-time extensions

Select these extensions when building Nooken. Set `NOOKEN_PLUGIN_SOURCE` to the `plugins/` directory inside this repository, or extract the versioned source ZIPs and point it to their parent directory. See the [game plugin guide](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md).

### Christmas in Nooken

[![A decorated spruce between two snowy cottages](plugins/christmas/docs/media/readme/poster.webp)](plugins/christmas/)

Build a winter village with seasonal furniture, decorations, and fireworks. [Setup guide and gallery](plugins/christmas/)

### Moon

[![The Moon and its lunar landscape in Nooken](plugins/moon/docs/media/readme/moon-landing.webp)](plugins/moon/)

Fly to the Moon, furnish a habitat, and drive a rover across the far side. [Setup guide and screenshots](plugins/moon/)

### Tailscale

[![Nooken’s Tailscale Devices panel showing the Boathouse peer](plugins/tailscale/media/readme/devices.webp)](plugins/tailscale/)

Check your tailnet, copy device addresses, and send files from Nooken. [Setup guide and screenshots](plugins/tailscale/)

## Community plugins

[Snapmaker U1](https://github.com/milewski/nooken-snapmaker-u1-plugin) shows printer progress in Nooken. Its repository has an [in-game screenshot](https://github.com/milewski/nooken-snapmaker-u1-plugin/blob/main/docs/media/snapmaker-u1-in-game.webp) and setup instructions.

## Build and release

Use Python 3.11+ and Rust 1.94+ with the `wasm32-unknown-unknown` target. Run these commands from this checkout.

```sh
python3 -m unittest discover -s tests
python3 scripts/build_releases.py target/plugin-releases
```

Cargo resolves the [Nooken Rust SDK](https://crates.io/crates/nooken) using each plugin’s lockfile. When updating Neutral UI, rebuild its checked-in ZIP with [the theme packer](scripts/package_interface_theme.py).

Each release uses the plugin’s manifest version and a `<slug>-v<version>` tag. Bump the version when the package changes and set `min_game_version` to the first compatible game release. The workflow validates packages on pull requests and publishes versions with new tags from `main`. Update the catalog after the release is available.
