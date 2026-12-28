extends ScrollContainer

const Style := preload("res://plugins/external/tailscale/panel_style.gd")
const U := Style.U

signal copied(value: String, label: String)
signal send_requested
signal connect_requested(login: String, use_tailscale: bool)

var body: VBoxContainer
var _detail: VBoxContainer
var _empty: Label
var _icon: TextureRect
var _name: Label
var _state: Label
var _dot: Panel
var _network: VBoxContainer
var _values := []
var _addresses: VBoxContainer
var _actions: HBoxContainer
var _send: Button
var _connect: Button
var _menu: PanelContainer
var _current := false
var _login: LineEdit
var _tailscale_ssh: Button
var _device_id := ""
var _device_glyph := ""


func setup() -> void:
    name = "TailscaleDeviceDetails"
    horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    follow_focus = true
    body = U.col(self, U.SM)
    U.stretch(body)
    _empty = U.wrap(U.txt(body, "", U.SMALL, Style.MUTED, U.REGULAR))
    _detail = U.col(body, U.LG)

    var identity := U.row(_detail, U.MD)
    var tile := U.sheet(identity, &"tailscale.hover", U.R_SMALL, U.MD, U.SM)
    tile.size_flags_vertical = U.MID
    _icon = U.glyph(tile, "desktop", U.ICON, Style.MUTED)
    var info := U.col(identity, U.XS)
    U.stretch(info)
    _name = U.trim(U.txt(info, "", U.HEADING, U.INK, U.HEAVY))
    var presence := U.row(info, U.SM)
    _dot = Style.dot(presence)
    _state = U.trim(U.txt(presence, "", U.SMALL, Style.MUTED, U.REGULAR))

    _network = U.col(_detail, U.XS)
    U.txt(_network, L10n.text("Network"), U.SMALL, U.INK, U.STRONG)
    _addresses = U.col(_network, U.XS)

    _actions = U.row(_detail, U.SM)
    _send = Style.action(_actions, "Send files", func(): send_requested.emit(), "send", true)
    _send.name = "TailscaleSendFiles"
    _connect = Style.action(_actions, "Connect", _toggle_menu, "terminal")
    _connect.name = "TailscaleConnectMenu"
    _connect.toggle_mode = true
    _connect.tooltip_text = L10n.text("Show SSH connection options")

    _menu = U.sheet(_detail, &"tailscale.sidebar", U.R_SMALL, U.MD, U.MD)
    _menu.name = "TailscaleSSHMenu"
    var options := U.col(_menu, U.SM)
    var menu_header := U.row(options, U.SM)
    U.stretch(U.txt(menu_header, L10n.text("Connect via SSH"), U.SMALL, U.INK, U.STRONG))
    Style.icon_button(menu_header, "close", "Close SSH options", func(): close_menu(true))
    _login = Style.field(options, "SSH username (optional)")
    _login.name = "TailscaleSSHUsername"
    _login.accessibility_name = L10n.text("SSH username, optional")
    _login.max_length = 64
    _method(options, L10n.text("OpenSSH"), L10n.text("Uses your system SSH client and its configured credentials."), false).name = "TailscaleSSH"
    _tailscale_ssh = _method(options, L10n.text("Tailscale SSH"), L10n.text("Uses your tailnet identity. The destination must have Tailscale SSH enabled."), true)
    _tailscale_ssh.name = "TailscaleSSHViaTailnet"
    close_menu()


