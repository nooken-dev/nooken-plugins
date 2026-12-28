# GNOME UI for Puffin Bay

Download [gnome-theme.zip](../../game/assets/art/samples/addons/gnome-theme.zip).
Use a Puffin Bay build with circular window controls, filled recipe icons and compact Paint switches.
Open **Settings → Integrations → Plugins → Install from ZIP**. Open **GNOME UI**
to review the permission and enable it. Choose **Light**, **Dark**, or **System**
in **Appearance**. Disable GNOME UI from its plugin page to restore the underlying
appearance. If another interface takes precedence, disable it in Plugins.

Open the [GNOME UI chapter](../../docs/ui-preview.html#guide-gnome-ui) with a
browser. Open Display & graphics to try the boxed Rendering, Display and
Effects groups. Use the sidebar search button or Ctrl+F to filter categories.
Sidebar rules separate Connectivity, display and desktop controls, island and
integrations, and System. Narrow the window to use the same order in the header picker.
Open Computer settings and Customize dock to try the same frame with Back and a
responsive content pane. The island HUD uses compact shortcuts, pockets and widgets.

## GNOME 51.2 sources

| Reference | Values used in Paint |
| --- | --- |
| [Libadwaita 1.10.0 colors](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/stylesheet/_colors.scss) and [accent source](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/adw-accent-color.c) | Light and dark window, view, sidebar, card, and popover roles, blue accent and focus |
| [Libadwaita widget styles](https://gitlab.gnome.org/GNOME/libadwaita/-/tree/1.10.0/src/stylesheet/widgets) | Button, entry, switch, selection, sidebar, header bar and menu states, 9 px control, 12 px card and 15 px popover corners |
| [Libadwaita window controls](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/stylesheet/widgets/_header-bar.scss) | 24 px circles around 16 px symbols, 34 px hit targets with 3 px gaps, and neutral hover and pressed feedback |
| [GNOME Settings 51.2 window definition](https://gitlab.gnome.org/GNOME/gnome-control-center/-/blob/51.2/shell/cc-window.blp) and [navigation split view](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/adw-navigation-split-view.c) | 980 × 640 Settings target, separate header bars, quarter-width sidebar, category picker at 550 px |
| [Boxed lists](https://developer.gnome.org/hig/patterns/containers/boxed-lists.html) and [Libadwaita list styles](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/stylesheet/widgets/_lists.scss) | Centered preference groups, action rows with subtitles, row separators, and trailing controls |
| [Libadwaita card styles](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/1.10.0/src/stylesheet/widgets/_misc.scss) | Soft shadows and subtle outlines around preference groups |
| [Adwaita Fonts 51.0](https://download.gnome.org/sources/adwaita-fonts/51/) and [GNOME interface defaults](https://gitlab.gnome.org/GNOME/gsettings-desktop-schemas/-/blob/51.0/schemas/org.gnome.desktop.interface.gschema.xml.in) | Unmodified Adwaita Sans, with 11 pt rendered at 15 whole pixels in Paint at 100% |
| [Adwaita Icon Theme 51.0](https://download.gnome.org/sources/adwaita-icon-theme/51/) | Original 16-unit symbolic paths drawn with Paint foreground colors. Multi-path SVGs are combined into a single same-color path. |
| [GNOME Shell 51.2 stylesheets](https://gitlab.gnome.org/GNOME/gnome-shell/-/tree/51.2/data/theme) | Solid panel backgrounds and state colors for the HUD, and the dash surface for pockets |

The recipe uses the GNOME Settings application and Libadwaita controls as its
reference. Puffin Bay renders this recipe with Godot, with the game's menu
content, canvas scaling, focus behavior and motion. GTK's text rasterization,
window shadows, responsive breakpoints and GNOME Shell surfaces can differ
in a pixel comparison.

## Release 1.1.2

The package includes a GNOME UI icon for the Plugins directory and its details page.
See the [GNOME UI guide](../../docs/ui-preview.html#guide-gnome-ui).

### Release 1.1.1

Hosted windows and Window appearance previews use circular Adwaita title-bar
controls and the original minimize, maximize, restore and close symbols.
Open the [GNOME UI guide](../../docs/ui-preview.html#guide-gnome-ui) for the
Window appearance example.

### Release 1.1.0

This release extends the Adwaita preferences layout to Settings subpages and
updates the island HUD with GNOME Shell colors and smaller controls. Try the
[GNOME UI guide](../../docs/ui-preview.html#guide-gnome-ui) for installation,
navigation, and control states.

Build the ZIP and its browser guide from the repository root.

```sh
python3 scripts/package_interface_theme.py --source plugins/gnome-theme --output gnome-theme.zip
python3 scripts/ui_guide.py --standalone target/gnome-ui-guide.html
```

Publish the ZIP and standalone HTML together. The chapter opens at
`gnome-ui-guide.html#guide-gnome-ui`. [Distribution notices](LICENSE.txt).
