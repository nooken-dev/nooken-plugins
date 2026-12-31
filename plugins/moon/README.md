# Moon

In Nooken 0.2.3-beta or later, open **Settings ? Integrations ? Plugins ? Browse plugins**, search for **Moon**, then select **Install** and **Enable**. You can also download [moon.zip](https://github.com/nooken-dev/nooken-plugins/releases/download/moon-v1.2.0/moon.zip) and choose **Install from ZIP**. Visit a Moon base from Travel or the dock.

![A lunar landing on the cratered Moon](docs/media/readme/moon-landing.webp)

This first-party package runs native Godot scripts with the player's access. Nooken verifies the exact archive against the releases trusted by your player before loading any code. Moon uses no network services. Disabling or removing the package keeps your saved buildings, rover and inventory. Re-enable or reinstall it to visit again.

The models, starfield, shaders, terrain, cabin, starter layout, flight, artwork and placement rules live under `godot/`. The host supplies shared inventory, navigation, lighting, accessibility and profile storage. Build the deterministic release with `python3 plugins/moon/build.py target/moon.zip` from the plugin repository. Changes to the package require a new version and a reviewed player trust entry before catalog publication.

The rocket flies between open ground and the lunar surface. On the outbound flight, the camera follows the rocket's bank as Earth recedes and the cratered Moon grows ahead. An indoor stop, including either Office floor, uses a two-way teleport pad. Both follow the host travel speed and reduced motion settings.

Ultra keeps the lunar surface sharp and supports Cinematic lighting. In High, Distance blur softens distant terrain and solid objects while keeping the sky and helmet glass sharp.

Each comet emits grains along its curved path. The GPU uses their birth times to move them independently of the head. The teleport pad uses the same particle seeds for rising sparks and a radial burst. Its lens refracts the finished scene so glass and light move together. Both effects warm up under the loading curtain.

The surface uses metres of longitude at the equator and metres along a meridian. Its circumference is 120 m. The build belt keeps houses away from the polar singularities and leaves a clear crossing at the map boundary. The paint shader and camera use the same elevation function. Materials and the illustrated sky are continuous across the join.

Click a Lunar rover or press **E** to board. Use the movement keys to drive around the Moon and **E** or **Esc** to park. The wheels follow the terrain and basalt beyond the marked build belt.

Run [Moon QA](https://github.com/nooken-dev/nooken/blob/main/tests/README.md) with an isolated profile. Set `NOOKEN_QA_MOON_PACKAGE` to the absolute path of the reviewed ZIP.
