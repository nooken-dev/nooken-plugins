extends Node
## The HUD and Devices page share the same local client and refresh timer.
const U := preload("res://ui/paint.gd")
const Config := U.Config
const Glance := preload("res://plugins/external/tailscale/glance.gd")
const Summary := preload("res://plugins/external/tailscale/summary.gd")
const DevicePanel := preload("res://plugins/external/tailscale/panel.gd")
const Client := preload("res://plugins/external/tailscale/client.gd")
const ID := "nooken.tailscale"
const PAGE := "tailscale"
const APP_BADGE := "tailscale"

var app
var client := Client.new()
var _active := false
var _timer := Timer.new()
var _widget: Button
var _glance := Glance.new()
var _summary := Summary.new()


func activate(controller, manager) -> void:
    app = controller
    _active = true
    client.command_service = app.service
    add_child(client)
    add_child(_summary)
    _summary.setup(manager.Optional.ROOT + PAGE + "/" + manager.Optional.definition(PAGE).manifest.wasm)
    _summary.changed.connect(_present)
    add_child(_timer)
    _timer.ignore_time_scale = true
    _timer.timeout.connect(client.refresh)
    client.changed.connect(_update_widget)
    client.action_done.connect(func(message: String, failed: bool):
        if app.mode != PAGE: app.toast(message, "help" if failed else APP_BADGE))
    app.screen_change.connect(_screen_changed)
    manager.register_page(ID, PAGE, _page)
    manager.add_hook(ID, &"hud_widget_visibility", _show_widget)
    manager.add_hook(ID, &"hud_actions", func(): return {PAGE: ["Tailscale", APP_BADGE, "", "device"]} if _active else {})
    manager.add_hook(ID, &"devices_header", _devices_header)
    manager.add_hook(ID, &"find_tools", func(): return ["Tailscale", APP_BADGE, PAGE, "tailnet VPN addresses IP MagicDNS Taildrop SSH network"])
    _widget = app.ui.widgets.create_card(PAGE, "Tailscale", app.open.bind(PAGE), _glance.height_for)
    manager.own(ID, _widget)
    _widget.name = "TailscaleWidget"
    _glance.setup(_widget, app.ui, client, _copy_local)
    _widget.visibility_changed.connect(_sync_poll, CONNECT_DEFERRED)
    Config.watch(self, ["ui.tailscale"], _configure_poll)
    _configure_poll()
    _update_widget()
    _show_widget(app.ui.widgets_unlocked())
    if app.initialized: _refresh_surfaces()


func deactivate() -> void:
    _active = false
    app.screen_change.disconnect(_screen_changed)
    _timer.stop()
    client.stop()
    _summary.stop()
    _widget.hide()
    app.ui.widgets.reflow()
    if app.initialized: _refresh_surfaces()


func _refresh_surfaces() -> void:
    app.ui.shortcuts.refresh_plugins()
    if app.mode == "devices" and not app.busy: app.redraw()


func _configure_poll() -> void:
    _timer.wait_time = Config.number("ui.tailscale", "poll_seconds", 8., 2., 60.)
    if not _timer.is_stopped(): _timer.start()


func _screen_changed(_was: String, page: String) -> void:
    _sync_poll(page == PAGE)


func _sync_poll(opening := false) -> void:
    if not _active or not (_widget.is_visible_in_tree() or app.mode == PAGE):
        _timer.stop()
        return
    if opening or _timer.is_stopped():
        _timer.start()
        client.refresh()


func _show_widget(show_controls: bool) -> void:
    app.ui.widgets.show_card(PAGE, _active and show_controls)


func _update_widget() -> void:
    var online := 0
    for peer: Dictionary in client.peers:
        if peer.online: online += 1
    _summary.update(client.state, online, client.peers.size())
    _present()


func _present() -> void:
    _glance.show_reading(_summary.text)


func _page(_args: Dictionary) -> void:
    app.ui.dim()
    var panel := DevicePanel.new()
    app.ui.overlay.add_child(panel)
    panel.setup(self)
    app.ui.set_window_panel(panel)


func _devices_header(directory) -> void:
    if not _active: return
    var launch: Button = directory.plugin_device(ID, L10n.text("Tailscale"), client.status_label(), APP_BADGE)
    launch.name = "DeviceTailscale"


func draw_plugin_settings(page, parent: Control) -> void:
    var card: VBoxContainer = page.section(parent, L10n.text("Private network"))
    var widgets = app.ui.widgets
    var toggle := func():
        widgets.set_hidden_card(PAGE, PAGE not in widgets.hidden_ids)
        return PAGE not in widgets.hidden_ids
    page.preference(card, L10n.text("Show widget"), L10n.text("See your Tailscale connection while you play."),
        PAGE not in widgets.hidden_ids, toggle, Config.prefers_file(widgets.PREFERENCES, "hidden")).name = "ShowTailscaleWidget"
    var network: VBoxContainer = page.section(parent, L10n.text("This device"))
    var preferences := DevicePanel.Preferences.new()
    network.add_child(preferences)
    preferences.setup(client, true)
    page.link(parent, L10n.text("Open Tailscale"), "eye", PAGE).name = "OpenTailscale"


func _copy_local() -> void:
    var addresses: PackedStringArray = client.local.get("ips", PackedStringArray())
    if client.state == "Running" and addresses: copy(addresses[0], L10n.text("Tailscale IP"))


func copy(value: String, label: String, toast := true) -> void:
    if not value: return
    DisplayServer.clipboard_set(value)
    if toast: app.toast(L10n.text("%s copied.") % label, APP_BADGE)
