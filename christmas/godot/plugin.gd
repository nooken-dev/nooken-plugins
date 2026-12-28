extends Node
## The manager owns the collection. The island owns every placed object.
const Kit := preload("res://plugins/external/christmas/kit.gd")
const U := preload("res://ui/paint.gd")
const Config := preload("res://config/game_config.gd")
const Guest := preload("res://plugins/external/christmas/guest.gd")
const Package := preload("res://plugins/host/package.gd")
static var _description: Dictionary
var _app
var _clock: Timer


func activate(controller, _manager) -> String:
    var data := _builder_collection()
    if data.is_empty():
        return L10n.text("The plugin returned an invalid response.")
    _app = controller
    var search := {}
    for entry: Array in data.search:
        search[entry[0]] = entry[1]
    _app.db.build_collections[Kit.SECTION] = {
        "terms": data.terms, "search": search, "layouts": layouts(_app.db.catalog),
    }
    _clock = Timer.new()
    add_child(_clock)
    _clock.one_shot = true
    _clock.ignore_time_scale = true
    _clock.timeout.connect(_update_clock)
    _app.applied_settings.connect(_update_clock)
    Config.watch(self, ["preferences.display", "profile"], _update_clock)
    _update_clock()
    _app.build_ui.queue()
    return ""


func deactivate() -> void:
    _clock.stop()
    _app.applied_settings.disconnect(_update_clock)
    _app.db.build_collections.erase(Kit.SECTION)
    Kit.motion(false, Vector2(.63, -.86))
    if _app.builder.section == Kit.SECTION or _app.builder.plan.get("section") == Kit.SECTION:
        _app.builder.section = "Homes"
        _app.builder.reset()
    if _app.build_ui.return_section == Kit.SECTION: _app.build_ui.return_section = "Homes"
    _app.build_ui.queue()


func draw_plugin_settings(page, parent: Control) -> void:
    var card: VBoxContainer = page.section(parent, L10n.text("Build catalog"))
    var preview := U.row(card, U.MD, BoxContainer.ALIGNMENT_CENTER)
    for kind: String in ["snowman", "snow_globe", "holiday_gifts", "toy_train"]:
        U.texture(preview, U.Art.icon(kind), U.EMBLEM)
    U.wrap(U.txt(card, L10n.text("Seasonal furniture and animated decorations are available in Build."), U.SMALL, U.SOFT))
    var open: Callable = _app.open.bind("build_catalog", {"section": Kit.SECTION})
    U.button(card, L10n.text("View collection"), open, U.ACTIVE, U.ACTIVE_INK, "build").name = "ChristmasCollection"


func _update_clock() -> void:
    var now := Time.get_time_dict_from_system()
    var minute := float(now.minute) / 60.
    var hands := -TAU * Vector2(minute, (now.hour % 12 + minute) / 12.)
    Kit.motion(not Config.preferred(_app.db.settings, "preferences.display", "reduced_motion", false), hands)
    _clock.start(60. - now.second)


static func _builder_collection() -> Dictionary:
    if _description.is_empty():
        var packet := {"api": Package.API, "event": "enabled", "data": {}}
        var output := Guest.describe(JSON.stringify(packet))
        var reply: Variant = JSON.parse_string(output) if not output.is_empty() else null
        if reply is Dictionary:
            _description = reply.get("builder_collection", {})
    return _description


static func layouts(catalog: Dictionary) -> Array:
    var plans := []
    var data := _builder_collection()
    if data.is_empty(): return plans
    var names := {
        "christmas_square": L10n.text("Village square"),
        "christmas_cocoa": L10n.text("Cocoa break"),
        "christmas_eve": L10n.text("New Year’s Eve"),
    }
    # Use the same relative coordinates and support indices as My layouts.
    for layout: Dictionary in data.layouts:
        var id: String = layout.id
        var plan := {"uid": id, "name": names[id], "icon": id, "section": Kit.SECTION,
            "style": 0, "roots": 0, "yard": false, "pieces": []}
        for part: Dictionary in layout.pieces:
            var support := -1 if part.support == null else int(part.support)
            var height := 0.
            if support < 0:
                plan.roots += 1
            else:
                height = catalog[layout.pieces[support].kind].size[2]
            if catalog[part.kind].get("yard", false): plan.yard = true
            plan.pieces.append({"kind": part.kind, "x": part.x / 1000., "z": part.z / 1000., "y": height,
                "yaw": part.yaw / 1000., "style": 0, "support": support})
        plans.append(plan)
    return plans
