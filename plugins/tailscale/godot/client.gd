extends Node
## Read the local tailnet and serialize user-initiated changes through the CLI.
signal changed
signal action_done(message: String, failed: bool)

const Host := preload("res://plugins/external/tailscale/host.gd")
const Command := preload("res://plugins/external/tailscale/command.gd")
const TIMEOUT_MS := 9000
const SWITCHES := {
    "accept-dns": "Use Tailscale DNS", "accept-routes": "Use subnet routes",
    "shields-up": "Block incoming connections", "ssh": "Allow Tailscale SSH to this device",
    "exit-node-allow-lan-access": "Allow LAN access through an exit node",
    "advertise-exit-node": "Offer this device as an exit node", "auto-update": "Automatic updates"
}
const LEGACY_SWITCHES := {"accept-dns": "CorpDNS", "accept-routes": "RouteAll", "shields-up": "ShieldsUp",
    "ssh": "RunSSH", "exit-node-allow-lan-access": "ExitNodeAllowLANAccess"}

var backend := {}
var state := "Checking"
var problem := ""
var local := {}
var peers: Array[Dictionary] = []
var tailnet := ""
var active_exit := ""
var auth_url := ""
var preferences := {}
var preferences_problem := ""
var busy := ""
var transferring := false
var transfer_message := ""
var transfer_failed := false
var command_service
var preview := false
var _command: Command
var _kind := ""
var _read_preferences := false
var _legacy := false
var _action_success := ""


func _ready() -> void:
    set_process(false)


func use_preview_service(service: RefCounted) -> void:
    stop()
    preview = true
    command_service = service
    backend = {"path":"/sample/tailscale", "platform":"Linux", "label":"Linux"}
    _read_preferences = false
    _legacy = false
    busy = ""
    transferring = false
    transfer_message = ""
    transfer_failed = false
    _clear_status("Checking", "")
    changed.emit()


func status_label() -> String:
    match state:
        "Running": return "Connected"
        "Stopped": return "Disconnected"
        "NeedsLogin": return L10n.text("Sign-in needed")
        "NeedsMachineAuth": return "Approval needed"
        "InUseOtherUser": return L10n.text("In use by another account")
        "Starting": return "Connecting"
        "Missing": return L10n.text("Tailscale not installed")
        "Unavailable": return "Tailscale unavailable"
        "Checking": return "Checking Tailscale…"
        _: return L10n.text("Tailscale isn’t ready")


func refresh(settings := false) -> void:
    _read_preferences = _read_preferences or settings
    if _command: return
    if not backend: backend = Host.locate()
    if not backend:
        _clear_status("Missing", L10n.text("Install Tailscale on this computer, then refresh."))
        changed.emit()
        return
    _launch("status", ["status", "--json"])


func refreshing() -> bool:
    return _command != null and _kind in ["status", "preferences"]


func can_toggle() -> bool:
    return not busy and state in ["Running", "Stopped", "NeedsLogin", "NoState"]


func toggle() -> void:
    if not can_toggle(): return
    if state == "NeedsLogin" and auth_url:
        if Host.open_link(auth_url) != OK: action_done.emit("Couldn’t open the Tailscale sign-in page.", true)
    elif state == "Running":
        _act(["down"], "Disconnecting…", "Tailscale disconnected.")
    else:
        _act(["up", "--timeout=5s"], "Connecting…", "Tailscale connection requested.")


func set_preference(key: String, value: Variant) -> void:
    if busy or not preferences.has(key): return
    if key in SWITCHES and value is bool:
        _change_preference(key, "true" if value else "false")
    elif key == "hostname" and value is String:
        var name: String = value.strip_edges()
        if not _valid_hostname(name):
            action_done.emit("Use a device name of up to 63 letters, numbers or hyphens. Leave it blank for the system name.", true)
            return
        _change_preference(key, name)
    elif key == "exit-node" and value is String:
        if value.is_empty() or peers.any(func(peer: Dictionary) -> bool: return peer.exit_option and value in peer.ips):
            _change_preference(key, value)


func _change_preference(key: String, value: String) -> void:
    _read_preferences = true
    _act(["set", "--%s=%s" % [key, value]], "Saving preference…", "Tailscale preference updated.")


func peer(id: String) -> Dictionary:
    for device: Dictionary in peers:
        if device.id == id: return device
    return {}


