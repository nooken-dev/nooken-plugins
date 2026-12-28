extends Node
## Each expedition has a separate landing site, rover and cabin.
const ID := "nooken.moon"
const SPAWN := Vector2(0., 2.5)
const U := preload("res://ui/paint.gd")
const Items := preload("res://plugins/host/items.gd")
const Kit := preload("res://plugins/external/moon/kit.gd")
const Layout := preload("res://plugins/external/moon/layout.gd")
const Globe := preload("res://plugins/external/moon/globe.gd")
const Cabin := preload("res://plugins/external/moon/cabin.gd")
const Launch := preload("res://plugins/external/moon/launch.gd")
const Relay := preload("res://plugins/external/moon/relay.gd")
const Rover := preload("res://plugins/external/moon/rover.gd")
const GUIDE := "Walk or drive around the Moon, or orbit the camera to find Earth. Build within the marked belt around the equator."
const ROVER_BOARD := "Drive Lunar rover"
const ROVER_EXIT := "Get off rover"
const ROVER_CONTROLS := "Drive with %s. Esc to get off."
var _app
var _landscape: Dictionary
var _trip: Launch
var _relay: Relay


func activate(app, manager) -> void:
    _app = app
    manager.add_hook(ID,&"warm_graphics",_warm_graphics)
    manager.add_hook(ID,&"object_action",_object_action)
    manager.add_hook(ID,&"save_preferences",_save_rover)
    Items.register_kit(Kit)
    app.db.build_collections.Moon = {"locations":["moon"], "terms":"lunar moon space", "layouts":[]}
    var areas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://plugins/external/moon/areas.json"))
    _landscape = areas["@moon"]
    var size: Array = _landscape.size
    _landscape.size = Vector2(size[0], size[1])
    app.locations.register(self, {"id":"moon", "name":"Moon", "instance_name":L10n.text("Moon base"), "icon":"moon",
        "badge_path":"res://assets/badges/dock_moon.svg",
        "ribbon":&"desktop.dock_moon", "edge":&"desktop.dock_moon_edge",
        "area":"@moon", "spawn":SPAWN}, areas)


func deactivate() -> void:
    _app.stage.dismount()
    if is_instance_valid(_trip): _trip.queue_free()
    _trip = null
    if is_instance_valid(_relay): _relay.queue_free()
    _relay = null
    _app.db.build_collections.erase("Moon")
    _app.locations.remove("moon")


func _warm_graphics(rack: Node3D) -> void:
    # Submit real meshes with the active renderer and MSAA preset under
    # the loading curtain. No expedition, save or stage change is needed.
    var samples := Node3D.new()
    rack.add_child(samples)
    samples.scale = Vector3.ONE*.005
    samples.position = Vector3(.12,-.02,0.)
    for i in Kit.IDS.size():
        var item := Kit.make(Kit.IDS[i])
        samples.add_child(item)
        item.position = Vector3(i*5.-20.,11.,0.)
    Globe.warm_graphics(samples,_landscape)
    # Keep the miniature under the disposable rack. A live launch rig
    # must never inherit the warm-up camera's transform or tiny scale.
    var preview := Launch.new()
    samples.add_child(preview)
    preview.warm_graphics()
    var gate := Relay.new()
    samples.add_child(gate)
    gate.warm_graphics()
    _relay = Relay.new()
    _app.stage.add_child(_relay)
    _trip = Launch.new()
    _app.stage.add_child(_trip)


func prepare() -> String:
    var db = _app.db
    if db.settings.get("moon_furnished", false): return ""
    if not db.objects.values().any(func(o): return o.area == "@moon"):
        var plan := Layout.seed(db)
        for item: Dictionary in plan.put:
            if db.objects.has(item.id): return L10n.text("An existing item already uses this lunar building ID.")
        plan.put.append_array(Cabin.furnish(db, "moon_home"))
        var problem: String = db.change(plan)
        if problem: return L10n.text("Couldn’t prepare the landing site. ") + problem
    db.settings.moon_furnished = true
    return ""

func starter_layout(areas: Dictionary) -> Dictionary:
    var area: String = areas["@moon"]
    var suffix := "_" + area.get_slice("~", 1)
    var plan := Layout.seed(_app.db, area, suffix)
    plan.put.append_array(Cabin.furnish(_app.db, "moon_home" + suffix))
    return plan


