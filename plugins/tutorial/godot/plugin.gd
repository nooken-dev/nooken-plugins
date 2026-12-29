extends Control
## Stable save IDs. The order of the tour can change independently of old saves,
## including islands that already finished (7) or never had a tutorial marker.
const U := preload("res://ui/paint.gd")
const Card := preload("card.gd")
const Windows := preload("windows.gd")
const Agents := preload("res://desktop/agent_providers.gd")
const WorldTools := preload("res://desktop/agent_world.gd")
const IslandInput := preload("res://runtime/island_input.gd")
const InstallChoice := preload("res://ui/install_choice.gd")
const StartupChoices := preload("res://plugins/host/startup_choices.gd")
enum Step { WALK, ORBIT, ZOOM, POCKETS, PHONE, CORNERS, VISOR, DONE, BUILD, APPS, SETTINGS,
    BROWSER, CALCULATOR, TILED, NIRI, SWITCH, RETURN, KEYS, FILE, PARCEL, AGENT_SETUP, AGENT_BUILD, PLUGINS }
const WINDOWS := {Step.BROWSER:"browser", Step.CALCULATOR:"calculator", Step.TILED:"tiled",
    Step.NIRI:"niri", Step.SWITCH:"switch", Step.RETURN:"return"}
const LESSONS := [Step.WALK, Step.ORBIT, Step.KEYS, Step.ZOOM, Step.POCKETS, Step.FILE, Step.PARCEL, Step.BUILD,
    Step.APPS, Step.BROWSER, Step.CALCULATOR, Step.TILED, Step.NIRI, Step.SWITCH, Step.RETURN,
    Step.SETTINGS, Step.VISOR, Step.AGENT_SETUP, Step.PLUGINS]
const LEGACY_STEPS := {Step.PHONE:Step.BUILD, Step.CORNERS:Step.APPS}
const MOUSE_STEPS := [Step.ORBIT, Step.FILE, Step.PARCEL, Step.BUILD]
const AGENT_STEPS := [Step.AGENT_SETUP,Step.AGENT_BUILD]
const ACTIONS := {Step.POCKETS:"bag", Step.BUILD:"build", Step.APPS:"app_library",
    Step.SETTINGS:"settings", Step.VISOR:"visor"}
const KEYS := {KEY_I:"bag", KEY_B:"build", KEY_V:"visor"}
const CLOSE := {"settings":"CloseOptions", "app_library":"CloseLibrary",
    "quick_find":"DismissPalette"}
const WALK_SPOTS := [Vector2(1.9,-1.5), Vector2(-1.9,-1.5), Vector2(2.9,.15),
    Vector2(0,-2.8), Vector2(-2.3,1.2), Vector2(1.2,1.6)]

var step := Step.DONE
var point := Vector2.INF
var _app
var _card := Card.new()
var _windows: Windows
var _agents: Agents
var _mouse_route := false
var _picker: InstallChoice
var _resume_focus: Control
# Targets describe the lesson. Camera sensitivity and the player's bindings still
# determine how much physical travel or time it takes to reach them.
const MOUSE_TURN := PI / 4.
const KEY_TURN := PI / 6.
const PIN_RADIUS := .32
var _turn := 0.
var _second := false
var _was_turning := false
var _achieved := false
var _zoom_start := 0.
var _zoom_direction := -1
var _notches := 0
var _sample: Dictionary = {}
var _sample_point := Vector2.INF
var _placed := false
var _visor := false
var _opened := false
var _age := 0.
var _look_again := 0.
var _ground := Vector2.INF
var _target: Control
var _outline := U.plate(&"tutorial.target_fill",U.R_GROUP,0,0,0,&"tutorial.target_border",U.SELECT)


func setup(app, first: int) -> void:
    _app = app
    name = "IslandTutorial"
    mouse_filter = MOUSE_FILTER_IGNORE
    U.fill(self)
    U.watch_draw(self)
    add_child(_card)
    _card.setup(_skip, _action, _skip_windows, _pass_lesson)
    if app.feeds.nested: _windows = Windows.new(app)
    _agents = Agents.new(app)
    _mouse_route = IslandInput.has_mouse() and not app.db.settings.get("tutorial_keyboard", false)
    _card.agent_controls(Agents.PROVIDERS,_select_agent,_check_agent,_copy_agent_request)
    app.screen_change.connect(_screen_changed)
    # Live apps belong to a session. A new launch needs a browser again.
    _enter(Step.BROWSER if first in WINDOWS else LEGACY_STEPS.get(first, first))


func active() -> bool:
    return step != Step.DONE


func practicing(lesson: int) -> bool:
    return step == lesson and not _achieved and visible


func use_keyboard() -> void:
    if not _mouse_route: return
    _mouse_route = false
    _app.db.settings.tutorial_keyboard = true
    _explain()


func _available(lesson: int) -> bool:
    if lesson == Step.KEYS: return _left_key() != "" or _right_key() != ""
    if lesson in WINDOWS: return _windows != null and _windows.available()
    if lesson in MOUSE_STEPS: return _mouse_route
    if lesson == Step.VISOR: return _app.monitors.spatial_available()
    if lesson == Step.AGENT_BUILD: return _agents.available()
    return true


