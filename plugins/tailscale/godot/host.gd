extends RefCounted
## Resolve the local client and hand interactive SSH sessions to a terminal.
const WSL_DRIVES := "/mnt/"
const WIN_TAILSCALE := "/mnt/c/Program Files/Tailscale/tailscale.exe"


static func locate() -> Dictionary:
    match OS.get_name():
        "Linux":
            var linux := executable("tailscale")
            if linux: return {"path": linux, "platform": "Linux", "label": "Linux"}
            if OS.has_environment("WSL_DISTRO_NAME") and FileAccess.file_exists(WIN_TAILSCALE):
                return {"path": WIN_TAILSCALE, "platform": "WSL", "label": "Windows host"}
        "Windows":
            var windows := OS.get_environment("ProgramFiles").path_join("Tailscale/tailscale.exe")
            if not FileAccess.file_exists(windows): windows = executable("tailscale.exe")
            if windows: return {"path": windows, "platform": "Windows", "label": "Windows"}
        "macOS":
            var mac := executable("tailscale")
            if not mac: mac = "/Applications/Tailscale.app/Contents/MacOS/Tailscale"
            if FileAccess.file_exists(mac): return {"path": mac, "platform": "macOS", "label": "macOS"}
    return {}


static func executable(name: String) -> String:
    var separator := ";" if OS.get_name() == "Windows" else ":"
    for part: String in OS.get_environment("PATH").split(separator, false):
        var directory := part.trim_prefix('"').trim_suffix('"')
        if not directory.is_absolute_path(): continue
        var path := directory.path_join(name)
        if FileAccess.file_exists(path): return path
    return ""


static func file_path(path: String, platform: String) -> String:
    if not path.is_absolute_path() or path.begins_with("res://") or path.begins_with("user://"):
        return ""
    if platform == "Windows": return path.replace("/", "\\")
    if platform != "WSL": return path
    # The picker runs in Linux while tailscale.exe opens files on Windows.
    var normalized := path.simplify_path()
    if normalized.begins_with(WSL_DRIVES) and normalized.length() >= 6:
        var drive := normalized.substr(5, 1)
        var root := WSL_DRIVES + drive
        if drive.to_lower() in "abcdefghijklmnopqrstuvwxyz" and (normalized == root or normalized.begins_with(root + "/")):
            return drive.to_upper() + ":\\" + normalized.trim_prefix(root).trim_prefix("/").replace("/", "\\")
    return "\\\\wsl.localhost\\" + OS.get_environment("WSL_DISTRO_NAME") + normalized.replace("/", "\\")


static func open_link(url: String) -> Error:
    if OS.has_environment("WSL_DISTRO_NAME") and FileAccess.file_exists("/mnt/c/Windows/explorer.exe"):
        return OK if OS.create_process("/mnt/c/Windows/explorer.exe", [url]) > 0 else ERR_CANT_OPEN
    return OS.shell_open(url)


static func ssh(backend: Dictionary, address: String, login: String, use_tailscale: bool) -> String:
    if not address.is_valid_ip_address() or "%" in address:
        return L10n.text("Choose a device with a Tailscale address.")
    if login:
        for i in login.length():
            var ch := login[i]
            if ch not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-" or (i == 0 and ch == "-"):
                return L10n.text("Use letters, numbers, periods, underscores or hyphens for the SSH username.")
    var platform: String = backend.platform
    var target := address if not login else login + "@" + address
    if platform == "macOS":
        var host := "[" + address + "]" if ":" in address else address
        var authority := host if not login else login.uri_encode() + "@" + host
        return "" if OS.shell_open("ssh://" + authority) == OK else "Couldn’t open an SSH terminal."
    var command := PackedStringArray()
    if platform in ["Windows", "WSL"]:
        var system := "/mnt/c/Windows/System32" if platform == "WSL" else OS.get_environment("SystemRoot").path_join("System32")
        if use_tailscale:
            var cli: String = backend.path if platform == "Windows" else file_path(backend.path, platform)
            command = [cli, "ssh", target]
        else:
            var openssh := system.path_join("OpenSSH/ssh.exe")
            if not FileAccess.file_exists(openssh):
                return L10n.text("Windows OpenSSH Client is required for SSH.")
            command = [file_path(openssh, platform), target]
        if platform == "WSL":
            return "" if OS.create_process(system.path_join("conhost.exe"), command) > 0 else "Couldn’t open a Windows terminal."
        var program := command[0]
        command.remove_at(0)
        return "" if OS.create_process(program, command, true) > 0 else "Couldn’t open a Windows terminal."
    if use_tailscale:
        command = [backend.path, "ssh", target]
    else:
        var openssh := executable("ssh")
        if not openssh: return L10n.text("Install OpenSSH Client to connect to this device.")
        command = [openssh, target]
    for entry: Array in [["xdg-terminal-exec", ["--"]], ["foot", []], ["gnome-terminal", ["--"]],
            ["konsole", ["-e"]], ["kitty", []], ["alacritty", ["-e"]], ["x-terminal-emulator", ["-e"]], ["xterm", ["-e"]]]:
        var terminal := executable(entry[0])
        if terminal and OS.create_process(terminal, PackedStringArray(entry[1]) + command) > 0: return ""
    return L10n.text("Install a desktop terminal to open this SSH session.")
