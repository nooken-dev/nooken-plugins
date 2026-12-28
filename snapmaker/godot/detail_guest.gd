extends Node
## Format the HUD detail on the Nooken plugin worker.
signal changed(text: String)

const Package := preload("res://plugins/host/package.gd")
const Reading := preload("res://plugins/external/snapmaker/reading.gd")

var _runtime: RefCounted
var _module: PackedByteArray
var _snapshot := ""
var _sequence := 0
var _text: Variant


func setup(path: String) -> void:
    set_process(false)
    if not ClassDB.class_exists("NookenPluginRuntime"): return
    _module = FileAccess.get_file_as_bytes(path)
    if not _module.is_empty():
        _runtime = ClassDB.instantiate("NookenPluginRuntime")


func update(reading: Reading) -> Variant:
    if not _runtime: return null
    var temperature := Reading.number(reading.bed.get("temperature"), INF)
    var snapshot := JSON.stringify({
        "has_job": reading.has_job(),
        "layer": reading.layer,
        "layers": reading.layers,
        "elapsed": reading.elapsed,
        "bed_temperature": roundi(temperature) if is_finite(temperature) else null,
    })
    if snapshot != _snapshot:
        _snapshot = snapshot
        _sequence += 1
        _text = null
        # A fast poll can replace the queued reading.
        if not is_processing(): _submit()
    return _text


func _submit() -> void:
    var event := {"api": Package.API, "event": "local_response", "data": {"body": _snapshot}}
    if _runtime.submit(_sequence, _module, JSON.stringify(event)):
        set_process(true)
    else:
        _snapshot = ""


func _process(_delta: float) -> void:
    var result: String = _runtime.poll()
    if result.is_empty(): return
    set_process(false)
    var response: Variant = JSON.parse_string(result)
    if not response is Dictionary: return
    if int(response.get("id", -1)) != _sequence:
        _submit()
        return
    var output: Variant = JSON.parse_string(response.get("output", ""))
    if output is Dictionary and output.get("status") is String:
        _text = output.status
        changed.emit(output.status)


func _exit_tree() -> void:
    if _runtime: _runtime.shutdown()