func _command() -> String:
    if step == Step.PARCEL and _sample: return "build"
    if step == Step.APPS and not _app.feeds.nested: return "launcher"
    return ACTIONS.get(step,"")


func shortcuts(corner: String) -> Array:
    if corner != "top" or step not in [Step.POCKETS,Step.BUILD,Step.APPS,Step.VISOR]: return []
    return [_command()] if _available(step) else []


func _enter(next: int) -> void:
    _clear_sample()
    step = next
    _age = 0.
    _opened = false
    _ground = Vector2.INF
    _target = null
    point = Vector2.INF
    _look_again = 0.
    _turn = 0.
    _achieved = false
    _placed = false
    _second = step == Step.KEYS and not _left_key()
    _was_turning = false
    _notches = 0
    if step == Step.ZOOM:
        _zoom_start = _app.stage.zoom
        # Start in the direction with room to zoom twice on a zoomed-in replay.
        var origin: float = _app.stage.clamp_zoom(_zoom_start)
        _zoom_direction = -1 if origin / _app.stage.clamp_zoom(0.) >= _app.stage.clamp_zoom(INF) / origin else 1
    if step == Step.WALK:
        var saved: Array = _app.db.settings.get("tutorial_destination",[])
        if saved.size() == 3 and saved[0] == _app.db.area:
            var at := Vector2(saved[1],saved[2])
            if _app.db.native.can_stand(_app.db.area,at,_app.stage.RADIUS): _ground = at
    else:
        _app.db.settings.erase("tutorial_destination")
    _visor = _app.monitors.wearing_visor()
    if not _available(step):
        _advance()
        return
    if step == Step.PLUGINS:
        _card.hide()
        _choose_plugins.call_deferred()
        return
    if step in AGENT_STEPS and _agents.available() and _agents.provider.is_empty():
        _agents.select(_app.db.settings.get("tutorial_agent",""))
    if step in AGENT_STEPS: _agents.message = ""
    if step in WINDOWS: _windows.enter(WINDOWS[step])
    if active(): _explain()


func _advance() -> void:
    if step == Step.AGENT_BUILD:
        _enter(Step.PLUGINS)
        _save_step()
        return
    var index := LESSONS.find(step) + 1
    while index < LESSONS.size() and not _available(LESSONS[index]):
        index += 1
    if index == LESSONS.size():
        _finish()
        _app.toast(L10n.text("The island is yours. Replay the tour in Settings → Controls."),"check")
        return
    _enter(LESSONS[index])
    _save_step()


func _save_step() -> void:
    _app.db.settings.tutorial_step = step
    _app.db.remember()
    _app.ui.reveal_hud()
    if _app.ui.shortcuts.actions: _app.ui.shortcuts.rebuild()


func _skip() -> void:
    if step in WINDOWS: _windows.leave()
    _opened = false
    if _app.mode: _app.close_all()
    _enter(Step.AGENT_SETUP if step not in AGENT_STEPS else Step.PLUGINS)
    _save_step()


func _skip_windows() -> void:
    _windows.leave()
    _enter(Step.SETTINGS)
    _save_step()


func _finish() -> void:
    _agents.stop()
    _clear_sample()
    _app.db.settings.erase("tutorial_destination")
    _app.db.settings.erase("tutorial_keyboard")
    step = Step.DONE
    hide()
    set_process(false)
    _save_step()
    if _app.feeds.nested: _app.monitors.workspace.refresh_dock()


func _pass_lesson() -> void:
    if _app.mode: _app.close_all()
    if step in AGENT_STEPS:
        _agents.stop()
    _advance()


func _action() -> void:
    if _achieved or step == Step.VISOR and not _app.mode:
        _advance()
    elif _app.mode:
        _app.close_all()
    elif step in WINDOWS:
        _windows.act()
    elif step == Step.AGENT_SETUP:
        if not _agents.available():
            _advance()
        elif _agents.status == "ready":
            _app.db.settings.tutorial_agent = _agents.provider
            _app.ui.shortcuts.refresh_plugins()
            _advance()
        elif _agents.status in ["missing","install_failed"]:
            _agents.install()
            _agent_card()
        elif _agents.status == "signin":
            _agents.open_agent(true)
            _agent_card()
    elif step == Step.AGENT_BUILD:
        if _agents.status == "ready":
            _agents.open_agent(false)
            _agent_card()
        else:
            _enter(Step.AGENT_SETUP)
            _save_step()
    elif step == Step.WALK:
        if _ground.is_finite(): _app.stage.footpath.go(_ground,true)
    elif step in [Step.PARCEL,Step.FILE] and not _sample:
        return
    elif _command():
        _app.open(_command())


func _succeed(words: String, button := "") -> void:
    _achieved = true
    _card.progress(1.,L10n.text("Done"),words)
    _card.action_label(button if button else L10n.text("Continue"))
    _card.skip_step.hide()
    _card._key.hide()
    _target = null
    point = Vector2.INF
    queue_redraw()
    _card._action.grab_focus()


