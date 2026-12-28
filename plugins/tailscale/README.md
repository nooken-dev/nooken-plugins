# Tailscale for Nooken

Check whether your other devices are online, copy this computer’s Tailscale IP, or send a file without leaving the island. The widget follows your HUD layout, font and appearance. Enabling it leaves your character and inventory alone.

![Dark Tailscale widget showing Harbor’s IP, one of two devices online, Copy IP and Disconnect](media/readme/widget.webp)

## Our manifesto

A network widget should answer two questions at a glance. Am I connected? Is the device I need online? Give the rest of the space back to the island. Keep device details behind a click, use the account already signed in on this computer, and stop checking when the widget and panel are out of sight.

## Get started

1. Use **Nooken 0.1.0-beta or later** with the Tailscale extension included. Install Tailscale on the computer running Nooken and sign in with the Tailscale app.
2. Open **Settings → Integrations → Plugins → Tailscale** and choose **Enable**. In a managed Linux or WSL player, `nooken plugin install tailscale` opens the catalog entry for review.
3. Select the widget to open **Devices**. You can also open Tailscale from the game’s Devices screen when the widget is hidden.

**Disconnect changes the real connection on this computer.** If you use Tailscale for remote access, disconnecting can end your session. To clear the HUD without interrupting that connection, turn off **Show widget** in the plugin settings or hide Tailscale in **Edit HUD**.

## Make it fit

Drag the right edge of the widget column. At the narrowest width, the status dot, text and count stay together. As space returns, the widget brings back the buttons, IP and device name. When the whole column runs short of height it drops the action row. The full panel is always available by selecting the card.

![Narrow Tailscale status above the clock in the light game theme](media/readme/compact.webp)

- **Connected** describes this computer. **1 of 2 online** counts only the other devices reported by the client. A device being online does not guarantee that a particular service is accessible.
- **Copy IP** copies the first local Tailscale address, preferring IPv4. Disconnecting clears the address and count. The card’s tooltip also carries the full details when space is tight.
- **Connect** and **Disconnect** operate the local client. When sign-in is required, finish authentication with Tailscale.

## Find a device or transfer a file

![Devices panel showing the Boathouse peer, hostname, IPv6 address, Send files and Connect](media/readme/devices.webp)

Search by device name, DNS name or address. Use the arrow keys and Enter to select a row. Copy a hostname or IP, choose **Send files** for an eligible Taildrop destination, or open **Connect** for SSH options. **Transfers** can receive files into a folder you choose. **Settings** changes preferences on this computer, subject to your client and account permissions.

The screenshots use sample devices in a running copy of Nooken. Try the [offline UI guide](https://github.com/nooken-dev/nooken/blob/main/docs/ui-preview.html#guide-plugins) with sample data.

## Access and troubleshooting

The [manifest](manifest.json) declares `tailscale_client`. This first-party extension reads the local client’s status, devices, addresses and preferences. User actions can change the connection and preferences, open a terminal or sign-in page, and send or receive files. The extension uses the existing Tailscale account. It does not ask for an API key. Status refreshes every eight seconds by default while the HUD card or panel is visible. The [game setting](https://github.com/nooken-dev/nooken/blob/main/game/game.toml) `ui.tailscale.poll_seconds` accepts 2–60 seconds.

- **Missing client** — Check the `tailscale` command on Linux or macOS. The host also checks the macOS application and the standard Windows installation. WSL prefers a Linux client and falls back to the Windows installation. Open the panel and refresh after installing or signing in.
- **Missing extension** — Check that the desktop build includes `tailscale`. The source archive is a build input. It cannot be installed as a profile ZIP.
- **No controls** — Widen the widget or open the panel. If an action fails, check the local client’s permission message and the destination’s availability.

## Build the Rust widget logic

The [Rust guest](rust/src/lib.rs) uses the [Nooken Rust SDK](https://crates.io/crates/nooken) and exports the API 1 entry point. The [host](godot/plugin.gd) owns the native HUD and CLI. It sends the guest only the locale, connection state and two counts. Device names, addresses and file paths stay outside the guest. The [worker adapter](godot/summary.gd) ignores superseded replies. Offline Web previews without the native worker use a local count.

Run these commands from the Nooken Plugins repository root with Rust 1.94 or later and the default Cargo target directory.

```sh
rustup target add wasm32-unknown-unknown
cd plugins/tailscale/rust
cargo test --locked
cargo build --locked --release --target wasm32-unknown-unknown
cp target/wasm32-unknown-unknown/release/nooken_tailscale.wasm ../godot/status.wasm
cd ../../..
python3 scripts/package_source.py tailscale
```

The checked-in module ships with the [source archive](../../README.md). Run the [Tailscale suite](https://github.com/nooken-dev/nooken/blob/main/tests/game/tailscale_test.gd) in a [prepared Linux QA build](https://github.com/nooken-dev/nooken/blob/main/tests/README.md). The default suite uses a disposable CLI. Add `-- --sweep-widths` to check every integer width from 168 through 544 in both HUD styles.
