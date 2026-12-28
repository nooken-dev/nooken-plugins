extends RefCounted
## Lay out the card with measured labels so compact mode keeps the connection state.
const Style := preload("res://plugins/external/tailscale/panel_style.gd")
const U := Style.U
const Client := preload("res://plugins/external/tailscale/client.gd")
# Use the same live monitor roles and frame as the neighboring Watch.
const INK := &"watch.widget_ink"
const MUTED := Style.MUTED
const SURFACE := &"watch.widget_surface"
const BORDER := &"watch.widget_outline"
const TRACK := &"watch.widget_track"

var _style_mode: Variant
var _card: Button
var _widgets
var _client: Client
var _body: VBoxContainer
var _header: HBoxContainer
var _logo: TextureRect
var _heading: Label
var _address: Label
var _readings: VBoxContainer
var _presence: HBoxContainer
var _dot: Panel
var _state: Label
var _peers: Label
var _actions: HBoxContainer
var _toggle: Button
var _copy: Button


func setup(card: Button, ui, client: Client, copy: Callable) -> void:
    _card = card
    _widgets = ui.widgets
    _client = client
    _body = U.col(card, U.SM, BoxContainer.ALIGNMENT_CENTER)
    U.fill(_body)
    _header = U.row(_body, U.GAP)
    _header.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
    _logo = U.texture(_header, ui.badge("tailscale"), U.ICON_FEATURE)
    var identity := U.col(_header, U.TIGHT, BoxContainer.ALIGNMENT_CENTER)
    U.stretch(identity)
    _heading = U.trim(U.txt(identity, L10n.text("Tailscale"), U.LEAD, INK, U.HEAVY))
    _address = U.trim(U.txt(identity, "", U.CAPTION, MUTED, U.TEXT))
    _address.name = "TailscaleWidgetAddress"
    Style.address(_address)
    _readings = U.col(_header, U.XXS, BoxContainer.ALIGNMENT_CENTER)
    _presence = U.row(_readings, U.SNUG, BoxContainer.ALIGNMENT_END)
    _dot = Style.dot(_presence)
    _state = U.trim(U.txt(_presence, "", U.SMALL, INK))
    _state.name = "TailscaleWidgetStatus"
    _peers = U.trim(U.txt(_readings, "", U.CAPTION, MUTED, U.REGULAR))
    _peers.name = "TailscaleWidgetPeers"
    _actions = U.row(_body, U.SM)
    _copy = U.button(_actions, "", copy, TRACK, INK, "", U.DENSE, U.SM, U.R_SMALL, U.CAPTION)
    _copy.name = "TailscaleWidgetCopy"
    _toggle = U.button(_actions, L10n.text("Connect"), client.toggle, TRACK, INK, "", U.DENSE, U.SM, U.R_SMALL, U.CAPTION)
    _toggle.name = "TailscaleWidgetToggle"
    for button: Button in [_toggle, _copy]:
        button.focus_mode = Control.FOCUS_ALL
        U.stretch(button)
        _widgets._accept_drops(button)
    _widgets.presentation_changed.connect(_restyle)
    _body.minimum_size_changed.connect(_widgets.reflow, CONNECT_DEFERRED)
    _restyle()


func _restyle() -> void:
    var themed: bool = _widgets.game_style
    if _style_mode != themed:
        _style_mode = themed
        var ink := U.INK if themed else INK
        var edge := U.CONTROL_OUTLINE if themed else BORDER
        U.style_button(_card, U.FACE if themed else SURFACE, ink, U.R_DIALOG, 0, edge, true, U.RULE, U.XXS)
        U.font_color(_heading, ink)
        for label: Label in [_address, _peers]:
            U.font_color(label, U.SOFT if themed else MUTED)
        for button: Button in [_copy, _toggle]:
            U.style_button(button, U.FACE if themed else TRACK, ink, U.R_SMALL, U.SM, edge, true, U.RULE)
        _paint_state()
    _fit()


func _paint_state() -> void:
    var online := _client.state == "Running"
    var color := &"tailscale.widget_online" if online else MUTED
    if _widgets.game_style: color = Style.ONLINE if online else U.SOFT
    U.font_color(_state, color)
    _dot.add_theme_stylebox_override("panel", U.plate(color, U.R_TRACK))