func _choose_plugins() -> void:
    if is_instance_valid(_picker) or _app.mode == "confirm_quit": return
    _picker = InstallChoice.new()
    _picker.appearance = U.theme_mode(_app.db.settings)
    _picker.confirm_plugins = _apply_plugins
    _picker.current_plugins = _app.plugins.list_plugins()
    _picker.finished.connect(_plugins_finished)
    add_child(_picker)


func _apply_plugins(choices: Dictionary) -> String:
    if _app.onboarding_destination:
        var next := choices.duplicate()
        next.onboarding = true
        next.welcome_pending = true
        next.tutorial_agent = _app.db.settings.get("tutorial_agent", "")
        if _app.db.settings.has("app_theme"): next.app_theme = _app.db.settings.app_theme
        if _app.db.settings.has(L10n.KEY): next[L10n.KEY] = _app.db.settings[L10n.KEY]
        if not StartupChoices.save(_app.onboarding_destination, next):
            return L10n.text("Couldn’t save your choices. Check that your island folder is writable.")
    else:
        for entry in _app.plugins.list_plugins():
            if not choices.has(entry.id) or choices[entry.id] == entry.enabled: continue
            var problem: String = _app.plugins.set_enabled(entry.id, choices[entry.id])
            if problem: return entry.name + " · " + problem
    return ""


func _plugins_finished() -> void:
    _picker.hide()
    _picker.queue_free()
    _finish()
    if _app.onboarding_destination: _app.reload_session("main")
    else: _app.toast(L10n.text("The island is yours. Replay the tour in Settings → Controls."),"check")


func _clear_sample() -> void:
    if _sample:
        _app.builder._unghost()
        _app.builder.ghosts.hide()
    _sample = {}
    _sample_point = Vector2.INF


func _screen_changed(previous: String, page: String) -> void:
    if not active(): return
    # The plugin chooser has its own canvas above the game menus. Pause it
    # along with the lesson so a window-close confirmation owns the input.
    if page == "confirm_quit":
        var focus := get_viewport().gui_get_focus_owner()
        _resume_focus = focus if focus and is_ancestor_of(focus) else null
        if is_instance_valid(_picker): _picker.hide()
        return
    if previous == "confirm_quit":
        if is_instance_valid(_picker): _picker.show()
        elif step == Step.PLUGINS: _choose_plugins.call_deferred()
        else: visible = not _resting()
        if is_instance_valid(_resume_focus): _resume_focus.grab_focus.call_deferred()
        return
    if page.is_empty() and _opened:
        _opened = false
        if step in [Step.BUILD,Step.PARCEL]:
            _explain()
            if _placed:
                if step == Step.PARCEL:
                    _show_sample()
                    _succeed(L10n.text("The chair fits here. Click Put away to clear the practice chair."),L10n.text("Put away"))
                else:
                    _succeed(L10n.text("You placed a plant. Open Builder any time to add trees, furniture and more."))
            elif _sample:
                _show_sample()
            return
        _advance()
        return
    if page and (page == _command() or (step == Step.APPS and page == "quick_find")):
        _opened = true
    _target = null
    point = Vector2.INF
    _age = 0.
    _explain()


