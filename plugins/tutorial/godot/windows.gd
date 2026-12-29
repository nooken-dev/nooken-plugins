extends RefCounted
## These lessons use the player's desktop, its actual bindings and its live
## windows. Leaving the exercise never closes an app or discards a document.
const U := preload("res://ui/paint.gd")
const LayoutPicker := preload("res://desktop/layout_picker.gd")
const Apps := preload("res://desktop/linux_apps.gd")
const LESSONS := {
    "browser":["Open a web browser","Use the shortcut or click Open browser. This opens your real browser inside Nooken.","Open browser","browser"],
    "calculator":["Open a second window","Open Calculator alongside the browser. Both apps stay live while you work.","Open Calculator","app_calculator"],
    "tiled":["Line up your windows","Choose Tiled for an even grid. The layout shortcut cycles through the modes. Press it until you see Tiled.","Use Tiled","tiled"],
    "niri":["Try Niri columns","Choose Niri to put your windows in a horizontal strip. Hold Shift and scroll to move along it.","Use Niri","niri"],
    "switch":["Switch windows","Use the shortcut to put the other window in focus. Watch which title bar lights up.","Switch window","window_restore"],
    "return":["Back to your island","Your apps stay open. Return to the island and use the window shortcut again whenever you want to work.","Return to island","island"]
}
var _app
var _desk
var _space
var _kind := ""
var _selected := -1
var _layout := ""
var _original := ""
var _owner := ""
var _elapsed := 0.

func second_app() -> String:
    for candidate in ["calculator", "terminal", Apps.file_manager(), "editor"]:
        if Apps.available(candidate): return candidate
    return ""


func available() -> bool:
    return not _space.browser(_space.launch_owner()).is_empty() and not second_app().is_empty()


func lesson() -> Array:
    var alternate := second_app() if _kind == "calculator" else ""
    if alternate and alternate != "calculator":
        var app := Apps.choice(alternate)
        var name := L10n.text(app[1])
        return ["Open a second window", L10n.text("Open %s alongside the browser. Both apps stay live while you work.") % name,
            L10n.text("Open %s") % name, app[2]]
    return LESSONS[_kind]


func _init(app) -> void:
    _app = app
    _desk = app.monitors
    _space = _desk.workspace


func enter(kind: String) -> void:
    _kind = kind
    _selected = _desk.selected
    _layout = _space.layout_name
    if kind == "tiled":
        _original = "default" if _space.follows_default else _layout
        _owner = _space.computer
    _elapsed = 0.


func hint() -> String:
    var keys = _space.keys
    match _kind:
        "browser": return keys.prefix_hint("browser","Shift + B")
        "calculator": return keys.prefix_hint("calculator","Shift + Q") if second_app() == "calculator" else ""
        "tiled","niri": return keys.prefix_hint("layout","L")
        "switch": return keys.hint("cycle",L10n.text("Ctrl + F8")) if keys.alternate() else keys.hint("next",L10n.text("Alt + Tab"))
        "return": return keys.prefix_hint("back","Shift + Esc")
    return ""


func instructions() -> String:
    var text := L10n.text(lesson()[1])
    if _kind == "switch":
        var other: String = _space.keys.hint("cycle",L10n.text("Ctrl + F8"))
        if other and other != hint(): text += L10n.text(" You can also use %s.") % other
    return text


func leave() -> void:
    if _original and _owner == _space.computer:
        _space.set_layout(_original,false)
    _original = ""
    if _desk.is_focused(): _desk.leave()


func act() -> void:
    var owner: String = _space.launch_owner()
    match _kind:
        "browser": _space.launch(_space.browser(owner),owner)
        "calculator": _space.launch(second_app(),owner,true)
        "tiled","niri": _space.set_layout(_kind,false)
        "switch": _desk.cycle_app(1)
        "return": leave()


func complete(dt: float, card) -> bool:
    if _kind == "return": return not _desk.is_focused()
    if not _desk.is_focused(): return false
    _elapsed -= dt
    if _elapsed > 0.: return false
    _elapsed = .12
    var info: Dictionary = _app.feeds.info(_desk.selected)
    if info.get("state") != "live": return false
    match _kind:
        "browser": return Apps.browser(info.get("kind", ""))
        "calculator": return info.get("kind") == second_app() and _space.pages.members(false).size() >= 2
        "tiled","niri":
            if _layout != _space.layout_name:
                _layout = _space.layout_name
                card._title.text = L10n.text(LESSONS[_kind][0]) + " · " + LayoutPicker.label(_layout)
            return _layout == _kind
        "switch": return _selected != _desk.selected
    return false


func allows(event: InputEventKey, id: String) -> bool:
    # WSLg uses the host-friendly Ctrl+Alt alias instead of editable bindings.
    if not _space.keys.bindings:
        var code := event.keycode if event.keycode else event.physical_keycode
        var mods := event.get_modifiers_mask()
        var prefix := KEY_MASK_META
        if not event.meta_pressed and _space.keys.alternate(): prefix = KEY_MASK_CTRL | KEY_MASK_ALT
        if mods == (prefix | KEY_MASK_SHIFT):
            id = {KEY_B:"browser",KEY_ENTER:"browser_enter",KEY_Q:"calculator",KEY_ESCAPE:"back"}.get(code,"")
        elif mods == prefix and code == KEY_L: id = "layout"
        elif code == KEY_TAB and mods in [KEY_MASK_ALT,KEY_MASK_ALT|KEY_MASK_SHIFT]: id = "next"
        elif code == KEY_F8 and mods in [KEY_MASK_CTRL,KEY_MASK_CTRL|KEY_MASK_SHIFT]: id = "cycle"
    if id == "back" and _desk.is_focused(): return true
    match _kind:
        "browser": return id in ["browser","browser_enter"]
        "calculator": return second_app() == "calculator" and id == "calculator"
        "tiled","niri": return id in ["layout","layout_prev"]
        "switch","return": return id in ["next","prev","cycle","reverse","focus_left","focus_right","focus_up","focus_down"]
    return false