func send_files(id: String, paths: PackedStringArray) -> void:
    var device := peer(id)
    if busy or state != "Running" or not device.get("can_send", false) or paths.is_empty(): return
    var args := PackedStringArray(["file", "cp", "--update-interval=0", "--"])
    for path: String in paths:
        var filename := Host.file_path(path, backend.platform)
        if not filename or not FileAccess.file_exists(path):
            action_done.emit("Couldn’t read one of the selected files.", true)
            return
        args.append(filename)
    var address: String = device.ips[0]
    args.append("[" + address + "]:" if ":" in address else address + ":")
    _act(args, "Sending to %s…" % device.name, "Taildrop sent %d %s to %s." % [paths.size(), "file" if paths.size() == 1 else "files", device.name], 0)


func receive_files(folder: String) -> void:
    if busy or state != "Running": return
    var path := Host.file_path(folder, backend.platform)
    if not path or not DirAccess.dir_exists_absolute(folder):
        action_done.emit("Couldn’t open the selected folder.", true)
        return
    _act(["file", "get", "--conflict=rename", "--verbose", "--", path], "Receiving files…", "Taildrop inbox checked.", 0)


func cancel_transfer() -> void:
    if not transferring: return
    stop()
    transferring = false
    busy = ""
    transfer_message = "Taildrop transfer canceled."
    transfer_failed = false
    refresh()
    action_done.emit(transfer_message, false)
    changed.emit()


func ssh(id: String, login: String, use_tailscale: bool) -> void:
    if preview:
        action_done.emit("SSH is available in the installed game.", true)
        return
    var device := peer(id)
    if state != "Running" or not device.get("ips", []): return
    var error := Host.ssh(backend, device.ips[0], login.strip_edges(), use_tailscale)
    action_done.emit(error if error else L10n.text("Opening SSH terminal…"), not error.is_empty())


func stop() -> void:
    if _command: _command.cancel()
    _command = null
    set_process(false)


func _exit_tree() -> void:
    stop()


func _act(args: PackedStringArray, progress: String, success: String, timeout_ms := TIMEOUT_MS) -> void:
    stop()
    busy = progress
    transferring = timeout_ms == 0
    _action_success = success
    _launch("action", args, timeout_ms)
    changed.emit()


func _launch(kind: String, args: PackedStringArray, timeout_ms := TIMEOUT_MS) -> void:
    _kind = kind
    _command = Command.new()
    if backend.platform == "macOS":
        _command.start("/usr/bin/env", PackedStringArray(["TAILSCALE_BE_CLI=1", backend.path]) + args, timeout_ms)
    else:
        _command.start(backend.path, args, timeout_ms, command_service if backend.platform == "Linux" else null)
    set_process(true)


func _process(_delta: float) -> void:
    var result := _command.poll()
    if not result: return
    _command = null
    set_process(false)
    match _kind:
        "status":
            _read_status(result)
            if _read_preferences and state not in ["Unavailable", "Missing", "InUseOtherUser"]:
                _read_preferences = false
                _launch("preferences", ["debug", "prefs"] if _legacy else ["get", "--json"])
        "preferences":
            var error := _error(result, L10n.text("Couldn’t read Tailscale preferences."))
            if not _legacy and result.get("code", 0) != 0 and "unknown" in error.to_lower() and "get" in error.to_lower():
                _legacy = true
                _launch("preferences", ["debug", "prefs"])
                return
            _read_settings(result, error)
        "action":
            var failed: bool = result.get("code", -1) != 0
            var message := _error(result, L10n.text("The Tailscale command couldn’t complete.")) if failed else _action_success
            if transferring:
                transfer_message = message
                transfer_failed = failed
            transferring = false
            busy = ""
            refresh()
            action_done.emit(message, failed)
    changed.emit()


func _clear_status(next: String, message: String) -> void:
    state = next
    problem = message
    local = {}
    peers.clear()
    tailnet = ""
    active_exit = ""
    auth_url = ""
    preferences = {}
    preferences_problem = ""


