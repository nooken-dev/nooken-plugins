extends RefCounted
## Builder, the world and boarding all instance the same cabinet of parts.
const Models := preload("res://plugins/external/moon/models.gd")
const Objects := preload("res://features/objects/kit.gd")
const IDS := ["moon_habitat", "moon_greenhouse", "moon_rover", "moon_dish",
    "moon_solar", "moon_flag", "moon_crate", "moon_beacon"]
const COLUMNS := 8
const ROWS := 1
# Enamel, livery, stripe and frame for each of Builder's six finishes.
const LIVERY := [
    "fff2dc ef5031 ffba43 207084", "fff0db 1aa69e ffa268 235c70",
    "d4e1e6 36415b e9ac56 293c58", "fff0fa 9663c7 ff9184 534179",
    "effaff 2a7bc7 70e2d2 305281", "fff3cf ef9f22 3cbca9 28666c",
]
const FITTINGS := "aec7d2 3e495c 1e619a 56bddc f9b446 ffba48 62e9dd fffff6 24407a 8cc7ed 87523a 20825b 91d247 ff9224 fff1d3 ff4722 424aa1"
static var _materials := {}
static var _parts := {}
static var _canopy: StandardMaterial3D
static var _atlas: Texture2D
static var _wheels: Array[ArrayMesh] = []


static func _paint(style: int) -> ShaderMaterial:
    style = posmod(style, LIVERY.size())
    if not _materials.has(style):
        var colors := PackedColorArray()
        for code in (LIVERY[style] + " " + FITTINGS).split(" "):
            colors.append(Color(code).srgb_to_linear())
        _materials[style] = Objects.glaze(colors)
    return _materials[style]


static func _assembly(kind: String, style: int) -> Node3D:
    if not _parts.has(kind):
        var parts := {"Craft": Models.mesh(kind + "_Craft")}
        match kind:
            "moon_habitat", "rocket": parts.Hatch = Models.mesh(kind + "_Hatch")
            "moon_greenhouse": parts.Glass = Models.mesh(&"moon_greenhouse_Glass")
            "moon_dish": parts.Receiver = Models.mesh(&"moon_dish_Receiver")
        _parts[kind] = parts
    var root := Node3D.new()
    root.name = kind.to_pascal_case()
    for part: String in _parts[kind]:
        var mesh := MeshInstance3D.new()
        mesh.name = part
        mesh.mesh = _parts[kind][part]
        mesh.material_override = _paint(style)
        root.add_child(mesh)
        if part == "Hatch":
            mesh.position = Models.AIRLOCK if kind == "moon_habitat" else Models.HATCH
        elif part == "Glass":
            if not _canopy:
                _canopy = StandardMaterial3D.new()
                _canopy.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
                _canopy.albedo_color = Color("76dcf732")
                _canopy.roughness = .12
                _canopy.metallic_specular = .56
            mesh.material_override = _canopy
            mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    if kind == "moon_rover":
        if _wheels.is_empty():
            _wheels = [Models.mesh(&"rover_left"), Models.mesh(&"rover_right")]
        var wheels := Node3D.new()
        wheels.name = "Wheels"
        root.add_child(wheels)
        for index in _wheels.size():
            for z in [-Models.WHEEL_AXLE_SPACING,0.,Models.WHEEL_AXLE_SPACING]:
                var wheel := MeshInstance3D.new()
                wheel.mesh = _wheels[index]
                wheel.material_override = _paint(style)
                wheels.add_child(wheel)
                wheel.position = Vector3((2.*index-1.)*Models.WHEEL_HALF_TRACK,Models.WHEEL_HUB_HEIGHT,z)
    return root


static func make(kind: String, style := 0) -> Node3D:
    if kind not in IDS:
        push_error("Unknown Moon furnishing " + kind)
        return Node3D.new()
    return _assembly(kind, style)


static func rocket(style := 0) -> Node3D:
    return _assembly("rocket", style)


static func relay_pad() -> Node3D:
    return _assembly("relay_pad", 0)


static func set_open(model: Node3D, amount: float) -> void:
    model.get_node("Hatch").rotation.y = -1.96 * clampf(amount, 0., 1.)


static func set_azimuth(model: Node3D, radians: float) -> void:
    model.get_node("Receiver").rotation.y = radians


static func roll_rover(model: Node3D, travelled: float, turn: float) -> void:
    for wheel: Node3D in model.get_node("Wheels").get_children():
        wheel.rotation.x = fposmod((travelled-wheel.position.x*turn)/Models.WHEEL_RADIUS,TAU)


static func icon(kind: String, style := 0) -> Texture2D:
    var slot := IDS.find(kind)
    if slot < 0: return null
    if not _atlas: _atlas = load("res://plugins/external/moon/miniatures.png")
    var side := float(_atlas.get_width()) / COLUMNS
    var image := AtlasTexture.new()
    image.atlas = _atlas
    image.region = Rect2(Vector2(slot, posmod(style, LIVERY.size())) * side, Vector2.ONE * side)
    image.filter_clip = true
    return image