func build_interior(stage) -> void:
    var globe := Globe.new()
    stage.surface = globe
    stage.room_shell.add_child(globe)
    globe.build(stage, _landscape)
    _app.applied_settings.connect(globe.refresh_effects)


func build_room(stage) -> void:
    Cabin.build(stage, _app)


func open_door(model: Node3D, amount: float) -> void:
    Kit.set_open(model, amount)


func decorate(node: Node3D, item: Dictionary) -> void:
    if item.kind == "moon_dish": _app.stage.surface.dishes.append(node)


func _object_action(id: String) -> Dictionary:
    var item: Dictionary = _app.db.objects.get(id,{})
    if item.get("kind") != "moon_rover" or _app.db.location_template(_app.db.area) != "@moon" or not _app.stage.nodes.has(id): return {}
    if _app.stage.ride and _app.stage.ride.id == id:
        return {"world_label":L10n.text(ROVER_EXIT),"use":_app.stage.dismount}
    var globe = _app.stage.surface
    return {"world_label":L10n.text(ROVER_BOARD),"use":_board_rover.bind(id),
        "in_reach":globe and globe.rover_in_reach(id,_app.db.player)}


func _board_rover(id: String) -> void:
    if _app.stage.ride or _app.busy: return
    _app.stage.ride = Rover.new(_app,id)
    if absf(_app.db.player.x-_app.stage.ride.at.x)>4.: _app.stage.snap_view()
    _app.ui.shortcuts.rebuild()
    var keys := PackedStringArray()
    for binding in [["walk_forward","W"],["walk_left","A"],["walk_backward","S"],["walk_right","D"]]:
        var key: String = _app.ui.key_hint(binding[0],binding[1])
        if key: keys.append(key)
    var arrows: bool = not _app.feeds.nested or _app.monitors.workspace.keys.bindings == null
    if not arrows:
        for binding: String in ["arrow_forward","arrow_left","arrow_backward","arrow_right"]:
            var key: String = _app.ui.key_hint(binding,"")
            if key: keys.append(key)
    var movement := " / ".join(keys)
    if arrows and movement: movement = L10n.text("%s or arrow keys") % movement
    elif arrows: movement = L10n.text("Arrow keys")
    if movement: _app.toast(L10n.text(ROVER_CONTROLS) % movement,"location")


func _save_rover() -> void:
    if _app.stage.ride: _app.stage.ride.checkpoint()


func travel_to_area(land: Callable, destination: String, target: String) -> void:
    # Only an open-air route has room for the rocket. Keep the same
    # transport in both directions, including saved rooms and Office floors.
    var db = _app.db
    if destination not in ["island","moon"] or not _outdoor(db.area) or not _outdoor(target):
        if not is_instance_valid(_relay):
            _relay = Relay.new()
            _app.stage.add_child(_relay)
        _relay.start(_app,land)
        await _relay.finished
        return
    if not is_instance_valid(_trip):
        _trip = Launch.new()
        _app.stage.add_child(_trip)
    _trip.start(_app,land)
    await _trip.finished


func _outdoor(area: String) -> bool:
    return _app.db.location_template(area) == "@moon" or _app.db.outdoors(area)


func draw_directory(root: Control) -> void:
    U.wrap(U.txt(root, GUIDE, U.BODY, U.SOFT))
    var row := U.row(U.sheet(root, U.WHITE, U.R_GROUP, U.LG, U.LG), U.MD)
    U.texture(row, U.Art.icon("moon_flag"), U.TILE_MD)
    var body := U.col(row, U.GAP)
    U.stretch(body)
    U.txt(body, L10n.text("Landing site"), U.LEAD, U.INK, U.HEAVY)
    var instance: String = _app.locations.current_instance()
    var landing: String = _app.locations.instance_area(instance, "@moon")
    U.button(body, L10n.text("Return to landing site"), _app.locations.choose_instance.bind(instance, landing),
        U.FACE, U.INK, "location", U.TOOL).name = "MoonLanding"
    U.button(root, L10n.text("Build on the Moon"), _app.open.bind("build_catalog", {"section":L10n.text("Moon")}),
        U.ACTIVE, U.ACTIVE_INK, "build").name = "MoonBuild"
