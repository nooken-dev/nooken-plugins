extends ScrollContainer
## Client preferences are populated by the CLI and applied one setting at a time.
const Style := preload("res://plugins/external/tailscale/panel_style.gd")
const U := Style.U
const Client := preload("res://plugins/external/tailscale/client.gd")
var client: Client
var body: VBoxContainer
var _controls: Array[BaseButton] = []
var _shown: Array = []
var _embedded := false
var _status: Label
var _toggle: Button
var _refresh: Button


func setup(source: Client, embedded := false) -> void:
    name = "TailscalePreferences"
    client = source
    horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    follow_focus = true
    _embedded = embedded
    body = U.col(self, U.SM if embedded else U.XS)
    U.stretch(body)
    if embedded:
        # The plugin page owns the scroll and uses the same live CLI settings.
        vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
        follow_focus = false
        client.changed.connect(sync)
        sync()
        client.refresh(true)


func sync() -> void:
    # The client may finish a request between removing a device pane and
    # freeing it. Don't rebuild controls that can no longer enter the tree.
    if not is_inside_tree(): return
    var values := client.preferences
    var exits: Array[Dictionary] = client.peers.filter(func(p): return p.exit_option and not p.ips.is_empty())
    var snapshot := [values, exits, client.preferences_problem, client.active_exit, client.state]
    if snapshot != _shown:
        _shown = snapshot
        U.clear(body)
        _controls.clear()
        if _embedded:
            var row := U.row(body, U.MD)
            _status = U.wrap(U.txt(row, "", U.BODY, U.INK, U.HEAVY))
            _toggle = U.toggle(row, L10n.text("Connect to Tailscale"), client.state == "Running", client.toggle)
            _toggle.name = "TailscaleToggle"
            _refresh = U.round_btn(row, "reload", L10n.text("Refresh Tailscale"), client.refresh.bind(true), U.TOOL, U.FACE, U.INK)
            _refresh.name = "TailscaleRefresh"
        if values.is_empty():
            var detail := client.preferences_problem if client.preferences_problem else client.problem
            U.wrap(U.txt(body, detail if detail else L10n.text("Reading Tailscale preferences…"), U.SMALL, Style.MUTED, U.REGULAR))
        else:
            for key: String in Client.SWITCHES:
                if values.has(key): _preference_switch(key)
            if values.has("exit-node"): _exit_nodes(str(values["exit-node"]), exits)
            if values.has("hostname"): _hostname(values.hostname)
    for control: BaseButton in _controls: control.disabled = not client.busy.is_empty()
    if _embedded:
        _status.text = client.busy if client.busy else client.status_label()
        _toggle.disabled = not client.can_toggle()
        _refresh.disabled = not client.busy.is_empty() or client.refreshing()


func _row(label: String) -> HBoxContainer:
    if body.get_child_count(): Style.line(body)
    var row := U.row(body, U.MD)
    U.wrap(U.txt(row, label, U.BODY if _embedded else U.SMALL, U.INK, U.HEAVY if _embedded else U.REGULAR))
    return row


func _preference_switch(key: String) -> void:
    var row := _row(Client.SWITCHES[key])
    var button := U.toggle(row, Client.SWITCHES[key], client.preferences[key],
        func(): client.set_preference(key, not client.preferences[key]))
    button.name = "TailscalePref_" + key
    _controls.append(button)


func _exit_nodes(current: String, devices: Array[Dictionary]) -> void:
    var row := _row(L10n.text("Exit node"))
    var picker := U.dropdown(row, L10n.text("Exit node"))
    picker.name = "TailscaleExitNode"
    picker.add_item(L10n.text("None"))
    picker.set_item_metadata(0, "")
    var selection := 0
    for device: Dictionary in devices:
        picker.add_item(device.name if device.online else device.name + L10n.text(" · Offline"))
        var index := picker.item_count - 1
        picker.set_item_metadata(index, device.ips[0])
        if current in device.ips or current == device.dns or client.active_exit == device.id: selection = index
    if selection == 0 and (current or client.active_exit):
        picker.add_item(L10n.text("Current exit node"))
        selection = picker.item_count - 1
        picker.set_item_disabled(selection, true)
    picker.select(selection)
    picker.item_selected.connect(func(index):
        var value: Variant = picker.get_item_metadata(index)
        picker.select(selection)
        if value is String: client.set_preference("exit-node", value))
    _controls.append(picker)


func _hostname(current: String) -> void:
    var row := _row(L10n.text("Device name"))
    var field := U.input(row, L10n.text("System name"), current) if _embedded else Style.field(row, L10n.text("System name"), current)
    field.accessibility_name = L10n.text("Device name")
    field.max_length = 63
    field.size_flags_horizontal = Control.SIZE_FILL
    U.min_width(field, U.WIDE)
    var apply := func(): client.set_preference("hostname", field.text)
    var save := U.button(row, L10n.text("Apply"), apply, U.FACE, U.INK) if _embedded else Style.action(row, L10n.text("Apply"), apply)
    field.text_submitted.connect(func(value): client.set_preference("hostname", value))
    _controls.append(save)
