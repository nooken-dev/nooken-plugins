# Hermes Agent for Nooken

Meet Hermes on the island, see when she's thinking or using a tool, and open the official Hermes Webapp to chat and approve requests. Delegated helpers appear and leave as their work progresses.

![Hermes beside the player on the island](media/hermes-island.webp)

[Plugin page](https://plugins.nooken.dev/plugin/?slug=hermes) · [Watch the island demo and dashboard launch](media/hermes-demo.mp4) · [UI guide](https://github.com/nooken-dev/nooken-plugins/releases/download/hermes-v1.4.0/guide.html#guide-hermes)

## Install

1. Use Nooken **1.7.1** or later on Linux or in the Nooken WSL distribution. Download [hermes.zip](https://github.com/nooken-dev/nooken-plugins/releases/download/hermes-v1.4.0/hermes.zip) and choose **Install from ZIP** in **Settings → Integrations → Plugins**.
2. Open **Hermes Agent → Review dependency setup**. On Ubuntu, **Open Ubuntu installer** opens APT to review the archive packages. Use **Open setup instructions** to review the [official Nous Research installer](https://hermes-agent.nousresearch.com/). If you need it, **Copy setup command** puts the exact command on your clipboard so you can run it in a terminal in the same environment as Nooken.
3. Enable Hermes Agent after reviewing its access. Download and extract the [Hermes companion](https://github.com/nooken-dev/nooken-plugins/releases/download/hermes-v1.4.0/hermes-observer.zip). In the extracted folder, install the observer in the Hermes profile and launch the companion.

~~~sh
profile="${HERMES_HOME:-$HOME/.hermes}"
install -d -m 700 "$profile/plugins/nooken"
install -m 600 nooken/plugin.yaml nooken/__init__.py "$profile/plugins/nooken/"
hermes plugins enable nooken
python3 serve.py
~~~

Restart a running Hermes gateway to load the observer. Keep the companion running while you use the plugin. Select Hermes or press **E** nearby to open the Webapp. You can also select **Run** beside **Open Hermes dashboard** in the plugin settings. The companion can start the Webapp on request. If you already have a Webapp running, use `python3 serve.py --dashboard-url https://example.com` with its actual HTTPS or loopback HTTP address.

To let Hermes configure the island, register the [Nooken MCP server](https://github.com/nooken-dev/nooken/blob/main/platform/linux/mcp/README.md#connect-a-client) in your Hermes profile’s `config.yaml`. Replace the example path with the absolute path to your installed `nooken-mcp`.

```yaml
mcp_servers:
  nooken:
    command: /home/your-user/.local/bin/nooken-mcp
```

Restart the gateway and start a new chat. Try asking Hermes to make it a rainy day, read back the settings, or explore a room. Questions from a Hermes reply show an attention cue. Select Hermes to answer in her Webapp. The game’s separate yes/no confirmation tool requires a managed agent window.

![Hermes using a laptop during a simulated tool call](media/hermes-working.webp)

The `loopback_http` permission lets Nooken read the companion at `http://127.0.0.1:37453/activity` and open `/dashboard` when you request it. The observer supplies activity phases and short redacted reply previews. The full conversation stays in Hermes. Disabling the plugin removes its visitors and stops polling. Hermes sessions can continue after you close Nooken.

## Build and test

From the Nooken checkout with its plugins submodule initialized, use Python 3.11 or later and Rust 1.94 or later.

~~~sh
rustup target add wasm32-unknown-unknown
python3 plugins/hermes/build.py
python3 -m unittest discover -s plugins/tests
~~~

The build writes `target/plugins/hermes.zip`. [Plugin manifest](plugin.json) · [Rust guest](guest/src/lib.rs) · [Companion and observer](observer/) · [SDK capabilities](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md#loopback-services-and-visitors)