func _explain() -> void:
    var lessons := LESSONS.filter(_available)
    if step == Step.AGENT_BUILD: lessons.insert(lessons.find(Step.PLUGINS), Step.AGENT_BUILD)
    var title := ""
    var instruction := ""
    var button := ""
    var key := ""
    var art := _command()
    var panel: bool = not _app.mode.is_empty()
    _card._skip.visible = step not in AGENT_STEPS
    _card.skip_step.text = L10n.text("Skip step")
    _card.skip_step.accessibility_name = _card.skip_step.text
    _card.skip_step.visible = step in [Step.ORBIT,Step.KEYS,Step.ZOOM,Step.FILE,Step.PARCEL,Step.BUILD] or step in AGENT_STEPS
    _card.skip_windows.visible = step in WINDOWS and step != Step.RETURN and not panel
    if not panel and step in WINDOWS:
        var item: Array = _windows.lesson()
        title = L10n.text(item[0])
        instruction = _windows.instructions()
        button = L10n.text(item[2])
        art = item[3]
        key = _windows.hint()
    elif panel:
        button = L10n.text("Continue")
        key = "Esc"
        match _app.mode:
            "bag":
                title = L10n.text("Carry items and files")
                instruction = L10n.text("Use Import files to copy files into Pockets. Press Esc or choose Continue to return to the island.")
            "build":
                var outdoors: bool = _app.db.outdoors(_app.db.area)
                title = L10n.text("Place the chair") if step == Step.PARCEL else (L10n.text("Plant some flowers") if outdoors else L10n.text("Place a plant"))
                instruction = L10n.text("Move the preview over open ground. When the base turns mint, left-click to place it.")
                button = L10n.text("Try again")
                art = "practice_chair" if step == Step.PARCEL else ("flowers" if outdoors else "floor_plant")
            "app_library", "quick_find":
                title = L10n.text("Your real apps")
                instruction = L10n.text("Search here to open an app inside the game. Close All apps to try working in two windows.") if _available(Step.BROWSER) else L10n.text("Search for an app or file. Press Esc to return to your island.")
            "settings":
                title = L10n.text("Make it yours")
                instruction = L10n.text("Change the look, sound and controls here. Find Replay tutorial under Controls. Close Settings to continue.")
            _:
                title = L10n.text("Back to the tour")
                instruction = L10n.text("Return to the island to pick up where you left off.")
                button = L10n.text("Return to island")
                key = ""
    else:
        match step:
            Step.WALK:
                title = L10n.text("Welcome to Nooken")
                instruction = L10n.text("Use WASD or the arrow keys to walk into the golden ring.")
                if _mouse_route: instruction += L10n.text(" You can also click the pin.")
                art = "walk" if _mouse_route else ""
                button = L10n.text("Walk to pin")
            Step.ORBIT:
                title = L10n.text("Turn with the mouse")
                instruction = L10n.text("Hold the right mouse button and drag sideways through 45°. Then release.")
                art = "orbit"
            Step.KEYS:
                title = L10n.text("Turn with the keyboard")
                instruction = _key_prompt()
                art = "keys"
                _card.turn_keys(_left_key(),_right_key(),_second)
            Step.ZOOM:
                title = L10n.text("Zoom in and out")
                instruction = _zoom_prompt()
                art = "zoom" if _mouse_route else ""
            Step.FILE:
                title = L10n.text("Drop a practice file")
                instruction = L10n.text("Hold the left mouse button on Pip.txt. Drag it to open ground and release when the base turns mint.")
                art = "paper"
            Step.PARCEL:
                if _sample:
                    title = L10n.text("Unpack the chair")
                    instruction = L10n.text("Furniture lands in a box. Click the box on the island to open Builder and try placing the chair.")
                    art = "practice_chair"
                    button = L10n.text("Unpack chair")
                else:
                    title = L10n.text("Drop a piece of furniture")
                    instruction = L10n.text("Drag the chair onto open ground and release. It lands in a box. This practice chair is temporary.")
                    art = "chair"
            Step.POCKETS:
                title = L10n.text("Look in your pockets")
                instruction = L10n.text("Open the highlighted bag to see what you brought to the island.")
                key = _app.ui.key_hint("bag","I")
                button = L10n.text("Open Pockets")
            Step.BUILD:
                title = L10n.text("Try Builder")
                instruction = L10n.text("Open Builder and place a plant on a patch of open ground.")
                key = _app.ui.key_hint("build","B")
                button = L10n.text("Open Builder")
            Step.APPS:
                title = L10n.text("Use your computer here")
                instruction = L10n.text("Open All apps to see what’s installed on your computer. After the tour, click a desk to work there, too.")
                button = L10n.text("All apps")
                art = "all_apps"
                if _app.feeds.nested:
                    key = "Ctrl + Alt + A" if _app.monitors.workspace.keys.alternate() else _app.ui.key_hint("app_library","Super + Alt + Space")
                else:
                    instruction = L10n.text("Open Launcher to find apps and files without leaving your island.")
                    button = L10n.text("Open Launcher")
                    art = "launcher"
            Step.SETTINGS:
                title = L10n.text("Open Settings")
                instruction = L10n.text("Press Esc on the island or click the gear to find your controls and preferences.")
                key = "Esc"
                button = L10n.text("Open Settings")
            Step.AGENT_SETUP:
                title = L10n.text("Connect an agent")
                instruction = L10n.text("An agent can help you explore, build, change settings and work with apps. Pick the one you want to use.")
                art = "agent"
            Step.AGENT_BUILD:
                title = L10n.text("Build your starter village")
                instruction = L10n.text("Open your agent, paste the prompt and send it. Return to the island to see what it builds.")
                art = "house"
            Step.VISOR:
                title = L10n.text("Try virtual screens")
                instruction = L10n.text("Use the headset shortcut to see app windows around you, or choose Continue.")
                if _visor: instruction = L10n.text("Use the headset shortcut to take it off, or choose Continue.")
                button = L10n.text("Continue")
                key = _app.ui.key_hint("visor","V")
    var side: bool = panel and _app.mode != "build"
    var picture: Texture2D
    if art == "practice_chair": picture = U.Art.icon("chair")
    elif art in ["flowers","floor_plant","house"]: picture = U.Art.icon(art)
    elif art and not side and art not in ["walk","orbit","keys","zoom","paper","chair"]: picture = _app.ui.badge(art)
    _card.present(lessons.find(step)+1, lessons.size(), title, instruction, button, key, art, picture, side)
    if not panel and step in AGENT_STEPS: _agent_card()
    if not panel and step in [Step.ORBIT,Step.KEYS,Step.ZOOM]: _camera_progress()
    if step == Step.FILE and _sample:
        _card.sample.hide()
        _succeed(L10n.text("Your file landed. Drag a file from an app and release at “Copy here” to leave the original in place."),L10n.text("Put away"))


