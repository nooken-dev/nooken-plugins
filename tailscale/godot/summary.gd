extends Node
## Run the SDK guest on the plugin worker. Only aggregate state crosses the Wasm boundary.
signal changed

var text := ""
var _runtime: Object
var _module: PackedByteArray
var _snapshot := ""
var _sequence := 0
var _locale := ""


func setup(path: String) -> void:
    set_process(false)
    # The offline Godot Web preview has no native bridge.
    if not ClassDB.class_exists("NookenPluginRuntime"): return
    _module = FileAccess.get_file_as_bytes(path)
    if _module.is_empty():
        push_error("Missing Tailscale status module")
        return
    _runtime = ClassDB.instantiate("NookenPluginRuntime")


func update(state: String, online: int, total: int) -> void:
    var body := JSON.stringify({"state": state, "online": online, "total": total})
    var locale := TranslationServer.get_locale()
    if body == _snapshot and locale == _locale: return
    _snapshot = body
    _locale = locale
    text = ""
    if not _runtime:
        if state == "Running": text = L10n.text("%d of %d peers online") % [online, total]
        return
    _sequence += 1
    # Keep at most one request in flight. Fast changes only need the last reading.
    if not is_processing(): _submit()


func _submit() -> void:
    var event := {"api": 1, "event": "local_response", "data": {"body": _snapshot}, "locale": _locale}
    if not _runtime.submit(_sequence, _module, JSON.stringify(event)):
        _snapshot = ""
        push_warning("Tailscale status worker was busy")
        return
    set_process(true)


func _process(_delta: float) -> void:
    var result: String = _runtime.poll()
    if result.is_empty(): return
    var response: Variant = JSON.parse_string(result)
    set_process(false)
    if response is Dictionary and int(response.get("id", -1)) != _sequence:
        _submit()
        return
    var output: Variant = JSON.parse_string(response.output) if response is Dictionary and response.has("output") else null
    if output is Dictionary and output.get("status") is String:
        text = output.status.left(80)
        changed.emit()
    else:
        _snapshot = ""
        push_warning("Tailscale status module could not summarize this reading")


func stop() -> void:
    set_process(false)
    if _runtime: _runtime.shutdown()
