extends VBoxContainer
## U1 LAN monitor. The printer keeps its last JPEG even days after monitoring
## stops. Only display frames that change during this visit.
const U := preload("res://ui/paint.gd")
const Colors := preload("res://plugins/external/snapmaker/colors.gd")
const NO_FEED := "Can’t reach the camera. Check the printer and your local connection."
const STALE := "The camera stopped sending new images."
# The printer expires LAN monitoring even while the socket is open.
const MONITOR_RENEW_MS := 60000
const STALE_MS := 6000

var _address := ""
var _socket: WebSocketPeer
var _request := HTTPRequest.new()
var _monitoring := false
var _pending := false
var _next_frame := 0
var _next_monitor := 0
var _last_change := 0
var _previous := PackedByteArray()
var _decode := -1
var _image: Image
var _aspect: AspectRatioContainer
var _photo: TextureRect
var _placeholder: VBoxContainer
var _message: Label
var _stamp: Label
var _retry: Button


func start(host: String) -> void:
    name = "PrinterCamera"
    _address = host if ":" in host else host + ":7125"
    U.stretch(self, true)
    U.separation(self, U.MD)
    _aspect = AspectRatioContainer.new()
    _aspect.ratio = 16. / 9.
    U.stretch(_aspect, true)
    add_child(_aspect)
    var frame := U.sheet(_aspect, U.WHITE, U.R_CARD, U.XS, U.XS)
    var backing := U.sheet(frame, &"plugins.nooken.snapmaker.widget_chamber", U.R_CONTROL, 0, 0)
    backing.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
    _photo = U.texture(backing, null, 0)
    _photo.name = "CameraImage"
    _photo.accessibility_name = L10n.text("Live printer camera image")
    U.stretch(_photo, true)
    _placeholder = U.col(U.pad(backing, U.MD, U.SM), U.SM, BoxContainer.ALIGNMENT_CENTER)
    U.glyph(_placeholder, "video_camera", U.ICON_FEATURE, &"plugins.nooken.snapmaker.widget_muted").size_flags_horizontal = U.MID
    _message = U.wrap(U.txt(_placeholder, "", U.LEAD, &"plugins.nooken.snapmaker.widget_ink",
        U.STRONG, HORIZONTAL_ALIGNMENT_CENTER))
    _retry = U.button(_placeholder, L10n.text("Retry"), _connect_camera, Colors.FOG, Colors.INK, "reload", U.TOOL)
    _retry.size_flags_horizontal = U.MID
    _stamp = U.txt(self, "", U.BODY, Colors.PINE)
    U.interface_text(_stamp)
    _stamp.hide()
    _request.max_redirects = 0
    _request.timeout = 4.
    _request.body_size_limit = 4 * 1024 * 1024
    _request.accept_gzip = false
    add_child(_request)
    _request.request_completed.connect(_frame_received)
    _connect_camera()


func check_pairing(links, uid: String, host: String, close: Callable) -> void:
    if links.entry(uid).get("host") != host: close.call()


func _connect_camera() -> void:
    _message.text = L10n.text("Connecting to the printer camera…")
    _retry.hide()
    _socket = WebSocketPeer.new()
    _socket.heartbeat_interval = 10.
    _last_change = Time.get_ticks_msec()
    _next_frame = 0
    _next_monitor = 0
    set_process(true)
    if _socket.connect_to_url("ws://" + _address + "/websocket") != OK: _fail(NO_FEED)


func _process(_delta: float) -> void:
    var now := Time.get_ticks_msec()
    if now - _last_change > STALE_MS:
        _fail(NO_FEED if _previous.is_empty() else STALE)
        return
    if not _poll_monitor(now): return
    if _decode >= 0:
        if not WorkerThreadPool.is_task_completed(_decode): return
        WorkerThreadPool.wait_for_task_completion(_decode)
        _decode = -1
        if not _image.is_empty(): _show_frame()
        _image = null
    if _pending or now < _next_frame: return
    var rate := U.Config.integer("plugins.snapmaker.camera", "poll_fps", 5, 1, 10)
    _next_frame = now + roundi(1000. / rate)
    _pending = _request.request("http://" + _address + "/server/files/camera/monitor.jpg") == OK
    if not _pending: _fail(NO_FEED)


func _poll_monitor(now: int) -> bool:
    _socket.poll()
    var state := _socket.get_ready_state()
    if state == WebSocketPeer.STATE_CONNECTING: return false
    if state != WebSocketPeer.STATE_OPEN:
        _fail(NO_FEED)
        return false
    if now >= _next_monitor:
        if _monitor("start", {"domain": "lan", "interval": 0}) != OK:
            _fail(NO_FEED)
            return false
        _monitoring = true
        _next_monitor = now + MONITOR_RENEW_MS
    while _socket.get_available_packet_count():
        var packet := _socket.get_packet()
        if not _socket.was_string_packet(): continue
        var reply: Variant = JSON.parse_string(packet.get_string_from_utf8())
        if reply is Dictionary and reply.get("id") == 1 and reply.has("error"):
            _fail(L10n.text("This printer couldn’t start its local camera."))
            return false
    return true


func _monitor(action: String, params: Dictionary) -> Error:
    return _socket.send_text(JSON.stringify({"jsonrpc": "2.0", "id": 1,
        "method": "camera." + action + "_monitor", "params": params}))


func _frame_received(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    _pending = false
    if code not in [200, 404]:
        _fail(NO_FEED)
        return
    # A snapshot can disappear or be incomplete while the printer replaces it.
    if code == 404 or result != HTTPRequest.RESULT_SUCCESS or body.size() < 4: return
    if body[0] != 0xff or body[1] != 0xd8 or body[-2] != 0xff or body[-1] != 0xd9: return
    if body == _previous: return
    var first := _previous.is_empty()
    _previous = body
    if first:
        _message.text = L10n.text("Waiting for a fresh image…")
        return
    _image = Image.new()
    _decode = WorkerThreadPool.add_task(_image.load_jpg_from_buffer.bind(body))


func _show_frame() -> void:
    _last_change = Time.get_ticks_msec()
    var texture := _photo.texture as ImageTexture
    if texture and texture.get_size() == Vector2(_image.get_size()) and texture.get_format() == _image.get_format():
        texture.update(_image)
    else:
        _photo.texture = ImageTexture.create_from_image(_image)
        _aspect.ratio = float(_image.get_width()) / _image.get_height()
        _placeholder.hide()
        _stamp.show()
    var stamp := "Live  ·  Updated " + Time.get_time_string_from_system()
    if _stamp.text != stamp: _stamp.text = stamp


func _fail(reason: String) -> void:
    _stop()
    _message.text = reason
    _retry.show()


func _stop() -> void:
    set_process(false)
    if _pending: _request.cancel_request()
    _pending = false
    if _monitoring and _socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
        _monitor("stop", {"domain": "lan"})
        _socket.poll()
    _monitoring = false
    _socket.close()
    if _decode >= 0:
        WorkerThreadPool.wait_for_task_completion(_decode)
        _decode = -1
    _previous.clear()
    _image = null
    _photo.texture = null
    _placeholder.show()
    _stamp.hide()


func _exit_tree() -> void:
    _stop()