# The launcher layer is above the desktop. Let the card receive its own
# clicks and keyboard traversal before a hosted window grabs the event.
func gui_input_only(event: InputEvent) -> bool:
    if step == Step.PLUGINS: return _app.mode != "confirm_quit"
    if event is InputEventMouse and visible and _app.monitors.is_focused():
        return _card.get_global_rect().has_point(event.position) and not _app.monitors._held
    if not event is InputEventKey or event.keycode != KEY_TAB or _resting(): return false
    if event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return false
    return true


# Intercept before the desktop and plugin dispatchers. Focused apps, system
# locking, text fields and Escape inside a panel retain their normal controls.
func blocks_shortcut(event: InputEvent) -> bool:
    if _app.carry.source and step in [Step.FILE,Step.PARCEL]:
        return event is InputEventKey and event.pressed and event.keycode not in [KEY_ESCAPE,KEY_R]
    if _resting(): return false
    if event is InputEventMouseButton:
        if not event.pressed: return false
        if step in WINDOWS and _app.monitors.is_focused(): return false
        var on_strip := _card._strip.visible and _card._strip.get_global_rect().has_point(event.position)
        if _achieved:
            return not _card.get_global_rect().has_point(event.position)
        if not _app.mode and event.button_index == MOUSE_BUTTON_LEFT:
            if step == Step.WALK and _ground.is_finite() and (on_strip or _over_pin(event.position)):
                _app.stage.footpath.go(_ground,true)
                return true
            if step in [Step.FILE,Step.PARCEL]:
                if _sample:
                    if step == Step.PARCEL and _sample_point.distance_to(event.position) < U.px(U.LARGE):
                        _action()
                        return true
                elif _card.sample.get_global_rect().has_point(event.position):
                    var item: Dictionary = _app.db.create("paper" if step == Step.FILE else "chair")
                    item.name = "Pip.txt" if step == Step.FILE else "Chair"
                    _app.carry.practice(item,event.position,_drop_sample)
                    return true
        if not _app.mode and step == Step.ZOOM and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            _wheel(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
            return true
        if not _app.mode and on_strip:
            if step == Step.ORBIT and event.button_index == MOUSE_BUTTON_RIGHT:
                _app.moving_view = true
                _app.view_start = event.position
                _app.drag_total = 0.
            return true
        if _app.mode and _app.mode != "build": return false
        if event.button_index == MOUSE_BUTTON_RIGHT: return step != Step.ORBIT
        if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]: return step != Step.ZOOM
        return event.button_index != MOUSE_BUTTON_LEFT
    if not event is InputEventKey or not event.pressed: return false
    var code: int = event.keycode if event.keycode else event.physical_keycode
    var plain: bool = not event.get_modifiers_mask()
    var bindings = _app.monitors.workspace.keys.bindings if _app.feeds.nested else null
    var id: String = bindings.lookup(event) if bindings else (KEYS.get(code,"") if plain else "")
    if id == "lock": return false
    var accept := plain and code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
    var focus := get_viewport().gui_get_focus_owner()
    if accept and not focus and _card._action.visible and not _app.mode and not event.echo:
        _action()
        return true
    if _achieved: return not accept
    if step == Step.ZOOM and not _app.mode:
        var zoom := IslandInput.zoom_direction(event)
        if zoom:
            _wheel(zoom)
            return true
    if step in WINDOWS and not _app.mode:
        if plain and code == KEY_ESCAPE:
            if step == Step.RETURN: _windows.leave()
            else: _skip_windows()
            return true
        if _windows.allows(event,id): return false
        if accept and focus: return false
        if _app.monitors.app_has_keyboard() and not event.meta_pressed and not event.alt_pressed and not event.ctrl_pressed:
            return false
        return true
    if accept and focus: return false
    if _app.mode:
        if plain and code == KEY_ESCAPE: return false
        if _app.mode == "build": return true
        if focus is LineEdit or focus is TextEdit:
            return event.meta_pressed or event.alt_pressed or (event.ctrl_pressed and code not in [KEY_A,KEY_C,KEY_X,KEY_V,KEY_Z,KEY_Y])
        if id == _app.mode and id == "bag": return false
        return not plain or code not in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]
    if plain and code == KEY_ESCAPE:
        if step == Step.SETTINGS: _app.open("settings")
        elif _app.stage.footpath.active: _app.stage.footpath.cancel()
        return true
    if step == Step.APPS and id == "all_apps": return false
    if step == Step.APPS and _windows and not bindings and not event.shift_pressed:
        if event.ctrl_pressed and event.alt_pressed and code == KEY_A: return false
        if event.meta_pressed and event.alt_pressed and code == KEY_SPACE: return false
    if id and id == _command(): return false
    return true


func _resting() -> bool:
    return (_app.mode == "confirm_quit" or (_app.monitors.is_focused() and step not in WINDOWS)
        or _app.work_focus.active or _app.busy or _app.stage.flight.active or _app.carry.dragging or _app._choosing_file()
        or (_app.feeds.nested and _app.monitors.workspace.palette.visible))


