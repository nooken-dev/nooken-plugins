extends PanelContainer

const Style := preload("res://plugins/external/tailscale/panel_style.gd")
const U := Style.U
const Client := preload("res://plugins/external/tailscale/client.gd")
const Inspector := preload("res://plugins/external/tailscale/inspector.gd")
const Preferences := preload("res://plugins/external/tailscale/preferences.gd")
const LOCAL := "@this-device"
const TABS := {"devices": "Devices", "transfers": "Transfers", "settings": "Settings"}

var _plugin
var _client: Client
var _body: VBoxContainer
var _page_area: Control
var _status: Label
var _connection_dot: Panel
var _toggle: Button
var _refresh: Button
var _tab := "devices"
var _tabs: Dictionary[String, Button] = {}
var _notice: Label
var _notice_timer := Timer.new()
var _feedback := ""
var _feedback_failed := false
var _manual_refresh := false
var _devices: HBoxContainer
var _sidebar: PanelContainer
var _search: LineEdit
var _list_hint: Label
var _list_scroll: ScrollContainer
var _list: VBoxContainer
var _transfer_content: VBoxContainer
var _rows: Dictionary[String, Button] = {}
var _visible_devices: Dictionary[String, Dictionary] = {}
var _device_snapshot: Array = []
var _selection := ""
var _inspector: Inspector
var _preferences: Preferences
var _transfers: ScrollContainer
var _receive: Button
var _transfer_note: Label
var _cancel: Button


func setup(plugin) -> void:
    name = "TailscalePanel"
    _plugin = plugin
    _client = plugin.client
    add_theme_stylebox_override("panel", U.plate(&"tailscale.surface", U.R_GROUP, U.XXL, U.LG))
    _body = U.col(self, U.MD)
    _build_header()
    _build_tabs()
    _page_area = Control.new()
    _page_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _body.add_child(_page_area)
    U.stretch(_page_area, true)
    _build_devices()
    _build_transfers()
    _preferences = Preferences.new()
    _page_area.add_child(_preferences)
    U.fill(_preferences)
    _preferences.setup(_client)
    _preferences.body.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
    _notice_timer.one_shot = true
    _notice_timer.ignore_time_scale = true
    add_child(_notice_timer)
    _notice_timer.timeout.connect(_clear_feedback)
    _client.changed.connect(_sync)
    _client.action_done.connect(_result)
    get_viewport().size_changed.connect(_fit)
    U.watch_palette(self, _fit)
    _show("devices")


func _build_header() -> void:
    var row := U.row(_body, U.MD)
    U.texture(row, _plugin.app.ui.badge("tailscale"), U.ICON_FEATURE)
    var title := U.col(row, 0)
    U.stretch(title)
    U.txt(title, L10n.text("Tailscale"), U.TITLE, U.INK, U.HEAVY)
    var presence := U.row(title, U.SM)
    _connection_dot = Style.dot(presence)
    _status = U.trim(U.txt(presence, "", U.SMALL, Style.MUTED, U.REGULAR))
    _toggle = U.toggle(row, L10n.text("Tailscale connection"), false, _client.toggle)
    _toggle.name = "TailscaleToggle"
    _refresh = Style.icon_button(row, "reload", "Refresh devices", _refresh_devices)
    _refresh.name = "TailscaleRefresh"
    Style.icon_button(row, "close", "Close Tailscale", _plugin.app.back)


func _build_tabs() -> void:
    var bar := U.row(_body, U.SM)
    for id: String in TABS:
        var tab := U.button(bar, L10n.text(TABS[id]), _show.bind(id), U.CLEAR, U.INK, "", U.DENSE, U.MD, 0, U.SMALL)
        tab.name = "TailscaleDevicesTab" if id == "devices" else "Tailscale" + TABS[id]
        tab.toggle_mode = true
        tab.focus_mode = Control.FOCUS_ALL
        Style.selection(tab, true)
        _tabs[id] = tab
    _notice = U.trim(U.txt(bar, "", U.CAPTION, Style.MUTED, U.STRONG, HORIZONTAL_ALIGNMENT_RIGHT))
    _notice.name = "TailscaleFeedback"
    _notice.mouse_filter = Control.MOUSE_FILTER_PASS
    Style.line(_body)