func _read_status(result: Dictionary) -> void:
    var data: Variant = _json(result)
    if not data is Dictionary or not data.get("BackendState") is String:
        _clear_status("Unavailable", _error(result, L10n.text("The Tailscale CLI did not return device status.")))
        return
    state = data.BackendState
    problem = ""
    auth_url = _https(data.get("AuthURL"))
    var network: Variant = data.get("CurrentTailnet")
    tailnet = _display(network.get("Name")) if network is Dictionary else ""
    var exit_node: Variant = data.get("ExitNodeStatus")
    active_exit = _display(exit_node.get("ID")) if exit_node is Dictionary else ""
    local = _device(data.get("Self"))
    if local.is_empty(): local = {"name": "This device", "dns": "", "ips": _ips(data.get("TailscaleIPs"))}
    elif local.ips.is_empty(): local.ips = _ips(data.get("TailscaleIPs"))
    var devices: Variant = data.get("Peer")
    var next: Array[Dictionary] = []
    if devices is Dictionary and state == "Running":
        for key in devices:
            var device := _device(devices[key])
            if device and not device.id: device.id = key
            if device: next.append(device)
        next.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
            if a.online != b.online: return a.online
            var order: int = a.name.naturalnocasecmp_to(b.name)
            return order < 0 if order else a.id < b.id)
    peers = next


func _read_settings(result: Dictionary, error: String) -> void:
    var data: Variant = _json(result)
    var next := {}
    preferences_problem = ""
    if not data is Dictionary or result.get("code", -1) != 0:
        preferences = {}
        preferences_problem = error
        return
    for key: String in SWITCHES:
        if key == "ssh" and backend.platform in ["Windows", "WSL"]: continue
        var setting: Variant = data.get(key, data.get(LEGACY_SWITCHES.get(key, "")))
        if setting is bool: next[key] = setting
    for key: String in ["hostname", "exit-node"]:
        var setting: Variant = data.get(key, data.get("Hostname" if key == "hostname" else "ExitNodeIP"))
        if setting is String: next[key] = setting
    if _legacy and data.get("AdvertiseRoutes") is Array:
        next["advertise-exit-node"] = "0.0.0.0/0" in data.AdvertiseRoutes and "::/0" in data.AdvertiseRoutes
    preferences = next


static func _device(value: Variant) -> Dictionary:
    if not value is Dictionary: return {}
    var dns := _display(value.get("DNSName")).trim_suffix(".")
    var name := _display(value.get("HostName"))
    var ips := _ips(value.get("TailscaleIPs"))
    if not name: name = dns.get_slice(".", 0) if dns else (ips[0] if ips else "Unknown device")
    var online: bool = value.get("Online") == true
    var eligibility: Variant = value.get("TaildropTarget", 0)
    return {"id": _display(value.get("ID")), "name": name, "dns": dns, "ips": ips, "os": _display(value.get("OS")),
        "online": online, "exit_option": value.get("ExitNodeOption") == true,
        "can_send": not ips.is_empty() and (eligibility == 1 or (eligibility == 0 and online))}


static func _ips(values: Variant) -> PackedStringArray:
    var addresses := PackedStringArray()
    if not values is Array: return addresses
    for value in values:
        if value is String and value.is_valid_ip_address() and "%" not in value and value not in addresses:
            if ":" in value: addresses.append(value)
            else: addresses.insert(0, value)
    return addresses


static func _valid_hostname(name: String) -> bool:
    if name.length() > 63 or name.begins_with("-") or name.ends_with("-"): return false
    for i in name.length():
        if name[i].to_lower() not in "abcdefghijklmnopqrstuvwxyz0123456789-": return false
    return true


static func _https(value: Variant) -> String:
    if not value is String or not value.begins_with("https://") or value != value.strip_escapes() or " " in value: return ""
    var authority: String = value.trim_prefix("https://").get_slice("/", 0)
    return value if authority and "@" not in authority and "\\" not in value else ""


static func _display(value: Variant) -> String:
    return value.strip_escapes().strip_edges().left(260) if value is String else ""


static func _json(result: Dictionary) -> Variant:
    var output: String = result.get("out", "")
    return JSON.parse_string(output) if output.strip_edges().begins_with("{") else null


static func _error(result: Dictionary, fallback: String) -> String:
    if result.has("problem"): return result.problem
    var output: String = result.get("err", "")
    if not output: output = result.get("out", "")
    for line: String in output.split("\n", false):
        var message := _display(line)
        if message and "https://" not in message and not message.begins_with("{"): return message
    return fallback