func _process(delta: float) -> void:
    if step == Step.PLUGINS: return
    if not _available(step):
        _advance()
        return
    if step in AGENT_STEPS and _agents.poll() and not _achieved:
        _agent_card()
    visible = not _resting()
    if not visible or _achieved: return
    _age += delta
    point = Vector2.INF
    _target = null
    var stage = _app.stage
    if _app.mode:
        if _app.mode == "build" and _app.args.get("tutorial_piece",false):
            var build = _app.builder
            if not build.ghosts.visible or not build.patch:
                _card._instruction.text = _card._words
            elif build.reason:
                _card._instruction.text = build.reason + L10n.text(" Move the preview to another spot.")
            else:
                _card._instruction.text = L10n.text("This spot fits. Left-click to place the practice chair.") if step == Step.PARCEL else L10n.text("This spot fits. Left-click to keep the plant here.")
        if CLOSE.has(_app.mode) or _app.mode in ["bag","projects"]:
            _target = _app.ui.overlay.find_child(CLOSE.get(_app.mode,"WindowClose"),true,false)
    elif step in WINDOWS:
        if step not in [Step.BROWSER,Step.RETURN] and not _app.monitors.is_focused():
            _skip_windows()
        elif _windows.complete(delta,_card):
            if step == Step.RETURN: _windows.leave()
            _advance()
    else:
        match step:
            Step.WALK:
                _walk_target(delta)
            Step.ORBIT:
                if not _app.moving_view and absf(_turn) >= MOUSE_TURN:
                    _card.drag_hint(INF)
                    _succeed(L10n.text("You turned the camera with a right drag. Next, try the keys."))
                elif not _app.moving_view and is_finite(_card._drag):
                    _card.drag_hint(INF)
                    _camera_progress()
            Step.KEYS,Step.ZOOM:
                pass
            Step.FILE,Step.PARCEL:
                if _sample:
                    _sample_point = stage.camera.unproject_position(_app.builder.supports[0].global_position + Vector3.UP*.15)
                    point = _sample_point
                else:
                    _target = _card.sample
            Step.SETTINGS: _target = _app.ui.settings_btn
            Step.AGENT_SETUP: pass
            Step.AGENT_BUILD:
                if _app.db.objects.has(WorldTools.STARTER_HOME):
                    _card._extras.hide()
                    _succeed(L10n.text("Your furnished cottage is ready. It stays on the island after the tour."))
            Step.VISOR:
                if _app.monitors.wearing_visor() != _visor: _advance()
                else: _target = _app.ui.shortcuts.button_for("visor")
            _: _target = _app.ui.shortcuts.button_for(_command())
    if is_instance_valid(_target) and _target.is_visible_in_tree():
        point = _target.get_global_rect().get_center()
    queue_redraw()

func _exit_tree() -> void:
    if _agents: _agents.stop()


func _select_agent(provider: String) -> void:
    if step != Step.AGENT_SETUP or not _agents.available(): return
    _agents.select(provider)
    _agent_card()


func _check_agent() -> void:
    _agents.message = ""
    _agents.check()
    _agent_card()


func _copy_agent_request() -> void:
    _agents.copy_prompt(_agents.request())
    _agents.message = L10n.text("Prompt copied. Paste it into your agent and send it.")
    _agent_card()


func confirm_t3_agent(code: String) -> bool:
    if step != Step.AGENT_SETUP or not _agents.confirm_t3(code): return false
    _agent_card()
    return true


func _agent_card() -> void:
    var name_: String = Agents.PROVIDERS.get(_agents.provider,["Your agent"])[0]
    var setup_page := step == Step.AGENT_SETUP
    var state := _agents.status
    var notice := _agents.message
    var action := ""
    if setup_page:
        if not _agents.available():
            _card.action_label(L10n.text("Continue"))
            _card.show_agent(true,"","unsupported",L10n.text("Agent setup is available in the full Linux player with local agent tools enabled."),"")
            _card.skip_step.hide()
            return
        match state:
            "checking":
                notice = L10n.text("Checking %s…") % name_
            "missing":
                notice = L10n.text("Install %s for your Linux account to continue.") % name_
                action = L10n.text("Install ") + name_
            "downloading":
                notice = L10n.text("Downloading %s…") % name_
            "installing":
                notice = L10n.text("Installing %s…") % name_
            "install_failed":
                if notice.is_empty(): notice = L10n.text("Couldn’t install %s. Check your connection and try again.") % name_
                action = L10n.text("Retry installation")
            "unavailable":
                notice = L10n.text("Couldn’t check %s. Try again or choose another agent.") % name_
            "signin":
                action = L10n.text("Open T3 Code") if _agents.provider == "t3" else L10n.text("Sign in to ") + name_
                if notice.is_empty():
                    notice = Agents.T3_SIGNIN if _agents.provider == "t3" else L10n.text("Finish sign-in in the provider’s terminal or browser, then return here.")
            "ready":
                if notice.is_empty(): notice = L10n.text("%s is signed in on this computer.") % name_
                action = L10n.text("Continue")
    elif state == "checking":
        notice = L10n.text("Checking %s…") % name_
    elif state == "ready":
        action = L10n.text("Open ") + name_
        if notice.is_empty(): notice = L10n.text("Waiting for your agent to place the cottage.")
    else:
        action = L10n.text("Connect agent")
        notice = L10n.text("Sign in to an agent to start the build.")
    _card.action_label(action)
    _card.show_agent(setup_page,_agents.provider,state,notice,_agents.request() if not setup_page else "")