func _build_devices() -> void:
    _devices = U.row(_page_area, U.LG)
    U.fill(_devices)
    _sidebar = U.sheet(_devices, &"tailscale.sidebar", 0, U.SM, U.SM)
    var directory := U.col(_sidebar, U.SM)
    _search = Style.field(directory, "Find a device")
    _search.name = "TailscaleSearch"
    _search.accessibility_name = L10n.text("Find a device")
    _search.max_length = 260
    _search.text_changed.connect(func(_text): _filter_devices(true))
    _list_hint = U.trim(U.txt(directory, "", U.CAPTION, Style.MUTED, U.REGULAR))
    _list_scroll = U.scroll(directory)
    _list = U.col(_list_scroll, U.XS)
    _list.name = "TailscaleDevices"
    _list.accessibility_name = L10n.text("Tailnet devices")
    U.stretch(_list)
    _inspector = Inspector.new()
    _devices.add_child(_inspector)
    U.stretch(_inspector, true)
    _inspector.setup()
    _inspector.body.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
    _inspector.copied.connect(_copied)
    _inspector.send_requested.connect(_send_files)
    _inspector.connect_requested.connect(func(login: String, use_tailscale: bool): _client.ssh(_selection, login, use_tailscale))


func _build_transfers() -> void:
    _transfers = U.scroll(_page_area)
    U.fill(_transfers)
    _transfer_content = U.col(_transfers, U.LG)
    U.stretch(_transfer_content)
    _transfer_content.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)
    var inbox := U.row(_transfer_content, U.MD)
    var copy := U.col(inbox, U.XS)
    U.stretch(copy)
    U.txt(copy, L10n.text("Taildrop inbox"), U.LEAD, U.INK, U.HEAVY)
    U.wrap(U.txt(copy, L10n.text("Choose a folder for files received from your devices."), U.SMALL, Style.MUTED, U.REGULAR))
    _receive = Style.action(inbox, "Receive files…", _receive_files, "download", true)
    _receive.name = "TailscaleReceiveFiles"
    Style.line(_transfer_content)
    var activity := U.row(_transfer_content, U.MD)
    var latest := U.col(activity, U.XS)
    U.stretch(latest)
    U.txt(latest, L10n.text("Transfer activity"), U.SMALL, U.INK, U.STRONG)
    _transfer_note = U.wrap(U.txt(latest, "", U.SMALL, Style.MUTED, U.REGULAR))
    _transfer_note.name = "TailscaleTransferActivity"
    _cancel = Style.action(activity, "Cancel transfer", _client.cancel_transfer)
    _cancel.name = "TailscaleCancelTransfer"


func _fit() -> void:
    if not is_inside_tree(): return
    var available := get_viewport_rect().size - Vector2.ONE * U.px(U.SECTION)
    var width := minf(784., available.x)
    _sidebar.custom_minimum_size.x = minf(U.px(U.PICKER), width * .30)
    var height: float
    match _tab:
        "devices":
            var list_height := _sidebar.get_combined_minimum_size().y + minf(_rows.size(), 4) * (U.px(U.LARGE) + U.px(U.XS))
            height = maxf(list_height, _inspector.body.get_combined_minimum_size().y + U.px(U.XS))
        "transfers":
            height = _transfer_content.get_combined_minimum_size().y + U.px(U.SM)
        "settings":
            height = _preferences.body.get_combined_minimum_size().y + U.px(U.XS)
    var chrome := get_combined_minimum_size().y - _page_area.custom_minimum_size.y
    _page_area.custom_minimum_size.y = clampf(height, U.px(U.GUTTER), maxf(U.px(U.GUTTER), minf(364., available.y - chrome)))
    var natural := get_combined_minimum_size().y
    U.anchor(self, Control.PRESET_CENTER, Vector2(width, natural))