func show_reading(summary: String) -> void:
    var connected := _client.state == "Running"
    var addresses: PackedStringArray = _client.local.get("ips", PackedStringArray())
    _address.text = addresses[0] if connected and addresses else ""
    _state.text = L10n.text("Connected") if connected else (summary if summary else _client.status_label())
    _peers.text = summary if connected else ""
    _card.tooltip_text = L10n.text("Tailscale · %s") % _state.text
    for detail: String in [_client.local.get("name", ""), _address.text, _peers.text]:
        if connected and detail: _card.tooltip_text += "\n" + detail
    _card.accessibility_name = _card.tooltip_text
    _toggle.text = L10n.text("Disconnect") if connected else (
        L10n.text("Sign in") if _client.state == "NeedsLogin" else L10n.text("Connect"))
    _toggle.disabled = not _client.can_toggle()
    _toggle.visible = connected or _client.state in ["Stopped", "NeedsLogin", "NoState"]
    _copy.text = L10n.text("Copy IP")
    _copy.disabled = _address.text.is_empty()
    _copy.visible = not _copy.disabled
    _copy.tooltip_text = _address.text
    _paint_state()
    _fit()


func _padding(width: int) -> StringName:
    return U.SM if width < U.px(U.WIDGET_WIDTH) else U.LG


func _fits_actions(width: int) -> bool:
    if not (_copy.visible or _toggle.visible) or width < U.px(U.PICKER): return false
    return _actions.get_combined_minimum_size().x <= width - 2 * U.px(_padding(width))


func _text_width(label: Label, text: String) -> int:
    var font := label.get_theme_font("font")
    return ceili(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x)


func _fit() -> void:
    var width: int = _widgets.actual_width
    var narrow := width < U.px(U.WIDGET_WIDTH)
    var padding := _padding(width)
    U.inset_x(_body, padding)
    _logo.custom_minimum_size = Vector2.ONE * U.px(U.ICON_XL if narrow else U.ICON_FEATURE)
    U.type_size(_state, U.CAPTION if narrow else U.SMALL)
    _actions.visible = not _widgets.compact and _fits_actions(width)
    _peers.visible = not _peers.text.is_empty()
    _address.visible = not _address.text.is_empty()

    # Measure untrimmed text. The previous layout may have clipped these same labels.
    var room := width - 2 * U.px(padding)
    var status_width := _text_width(_state, _state.text) + U.px(U.SM) + U.px(U.SNUG)
    var reading_width := maxi(status_width, _text_width(_peers, _peers.text))
    var logo_width := ceili(_logo.custom_minimum_size.x) + U.px(U.GAP)
    var identity_width := room - logo_width - reading_width - U.px(U.GAP)
    var title := L10n.text("Tailscale")
    var full := not narrow and identity_width >= _text_width(_heading, title)
    var name: String = _client.local.get("name", "")
    if full and name and _client.state == "Running":
        var named := title + " · " + name
        if _text_width(_heading, named) <= identity_width: title = named
    _heading.text = title
    _heading.get_parent().visible = full
    _logo.visible = full or room >= logo_width + mini(status_width, U.px(U.SHORT))
    _readings.size_flags_horizontal = Control.SIZE_FILL if full else U.H
    _readings.custom_minimum_size.x = reading_width if full else 0
    _presence.alignment = BoxContainer.ALIGNMENT_END if full else BoxContainer.ALIGNMENT_BEGIN
    _state.size_flags_horizontal = Control.SIZE_FILL if full else U.H
    _state.custom_minimum_size.x = _text_width(_state, _state.text) if full else 0
    _peers.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if full else HORIZONTAL_ALIGNMENT_LEFT


func height_for(width: int, compact: bool) -> int:
    var height := ceili(_header.get_combined_minimum_size().y)
    if not compact and _fits_actions(width):
        height += U.px(U.SM) + ceili(_actions.get_combined_minimum_size().y)
    return maxi(U.px(U.HERO), height + 2 * U.px(U.SM if compact else U.MD))
