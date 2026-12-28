extends RefCounted
## Drain stdout and stderr together without blocking the game thread.
const MAX_OUTPUT := 8 * 1024 * 1024
const READ_SIZE := 64 * 1024

var _child: Dictionary
var _deadline: int
var _stdout := PackedByteArray()
var _stderr := PackedByteArray()
var _service
var _job := 0
var _result := {}


func start(path: String, args: PackedStringArray, timeout_ms: int, service = null) -> void:
    if service:
        _service = service
        _job = service.request("tailscale_cli", {"path": path, "args": args, "timeout_ms": timeout_ms}, _completed)
        return
    _child = OS.execute_with_pipe(path, args, false)
    _deadline = Time.get_ticks_msec() + timeout_ms if timeout_ms > 0 else 0


func _completed(result: Dictionary) -> void:
    if not _service: return
    _job = 0
    _result = {"problem": result.error} if result.has("error") else result


func poll() -> Dictionary:
    if _service: return _result
    if not _child: return {"problem": "Couldn’t start the Tailscale CLI."}
    var running := OS.is_process_running(_child.pid)
    var budget := 2 if running else MAX_OUTPUT / READ_SIZE + 1
    for i in budget:
        var out: PackedByteArray = _child.stdio.get_buffer(READ_SIZE)
        var err: PackedByteArray = _child.stderr.get_buffer(READ_SIZE)
        _stdout.append_array(out)
        _stderr.append_array(err)
        if _stdout.size() + _stderr.size() > MAX_OUTPUT:
            cancel()
            return {"problem": "The Tailscale response was too large."}
        if out.is_empty() and err.is_empty(): break
    if running:
        if _deadline and Time.get_ticks_msec() >= _deadline:
            cancel()
            return {"problem": "The Tailscale CLI took too long to respond."}
        return {}
    var code := OS.get_process_exit_code(_child.pid)
    _child.clear()
    return {"code": code, "out": _stdout.get_string_from_utf8(), "err": _stderr.get_string_from_utf8()}


func cancel() -> void:
    if _job: _service.cancel(_job)
    _job = 0
    _service = null
    if _child and OS.is_process_running(_child.pid): OS.kill(_child.pid)
    _child.clear()
