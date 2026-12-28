extends RefCounted
## Tailnet treatments built with the game's shared control metrics.
const U := preload("res://ui/paint.gd")
const MUTED := &"tailscale.idle"
const ONLINE := &"tailscale.online"
const OFFLINE := &"tailscale.offline"
const FOCUS := &"tailscale.focus"
const CONTROL := &"tailscale.control"
const EDGE := &"tailscale.control_edge"
static var _mono: SystemFont


static func action(parent: Node, text: String, pressed: Callable, icon := "", primary := false) -> Button:
    var button := U.button(parent, text, pressed, U.PINE if primary else CONTROL, U.WHITE if primary else U.INK,
        icon, U.COMPACT)
    button.focus_mode = Control.FOCUS_ALL
    if not primary:
        U.style_button(button, CONTROL, U.INK, U.R_SMALL, U.MD, EDGE)
        button.add_theme_stylebox_override("hover", U.plate(&"tailscale.control_hover", U.R_SMALL, U.MD, 0, 0, EDGE, U.RULE))
    button.add_theme_stylebox_override("focus", U.focus_ring(U.R_SMALL, FOCUS))
    return button


static func icon_button(parent: Node, icon: String, label: String, pressed: Callable) -> Button:
    var button := U.round_btn(parent, icon, label, pressed, U.DENSE, U.CLEAR, MUTED)
    button.focus_mode = Control.FOCUS_ALL
    button.add_theme_stylebox_override("hover", U.plate(&"tailscale.hover", U.R_SMALL))
    button.add_theme_stylebox_override("pressed", U.plate(&"tailscale.control_hover", U.R_SMALL))
    button.add_theme_stylebox_override("focus", U.focus_ring(U.R_SMALL, FOCUS))
    return button


static func selection(button: Button, tab := false) -> void:
    var radius: Variant = 0 if tab else U.R_CHIP
    var inset: Variant = U.MD if tab else 0
    var selected := U.plate(U.CLEAR if tab else &"tailscale.selected", radius, inset)
    var hovered := U.plate(&"tailscale.hover" if tab else &"tailscale.selected_hover", radius, inset)
    if tab:
        for paint in [selected, hovered]:
            U.bind_appearance(paint, ^"border_width_bottom", func(): return U.px(U.FOCUS))
            U.bind_color(paint, ^"border_color", FOCUS)
    button.add_theme_stylebox_override("hover", U.plate(&"tailscale.hover", radius, inset))
    button.add_theme_stylebox_override("pressed", selected)
    button.add_theme_stylebox_override("hover_pressed", hovered)
    button.add_theme_stylebox_override("focus", U.focus_ring(U.R_CHIP, FOCUS, U.FOCUS, true))


static func field(parent: Node, hint: String, value := "") -> LineEdit:
    var input := U.input(parent, hint, value, U.COMPACT)
    U.type_size(input, U.SMALL)
    var background := U.plate(&"tailscale.field", U.R_CONTROL, U.MD, U.XS, 0, EDGE, U.RULE)
    input.add_theme_stylebox_override("normal", background)
    input.add_theme_stylebox_override("read_only", background)
    input.add_theme_stylebox_override("focus", U.focus_ring(U.R_CONTROL, FOCUS, U.FOCUS, true))
    return input


static func line(parent: Node) -> Panel:
    var rule := U.panel(parent, &"tailscale.rule", 0)
    U.min_height(rule, U.RULE)
    return rule


static func dot(parent: Node) -> Panel:
    var marker := U.panel(parent, OFFLINE, U.R_TRACK)
    U.min_width(marker, U.SM)
    U.min_height(marker, U.SM)
    marker.size_flags_vertical = U.MID
    return marker


static func paint_dot(marker: Panel, online: bool) -> void:
    marker.add_theme_stylebox_override("panel", U.plate(ONLINE if online else OFFLINE, U.R_TRACK))


static func address(label: Label) -> void:
    if not _mono:
        _mono = SystemFont.new()
        _mono.font_names = PackedStringArray(["Cascadia Mono", "Menlo", "DejaVu Sans Mono", "Consolas", "monospace"])
    U.bind_appearance(label, ^"theme_override_fonts/font", func(): return _mono)


static func device_icon(device: Dictionary) -> String:
    if str(device.get("os", "")).to_lower() in ["android", "ios"]: return "phone"
    var name := str(device.get("name", "")).to_lower()
    if "laptop" in name or "macbook" in name or "notebook" in name: return "laptop"
    return "desktop"


static func platform_name(os: String) -> String:
    match os.to_lower():
        "macos", "darwin": return "macOS"
        "ios": return "iOS"
        "freebsd": return "FreeBSD"
        _: return os.capitalize()


static func connection_state(button: Button, connected: bool) -> void:
    U.set_toggle(button, connected)
    U.min_width(button, U.SHORT)
    # Keep the shared On track behind the paper-colored thumb.
    if connected: return
    U.style_button(button, U.CLEAR, U.INK, U.R_SMALL, U.SM, EDGE)
    button.add_theme_stylebox_override("hover", U.plate(&"tailscale.hover", U.R_SMALL, U.SM, 0, 0, EDGE, U.RULE))
    button.add_theme_stylebox_override("focus", U.focus_ring(U.R_SMALL, FOCUS))
