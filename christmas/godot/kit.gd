extends RefCounted
## Saved models remain available even when their Builder collection is off.
const Pieces := preload("res://world/scenery/pieces.gd")
const SKIN := preload("res://plugins/external/christmas/christmas.gdshader")
const DEPTH := preload("res://plugins/external/christmas/depth.gdshader")
const SECTION := "Christmas"
const HOUSES := ["gingerbread_house", "winter_chalet"]
const Saved := preload("res://world/holiday_content.gd")
const WALL := Saved.WALL
const IDS := Saved.IDS
const ARRANGEMENTS := Saved.ARRANGEMENTS
const PORTRAITS := Saved.PORTRAITS
const COLUMNS := 9
const ROWS := 3
const FINISHES := [
    ["116958", "D62E4A"], ["BB3440", "238573"], ["24518E", "65D7DF"],
    ["51753C", "F69F38"], ["553B78", "ED82A2"], ["D98827", "852E47"],
]
static var _meshes := {}
static var _paints := {}
static var _glass: StandardMaterial3D
static var _animate := false
static var _hands := Vector2(.63, -.86)
static var _night := 0.
static var _depth: ShaderMaterial


static func set_time(value: float) -> void:
    _night = value
    for paint: ShaderMaterial in _paints.values():
        paint.set_shader_parameter("evening", value)


static func motion(enabled: bool, hands: Vector2) -> void:
    _animate = enabled
    _hands = hands
    for paint: ShaderMaterial in _paints.values():
        _pose(paint)
    if _depth: _pose(_depth)


static func _pose(paint: ShaderMaterial) -> void:
    paint.set_shader_parameter("animate", _animate)
    paint.set_shader_parameter("hands", _hands)


static func set_depth_pass(paint: ShaderMaterial) -> void:
    _depth = paint
    _pose(_depth)


static func _material(style: int) -> ShaderMaterial:
    style = posmod(style, FINISHES.size())
    if not _paints.has(style):
        var paint := ShaderMaterial.new()
        paint.shader = SKIN
        paint.set_shader_parameter("dye", Color(FINISHES[style][0]))
        paint.set_shader_parameter("ribbon", Color(FINISHES[style][1]))
        paint.set_shader_parameter("evening", _night)
        _pose(paint)
        _paints[style] = paint
    return _paints[style]


static func _mesh(kind: String) -> Mesh:
    if not _meshes.has(kind):
        var scene := load("res://plugins/external/christmas/meshes/%s.glb" % kind) as PackedScene
        var root := scene.instantiate()
        var part := root as MeshInstance3D
        if not part: part = root.find_children("*", "MeshInstance3D", true, false).front()
        _meshes[kind] = part.mesh
        root.free()
    return _meshes[kind]


static func make(kind: String, style: int) -> MeshInstance3D:
    var model := MeshInstance3D.new()
    model.name = kind.to_pascal_case()
    model.mesh = _mesh(kind)
    model.material_override = _material(style)
    model.extra_cull_margin = 5.5 if kind == "new_year_stars" else .24
    if kind in HOUSES:
        model.set_meta(&"bay_entry", true)
        Pieces.add_chimney(model)
        Pieces.add_lamp(model, Vector3(0., 1.981, 2.571), .62, 2.914)
    elif kind == "winter_lantern":
        Pieces.add_lamp(model, Vector3(0., 2.04, 0.), 1.38, 4.66)
    elif kind == "stocking_hearth":
        Pieces.add_lamp(model, Vector3(0., .61, .53), 1.14, 2.82)
    elif kind == "snow_globe":
        _dome(model)
    return model


static func _dome(model: MeshInstance3D) -> void:
    if not _glass:
        _glass = StandardMaterial3D.new()
        _glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        _glass.albedo_color = Color("BCEAFF32")
        _glass.roughness = .14
        _glass.rim_enabled = true
        _glass.rim = .86
    var dome := MeshInstance3D.new()
    dome.mesh = _mesh("snow_globe_glass")
    dome.material_override = _glass
    dome.position.y = .308
    dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    model.add_child(dome)
