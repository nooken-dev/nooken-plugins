# Moon

Choose **Moon** in the dock or Travel. The [island guide](https://github.com/nooken-dev/nooken/blob/main/docs/IslandGuide.md#fly-to-the-moon) covers building, travel and the habitat.

![A lunar landing on the cratered Moon](docs/media/readme/moon-landing.webp)

This is a first-party Godot extension. Select `moon` with `NOOKEN_EXTERNAL_PLUGINS` when building or use the [source package](../../README.md). It uses no network permissions or external content. Its models, starfield, shaders, terrain, cabin, starter layout, flight and artwork are under `godot/`.

The native bridge reads the plugin's `catalog.json` and `areas.json` at compile time so saves remain readable even with the Godot extension disabled. Rebuild the bridge when changing either file. The host supplies shared inventory, navigation, lighting, accessibility and profile storage.

The rocket flies between open ground and the lunar surface. On the outbound flight, the camera follows the rocket's bank as Earth recedes and the cratered Moon grows ahead. An indoor stop, including either Office floor, uses a two-way teleport pad. Both follow the host travel speed and reduced motion settings.

Ultra keeps the lunar surface sharp and supports Cinematic lighting. In High, Distance blur softens distant terrain and solid objects while keeping the sky and helmet glass sharp.

Each comet emits grains along its curved path. The GPU uses their birth times to move them independently of the head. The teleport pad uses the same particle seeds for rising sparks and a radial burst. Its lens refracts the finished scene so glass and light move together. Both effects warm up under the loading curtain.

The surface uses metres of longitude at the equator and metres along a meridian. Its circumference is 120 m. The build belt keeps houses away from the polar singularities and leaves a clear crossing at the map boundary. The paint shader and camera use the same elevation function. Materials and the illustrated sky are continuous across the join.

Click a Lunar rover or press **E** to board. Use the movement keys to drive around the Moon and **E** or **Esc** to park. The wheels follow the terrain and basalt beyond the marked build belt. Try the interaction in the [offline Moon guide](https://github.com/nooken-dev/nooken/blob/main/docs/ui-preview.html#guide-hud).

Run [Moon QA](https://github.com/nooken-dev/nooken/blob/main/tests/README.md) with an isolated profile. `res://qa/miniatures.gd` accepts `-- --moon` for the Builder atlas.