func _show(id: String) -> void:
    _tab = id
    _devices.visible = id == "devices"
    _transfers.visible = id == "transfers"
    _preferences.visible = id == "settings"
    for key: String in _tabs: _tabs[key].set_pressed_no_signal(key == id)
    if id != "devices": _inspector.close_menu()
    if id == "settings": _client.refresh(true)
    _sync()


func _sync() -> void:
    if not is_inside_tree(): return
    var running := _client.state == "Running"
    var busy := not _client.busy.is_empty()
    var local: Dictionary = _client.local
    var line := _client.status_label()
    if not local.get("name", "").is_empty(): line += " · " + local.name
    _status.text = line
    _status.tooltip_text = _client.tailnet
    if not _connection_dot.has_meta("running") or _connection_dot.get_meta("running") != running:
        _connection_dot.set_meta("running", running)
        Style.paint_dot(_connection_dot, running)
        Style.connection_state(_toggle, running)
    _toggle.disabled = not _client.can_toggle()
    var toggle_hint := "Disconnect Tailscale" if running else (
        "Sign in to Tailscale" if _client.state == "NeedsLogin" else "Connect Tailscale")
    _toggle.tooltip_text = toggle_hint
    _toggle.accessibility_name = "%s · %s" % [_toggle.text, toggle_hint]
    _refresh.disabled = busy or _client.refreshing()
    _receive.disabled = not running or busy
    _cancel.visible = _client.transferring
    _transfer_note.text = _client.busy if _client.transferring else _client.transfer_message
    if not _transfer_note.text: _transfer_note.text = L10n.text("No transfers this session.")
    U.font_color(_transfer_note, &"tailscale.problem" if _client.transfer_failed and not _client.transferring else Style.MUTED)
    if _manual_refresh and not _client.refreshing() and not busy:
        _manual_refresh = false
        if not _client.problem: _result(L10n.text("Devices refreshed"), false)
    _sync_notice()
    if _devices.visible:
        if [local, _client.peers, _client.state] != _device_snapshot: _filter_devices()
        else: _show_selected()
    if _preferences.visible: _preferences.sync()
    _fit()


func _filter_devices(search_changed := false) -> void:
    _device_snapshot = [_client.local.duplicate(), _client.peers.duplicate(), _client.state]
    var query := _search.text.strip_edges().to_lower()
    var focused := get_viewport().gui_get_focus_owner()
    var focus_id: String = focused.get_meta("tailnet_peer", "") if focused else ""
    var scroll := 0 if search_changed else _list_scroll.scroll_vertical
    var local: Dictionary = _client.local.duplicate()
    local.id = LOCAL
    local.name = local.get("name", "This device")
    local.online = _client.state == "Running"
    local.os = local.get("os", _client.backend.get("label", ""))
    var devices: Array[Dictionary] = [local]
    devices.append_array(_client.peers)
    U.clear(_list)
    _rows.clear()
    _visible_devices.clear()
    var online := 0
    var previous: Control = _search
    var first_peer := ""
    for device: Dictionary in devices:
        var current: bool = device.id == LOCAL
        if device.online and not current: online += 1
        var searchable := " ".join([device.name, device.get("dns", ""), device.os,
            " ".join(device.get("ips", [])), "this device" if current else ("online" if device.online else "offline")]).to_lower()
        if query and query not in searchable: continue
        var row := _device_row(device, current)
        _visible_devices[device.id] = device
        _rows[device.id] = row
        row.focus_neighbor_top = row.get_path_to(previous)
        previous.focus_neighbor_bottom = previous.get_path_to(row)
        previous = row
        if not current and not first_peer: first_peer = device.id
    _list_hint.text = L10n.text("%d of %d peers online") % [online, _client.peers.size()]
    if _rows.is_empty(): _selection = ""
    elif not _rows.has(_selection) and _client.state != "Checking":
        _selection = first_peer if first_peer else LOCAL
    _show_selected()
    _list_scroll.set_deferred("scroll_vertical", scroll)
    if _rows.has(focus_id): _rows[focus_id].grab_focus.call_deferred()