func agent_build_ready() -> bool:
    return step == Step.AGENT_BUILD and _agents.status == "ready"


func _left_key() -> String:
    return _app.ui.key_hint("orbit_left","Q")


func _right_key() -> String:
    return _app.ui.key_hint("orbit_right","R")


func _key_prompt() -> String:
    var key := _right_key() if _second else _left_key()
    var direction := L10n.text("right") if _second else L10n.text("left")
    return L10n.text("Hold %s to turn %s through 30°. Release when the bar fills.") % [key,direction]


func _zoom_prompt() -> String:
    var zoom := L10n.text("Zoom in") if _zoom_direction < 0 else L10n.text("Zoom out")
    var key := L10n.text("+ or =") if _zoom_direction < 0 else "−"
    var direction := L10n.text("up") if _zoom_direction < 0 else L10n.text("down")
    var control := L10n.text("press %s or scroll %s with two fingers") % [key, direction]
    if _second: return L10n.text("%s to return to your starting view. Press %s or scroll %s.") % [zoom, key, direction]
    return L10n.text("%s twice. Each time, %s.") % [zoom, control]


func _camera_progress() -> void:
    if step == Step.ZOOM:
        _card.progress(_notches/4.,"%d / 4" % _notches,_zoom_prompt())
        return
    var goal := MOUSE_TURN if step == Step.ORBIT else KEY_TURN
    var fraction := minf(1.,absf(_turn)/goal)
    var prompt := _card._words
    if step == Step.KEYS:
        var key := _right_key() if _second else _left_key()
        prompt = L10n.text("Release %s.") % key if fraction >= 1. else _key_prompt()
    elif fraction >= 1.: prompt = L10n.text("That’s it! Release the right mouse button.")
    elif absf(_turn) > 0.: prompt = L10n.text("Keep dragging sideways with the right mouse button until the bar fills.")
    _card.progress(fraction,"%d° / %d°" % [floori(fraction*roundf(rad_to_deg(goal))),roundi(rad_to_deg(goal))],prompt)


func mouse_turn(angle: float) -> void:
    if step != Step.ORBIT or _achieved or _app.mode: return
    # Count only the yaw actually produced by the right drag. A tilt or
    # oscillating over the same few pixels cannot fill the bar.
    _turn += angle
    _card.drag_hint(clampf(-_turn/MOUSE_TURN,-1.,1.))
    _camera_progress()


func keyboard_turn(angle: float) -> void:
    if step != Step.KEYS or _achieved or not visible: return
    _card.press_key(-1 if not angle else (0 if angle > 0. else 1))
    if angle:
        if (angle < 0.) != _second:
            _card._cue.text = L10n.text("Try the gold key. ") + _key_prompt()
            return
        _turn += absf(angle)
        _was_turning = true
    elif _was_turning:
        _was_turning = false
        if _turn >= KEY_TURN:
            if _second or not _right_key():
                _card.finish_keys()
                _succeed(L10n.text("You can now turn the camera with the keyboard."))
                return
            _second = true
            _turn = 0.
            _card.turn_keys(_left_key(),_right_key(),true)
    elif _card._cue.text.begins_with(L10n.text("Try the gold key. ")):
        _card._cue.text = _key_prompt()
        return
    else:
        return
    _camera_progress()


func _wheel(direction: int) -> void:
    if direction != _zoom_direction: return
    var before: float = _app.stage.zoom
    _app.stage.dolly(direction)
    var zoom: float = _app.stage.zoom
    if is_equal_approx(before,zoom): return
    _notches += 1
    if _second:
        if (zoom-_app.stage.clamp_zoom(_zoom_start))*direction >= -.0001:
            _app.stage.zoom = _zoom_start
            _succeed(L10n.text("Use + and − or two-finger scrolling to adjust your view."))
            return
    elif _notches >= 2 or is_equal_approx(zoom,_app.stage.clamp_zoom(zoom * (2. if direction > 0 else .5))):
        _second = true
        _zoom_direction *= -1
        _notches = 2
    _camera_progress()


func _drop_sample(item: Dictionary) -> void:
    _sample = item
    _show_sample()
    _explain()


func _show_sample() -> void:
    _app.builder._set_ghost([_sample],true,true)
    _app.builder.ghosts.show()


func placed(item: Dictionary) -> void:
    _placed = true
    if step == Step.PARCEL: _sample = item.duplicate(true)


