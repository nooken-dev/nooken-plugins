# Connect Hermes to Nooken

## Connect the companion

The companion shares Hermes activity and opens the Hermes Webapp when requested. Install it in the same Linux or WSL environment as Hermes and Nooken.

1. Download and extract [hermes-observer.zip](https://github.com/nooken-dev/nooken-plugins/releases/download/hermes-v1.4.1/hermes-observer.zip).
2. Open a terminal in the extracted folder and run the following commands. Use the same `HERMES_HOME` as your Hermes gateway if it uses a custom profile.

   ```sh
   profile="${HERMES_HOME:-$HOME/.hermes}"
   install -d -m 700 "$profile/plugins/nooken"
   install -m 600 nooken/plugin.yaml nooken/__init__.py "$profile/plugins/nooken/"
   hermes plugins enable nooken
   python3 serve.py
   ```

3. Restart the Hermes gateway if it was already running. Leave the companion running while you use the plugin, and enable Hermes Agent in Nooken.

If Nooken says it’s waiting for the companion, check that `serve.py` is running. If the Webapp opens but activity stays idle, check that the observer is enabled in the gateway’s Hermes profile and restart the gateway.

The plugin’s local HTTP permission lets it read activity and open the Webapp through the companion. The observer shares activity states and short redacted reply previews. Full conversations stay in Hermes.

## Use an existing Hermes Webapp

Start the companion with `python3 serve.py --dashboard-url URL`, replacing `URL` with the Webapp’s HTTPS or local HTTP address. The companion can start the Webapp for you when you use the default setup.

## Let Hermes control the island

Register the [Nooken MCP server](https://github.com/nooken-dev/nooken/blob/main/platform/linux/mcp/README.md#connect-a-client) in your Hermes profile’s `config.yaml`. Use the absolute path to your installed `nooken-mcp`.

```yaml
mcp_servers:
  nooken:
    command: /home/your-user/.local/bin/nooken-mcp
```

Restart the gateway and open a new chat. Try asking Hermes to make it a rainy day or explore a room. Nooken’s separate yes/no confirmation tool requires a managed agent window.

[Return to the plugin guide](../README.md) · [Build and release documentation](../../../README.md#build-and-release)