func _device_row(device: Dictionary, current: bool) -> Button:
    var button := U.button(_list, "", _select.bind(device.id), U.CLEAR, U.INK, "", U.LARGE, 0, U.R_CHIP)
    button.focus_mode = Control.FOCUS_ALL
    button.toggle_mode = true
    button.set_meta("tailnet_peer", device.id)
    Style.selection(button)
    var row := U.row(button, U.SM)
    U.fill(row)
    U.inset_x(row, U.SM)
    var icon := U.glyph(row, Style.device_icon(device), U.ICON_MD, Style.MUTED)
    icon.size_flags_vertical = U.MID
    var identity := U.col(row, 0, BoxContainer.ALIGNMENT_CENTER)
    U.stretch(identity, true)
    U.trim(U.txt(identity, device.name, U.SMALL, U.INK, U.STRONG))
    var status := L10n.text("Online") if device.online else L10n.text("Offline")
    var subtitle := L10n.text("This device") if current else status
    var os := Style.platform_name(device.os)
    if os and not current: subtitle += " · " + os
    U.trim(U.txt(identity, subtitle, U.CAPTION, Style.MUTED, U.REGULAR)).name = "PeerStatus"
    Style.paint_dot(Style.dot(row), device.online)
    button.accessibility_name = "%s · %s" % [device.name, subtitle]
    return button


func _select(id: String) -> void:
    _selection = id
    _show_selected()


func _show_selected() -> void:
    var selected := _selection if _rows.has(_selection) else (LOCAL if _rows.has(LOCAL) else "")
    for key: String in _rows: _rows[key].set_pressed_no_signal(key == selected)
    var device := _visible_devices.get(selected, {}) as Dictionary
    _inspector.display(device, selected == LOCAL, _client.state == "Running", not _client.busy.is_empty(),
        _client.status_label(), _client.backend.get("platform", ""), not _client.active_exit.is_empty() and selected == _client.active_exit,
        "No devices match your search." if _search.text.strip_edges() else "Checking Tailscale devices…")


func _refresh_devices() -> void:
    _feedback = ""
    _client.refresh(_preferences.visible)
    _manual_refresh = _client.refreshing()
    _sync_notice()


func _copied(value: String, label: String) -> void:
    _plugin.copy(value, label, false)
    _result(L10n.text("Copied ") + ("hostname" if label == "Hostname" else label), false)


func _sync_notice() -> void:
    var message := _feedback
    var color: Variant = &"tailscale.problem" if _feedback_failed else Style.MUTED
    if _client.busy:
        message = _client.busy
        color = Style.MUTED
    elif _manual_refresh:
        message = L10n.text("Refreshing devices…")
        color = Style.MUTED
    elif _client.problem and not message:
        message = _client.problem
        color = &"tailscale.problem"
    _notice.text = message
    _notice.tooltip_text = message
    U.font_color(_notice, color)


func _result(message: String, failed: bool) -> void:
    if not is_inside_tree(): return
    _feedback = message
    _feedback_failed = failed
    _notice_timer.stop()
    if not failed: _notice_timer.start(U.Config.number("ui.motion", "toast_seconds", 2.76, .2, 30.0))
    _sync_notice()


func _clear_feedback() -> void:
    _feedback = ""
    _sync_notice()


func _send_files() -> void:
    if _client.preview:
        _result(L10n.text("Sending files is available in the installed game."), true)
        return
    var device := _client.peer(_selection)
    if device.get("can_send", false):
        _plugin.app.file_dialog(FileDialog.FILE_MODE_OPEN_FILES, "Send files to " + device.name, _client.send_files.bind(_selection))


func _receive_files() -> void:
    if _client.preview:
        _result(L10n.text("Receiving files is available in the installed game."), true)
        return
    _plugin.app.file_dialog(FileDialog.FILE_MODE_OPEN_DIR, "Save Taildrop files in…", _client.receive_files)