func _walk_target(delta: float) -> void:
    var stage = _app.stage
    _look_again -= delta
    if not _ground.is_finite() and _look_again <= 0.:
        _look_again = .32
        _ground = _choose_destination()
        if _ground.is_finite():
            _app.db.settings.tutorial_destination = [_app.db.area,_ground.x,_ground.y]
            _app.db.remember()
        _card.skip_step.visible = not _ground.is_finite()
        _card._action.visible = _ground.is_finite()
        _walk_hint(_card._words if _ground.is_finite() else L10n.text("Walk into a clear area to find a spot for the pin."))
    if not _ground.is_finite(): return
    var distance: float = _app.db.player.distance_to(_ground)
    if distance <= PIN_RADIUS and not stage.footpath.active:
        _succeed(L10n.text("You reached the pin."))
        return
    # Only the screen cue can move. The destination remains a world coordinate,
    # even when the camera loses sight of it or the player walks behind a tree.
    var goal := Vector3(_ground.x,stage.altitude(_ground),_ground.y)
    var pixel: Vector2 = stage.camera.unproject_position(goal)
    if stage.camera.is_position_behind(goal): pixel = size - pixel
    var inset := U.px(U.TILE_SM)
    point = pixel.clamp(Vector2(inset,U.px(U.TILE_LG)),Vector2(size.x-inset,_card.position.y-inset))
    var clipped: bool = not point.is_equal_approx(pixel) or stage.camera.is_position_behind(goal)
    _walk_hint(L10n.text("Follow the marker at the edge of the screen back to the ring.") if clipped else _card._words)


func _walk_hint(words: String) -> void:
    if _card._strip.visible: _card._cue.text = words
    else: _card._instruction.text = words


func _choose_destination() -> Vector2:
    var start: Vector2 = _app.db.player
    for offset: Vector2 in WALK_SPOTS:
        var candidate := start + offset.rotated(-_app.stage.yaw)
        if _open_ground(candidate): return candidate
    # On replay the player may be beside a wall or looking through furniture.
    # Search all sides before settling for a reachable spot outside the view.
    var fallback := Vector2.INF
    for radius: float in [2.,1.25,3.2,.85]:
        for i in 16:
            var at := start + Vector2.from_angle(i*TAU/16.) * radius
            if _open_ground(at): return at
            if not fallback.is_finite() and _clear_walk(start,at): fallback = at
    return fallback


func _clear_walk(start: Vector2, at: Vector2) -> bool:
    var stage = _app.stage
    var outdoors: bool = _app.db.outdoors(_app.db.area)
    var steps := ceili(start.distance_to(at)/stage.RADIUS)
    for n in range(steps,0,-1):
        var spot := start.lerp(at,float(n)/steps)
        if outdoors and not stage.bay.can_walk(spot): return false
        if not _app.db.native.can_stand(_app.db.area,spot,stage.RADIUS): return false
    return true


func _open_ground(at: Vector2) -> bool:
    var stage = _app.stage
    if _app.db.outdoors(_app.db.area) and not stage.bay.can_walk(at): return false
    var world := Vector3(at.x,stage.altitude(at),at.y)
    var camera: Camera3D = stage.camera
    if camera.is_position_behind(world): return false
    var pixel := camera.unproject_position(world)
    var bounds := Rect2(Vector2.ZERO,size).grow(-U.px(U.TILE_SM))
    return bounds.has_point(pixel) and pixel.y>U.px(U.TILE_LG) and not _card.get_rect().grow(U.px(U.HERO)).has_point(pixel) \
        and not stage.pick(pixel) and _clear_walk(_app.db.player,at)


func _over_pin(at: Vector2) -> bool:
    if not _ground.is_finite() or not point.is_finite(): return false
    return Rect2(point-Vector2(45,132),Vector2(90,155)).has_point(at) or (at-point).length()<58.


func _draw() -> void:
    if not active() or not point.is_finite(): return
    var pulse := 0.5 if U.reduced_motion else .5 + sin(_age*4.)*.5
    if step == Step.PARCEL and _sample:
        draw_set_transform(point-Vector2(0.,U.px(U.LARGE)+pulse*U.px(U.GAP)))
        draw_texture_rect(_card.artwork.arrow_down,Rect2(-20,-22,40,44),false)
    elif is_instance_valid(_target):
        var rect := _target.get_global_rect()
        var margin := U.px(U.SM) + pulse * U.px(U.XS)
        draw_style_box(_outline,rect.grow(margin))
        var side := Vector2.LEFT if point.x > size.x*.5 else Vector2.RIGHT
        if _target == _card.sample: return
        if _app.mode: side = Vector2.RIGHT
        var offset := side * (rect.size.x*.5 + margin + U.px(U.XXL) + pulse*U.px(U.SM))
        draw_set_transform(point+offset)
        var arrow := _card.artwork.arrow_left if side == Vector2.RIGHT else _card.artwork.arrow_right
        draw_texture_rect(arrow,Rect2(-22,-20,44,40),false)
    elif step == Step.WALK:
        var at: Vector2 = _app.db.player
        var feet: Vector2 = _app.stage.camera.unproject_position(Vector3(at.x,_app.stage.altitude(at),at.y))
        _card.artwork.marker(self,feet,point,pulse,_over_pin(get_local_mouse_position()),_app.stage.footpath.active)
