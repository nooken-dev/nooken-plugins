# Christmas in Nooken

Build a winter village with 24 seasonal pieces and three ready-to-place layouts. Step inside the Candy cottage or Alpine lodge, set out cocoa and cookies, and put New Year fireworks outside.

![Christmas in Nooken illustrated poster featuring a decorated spruce between two snowy cottages](docs/media/readme/poster.webp)

## Get started

1. Search for Christmas in **Settings → Integrations → Plugins → Browse plugins**, or run `nooken plugin install christmas` in a Linux or WSL terminal.
2. Enable **Christmas in Nooken** under **Settings → Integrations → Plugins**.
3. Open **Builder → Christmas** to choose an individual piece or place a layout.

Christmas is available in Nooken 0.1.0-beta builds that include the extension. Placed pieces stay on your island when you turn the collection off.

## Start with a layout

### Village square

A spruce and two enterable homes, framed by lanterns, a snowman, a reindeer and gifts.

![Village square in the Builder collection](docs/media/readme/christmas-square.webp "Village square")

### Cocoa break

A sofa and chair around a Yule table set with cocoa, gingerbread, cookies and a tiny fir.

![Cocoa break in the Builder collection](docs/media/readme/christmas-cocoa.webp "Cocoa break")

### New Year’s Eve

A midnight clock, gifts and two firework fountains. Place this layout outdoors.

![New Year’s Eve in the Builder collection](docs/media/readme/christmas-eve.webp "New Year’s Eve")

## All 24 pieces

Hang the Holly wreath and Fairy lights on a wall. Use a table to display small decorations. The Midnight clock shows local time, and New Year stars need outdoor space.

### Village & outdoors

| Starry spruce | Candy cottage | Alpine lodge | Bell reindeer |
| --- | --- | --- | --- |
| ![Starry spruce](docs/media/christmas-tree.webp) | ![Candy cottage](docs/media/gingerbread-house.webp) | ![Alpine lodge](docs/media/winter-chalet.webp) | ![Bell reindeer](docs/media/reindeer.webp) |

| Snowman | Noel lantern | Gift pile | New Year stars |
| --- | --- | --- | --- |
| ![Snowman](docs/media/snowman.webp) | ![Noel lantern](docs/media/winter-lantern.webp) | ![Gift pile](docs/media/holiday-gifts.webp) | ![New Year stars](docs/media/new-year-stars.webp) |

### Furniture & walls

| Sleigh sofa | Holly chair | Yule table | Snowflake rug |
| --- | --- | --- | --- |
| ![Sleigh sofa](docs/media/sleigh-sofa.webp) | ![Holly chair](docs/media/holly-chair.webp) | ![Yule table](docs/media/yule-table.webp) | ![Snowflake rug](docs/media/snowflake-rug.webp) |

| Yule fireplace | Holly wreath | Fairy lights | Midnight clock |
| --- | --- | --- | --- |
| ![Yule fireplace](docs/media/stocking-hearth.webp) | ![Holly wreath](docs/media/holly-wreath.webp) | ![Fairy lights](docs/media/light-garland.webp) | ![Midnight clock](docs/media/midnight-clock.webp) |

### Tabletop & small decorations

| Tiny fir | Ornaments | Gingerbread | Cookie plate |
| --- | --- | --- | --- |
| ![Tiny fir](docs/media/tabletop-fir.webp) | ![Ornaments](docs/media/bauble-stand.webp) | ![Gingerbread](docs/media/gingerbread.webp) | ![Cookie plate](docs/media/cookie-plate.webp) |

| Hot cocoa | Candy canes | Snow globe | North Pole rail |
| --- | --- | --- | --- |
| ![Hot cocoa](docs/media/holiday-cocoa.webp) | ![Candy canes](docs/media/candy-canes.webp) | ![Snow globe](docs/media/snow-globe.webp) | ![North Pole rail](docs/media/toy-train.webp) |

## Build from source

From the Nooken game checkout on Linux or WSL, set the path to this repository’s plugin sources and start the game.

```sh
NOOKEN_PLUGIN_SOURCE=/path/to/nooken-plugins/plugins NOOKEN_EXTERNAL_PLUGINS=christmas bash scripts/launch/linux.sh
```

The [Rust SDK guest](guest/) supplies the layout recipes and search terms at activation. The [Godot adapter](godot/) uses Nooken’s Builder, scenes and shaders to place and render them.

After editing the guest, build WebAssembly and copy it into the extension from the plugins checkout.

```sh
rustup target add wasm32-unknown-unknown
cargo build --locked --release --target wasm32-unknown-unknown --manifest-path plugins/christmas/guest/Cargo.toml
cp plugins/christmas/guest/target/wasm32-unknown-unknown/release/nooken_christmas.wasm plugins/christmas/godot/builder.wasm
```

[Plugin guide](https://github.com/nooken-dev/nooken/blob/main/docs/Plugins.md) · [Builder and plugin controls](https://github.com/nooken-dev/nooken/blob/main/docs/ui-preview.html#guide-plugins) · [Nooken Rust SDK](https://crates.io/crates/nooken)