func display(device: Dictionary, current: bool, running: bool, activity: bool, local_state: String,
        platform: String, is_exit: bool, empty_text: String) -> void:
    _current = current
    _detail.visible = not device.is_empty()
    _empty.visible = not _detail.visible
    if not device:
        _empty.text = empty_text
        close_menu()
        return
    var id: String = device.id
    if _device_id != id:
        _device_id = id
        _login.clear()
        close_menu()
    _name.text = device.name
    var glyph := Style.device_icon(device)
    if glyph != _device_glyph:
        _device_glyph = glyph
        U.glyph_icon(_icon, glyph, Style.MUTED)
    var online: bool = running if current else device.online
    var status := local_state if current else (L10n.text("Online") if online else L10n.text("Offline"))
    var metadata: Array[String] = [status]
    var os: String = device.get("os", "")
    if current: metadata.append("This device")
    if os: metadata.append(Style.platform_name(os))
    if is_exit: metadata.append("Exit node in use")
    _state.text = " · ".join(metadata)
    if not _dot.has_meta("online") or _dot.get_meta("online") != online:
        _dot.set_meta("online", online)
        Style.paint_dot(_dot, online)
    _render_network(device, current)
    _send.disabled = not running or activity or not device.get("can_send", false)
    _send.tooltip_text = L10n.text("Choose files to send to this device") if device.get("can_send", false) else L10n.text("Taildrop is unavailable for this device")
    _connect.disabled = not running or device.get("ips", []).is_empty()
    _tailscale_ssh.visible = platform != "macOS"
    if _connect.disabled or current: close_menu()
    else: _show_overview(not _menu.visible)


func close_menu(restore_focus := false) -> void:
    _menu.hide()
    _show_overview(true)
    _connect.set_pressed_no_signal(false)
    set_process_input(false)
    if restore_focus and _connect.is_visible_in_tree() and not _connect.disabled: _connect.grab_focus()


func _toggle_menu() -> void:
    if _menu.visible:
        close_menu(true)
    else:
        _show_overview(false)
        _menu.show()
        _connect.set_pressed_no_signal(true)
        set_process_input(true)
        _login.grab_focus.call_deferred()


func _show_overview(on: bool) -> void:
    _network.visible = on and _addresses.get_child_count() > 0
    _actions.visible = on and not _current


func _input(event: InputEvent) -> void:
    if _menu.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
        close_menu(true)
        get_viewport().set_input_as_handled()


func _network_row(label: String, address: String, key: String) -> void:
    var row := U.row(_addresses, U.SM)
    var caption := U.txt(row, label, U.CAPTION, Style.MUTED, U.REGULAR)
    U.min_width(caption, U.TOGGLE)
    Style.icon_button(row, "copy", "Copy " + label, func(): copied.emit(address, label)).name = key
    var value := U.trim(U.txt(row, address, U.CAPTION, U.INK, U.REGULAR))
    value.name = "AddressValue"
    value.mouse_filter = Control.MOUSE_FILTER_PASS
    value.tooltip_text = address
    Style.address(value)


func _render_network(device: Dictionary, current: bool) -> void:
    var dns: String = device.get("dns", "")
    var ips: PackedStringArray = device.get("ips", PackedStringArray())
    var values := [dns, ips, current]
    if values == _values: return
    _values = values
    U.clear(_addresses)
    if dns: _network_row(L10n.text("Hostname"), dns, "TailscaleCopyDNS")
    var ip4_name := "TailscaleCopyLocalIP" if current else "TailscaleCopyPeerIP"
    for address in ips:
        if ":" in address: _network_row(L10n.text("IPv6 address"), address, "TailscaleCopyIPv6")
        else: _network_row(L10n.text("IPv4 address"), address, ip4_name)


func _method(options: Control, title: String, explanation: String, use_tailscale: bool) -> Button:
    var button := U.button(options, "", func():
        var login := _login.text
        close_menu(true)
        connect_requested.emit(login, use_tailscale), Style.CONTROL, U.INK, "", U.HERO)
    button.focus_mode = Control.FOCUS_ALL
    button.accessibility_name = title + ". " + explanation
    var padding := U.pad(button, U.MD, U.XS)
    U.fill(padding)
    var line := U.row(padding, U.SM)
    var copy := U.col(line, 0, BoxContainer.ALIGNMENT_CENTER)
    U.stretch(copy, true)
    U.txt(copy, title, U.SMALL, U.INK, U.STRONG)
    U.wrap(U.txt(copy, explanation, U.CAPTION, Style.MUTED, U.REGULAR))
    U.glyph(line, "right", U.ICON_SM, Style.MUTED).size_flags_vertical = U.MID
    var fit := func(): button.custom_minimum_size.y = maxf(U.px(U.HERO), padding.get_combined_minimum_size().y)
    padding.minimum_size_changed.connect(fit)
    U.watch_palette(button, fit)
    fit.call()
    return button
