extends Node
## Builds bounded meshes for model file props placed on the island.
const GROUP := "island_model_displays"
const MAX_FACES := 1200
const CLEARANCE := Vector3(0.488, 0.362, 0.316)
const MESH_FORMATS := ["stl", "obj", "3mf"]
const GLAZES = ["Lagoon", "Papaya", "Marigold", "Periwinkle", "Orchid", "Porcelain"]
const U := preload("res://ui/paint.gd")
const Colors := preload("res://plugins/external/snapmaker/colors.gd")
const BED_MODEL := preload("res://plugins/external/snapmaker/print_bed.glb")

static var listener: WeakRef
static var cache: Dictionary = {}
static var finishes: Dictionary = {}
static var bed: Mesh
static var bed_finish: ShaderMaterial
var _app
var _reading := ""
var _job := 0
var _queued := {}
var _unavailable := {}

func start(app) -> void:
    _app = app
    listener = weakref(self)
    # The first room is placed before the optional extensions start.
    for node in get_tree().get_nodes_in_group(GROUP):
        var asset: String = node.get_meta("model_asset", "")
        if asset and node.get_meta("model_extension", "") in MESH_FORMATS:
            _load_display(_app.db, node, asset)

func stop() -> void:
    listener = null
    if _job: _app.service.cancel(_job)
    _app = null
    for node in get_tree().get_nodes_in_group(GROUP):
        for child: String in ["Sculpture", "PrintBed"]:
            var display: Node = node.get_node_or_null(child)
            if display: display.free()
        var craft: Node3D = node.get_node_or_null("Craft")
        if craft: craft.show()

static func glaze_role(paint: int) -> StringName:
    return StringName(Colors.GROUP + "glaze_" + GLAZES[paint].to_lower())

static func apply(db, node: Node3D, item: Dictionary) -> void:
    var asset: String = item.get("asset", "")
    if asset.length() != 32 or not asset.is_valid_hex_number():
        return
    var extension: String = item.get("filename", "").get_extension().to_lower()
    node.set_meta("model_asset", asset)
    node.set_meta("model_extension", extension)
    if not node.is_in_group(GROUP):
        node.add_to_group(GROUP)
    if listener and extension in MESH_FORMATS:
        _load_display(db, node, asset)

static func _load_display(db, node: Node3D, asset: String) -> void:
    var mesh := _cached(db, asset)
    if mesh:
        _mount(node, mesh, pose(db, asset))
    elif listener and listener.get_ref():
        listener.get_ref()._request(asset)

func _request(asset: String) -> void:
    if _reading == asset or _unavailable.has(asset): return
    _queued[asset] = true
    _read_next.call_deferred()

func _read_next() -> void:
    if not _app or _reading or _queued.is_empty(): return
    _reading = _queued.keys().front()
    _queued.erase(_reading)
    _job = _app.service.request("model_miniature", {"asset":_reading}, _loaded)

func _loaded(result: Dictionary) -> void:
    _job = 0
    if not _app: return
    if result.get("miniature", false):
        refresh(get_tree(), _app.db, _reading)
    else:
        _unavailable[_reading] = true
    _reading = ""
    _read_next()

static func refresh(tree: SceneTree, db, asset: String) -> void:
    var mesh := _cached(db, asset)
    if not mesh:
        return
    var look := pose(db, asset)
    for node in tree.get_nodes_in_group(GROUP):
        if node.get_meta("model_asset", "") == asset:
            _mount(node, mesh, look)

static func pose(db, asset: String) -> Dictionary:
    var saved = db.settings.get("model_looks")
    if not saved is Dictionary or not saved.get(asset) is Dictionary:
        return {}
    var look: Dictionary = saved[asset]
    var angle := float(look.get("yaw", 0.0))
    return {"yaw": angle if is_finite(angle) else 0.0, "y": bool(look.get("y", false)),
        "paint": clampi(int(look.get("paint", 0)), 0, GLAZES.size() - 1)}

static func _cached(db, asset: String) -> ArrayMesh:
    var path: String = db.root.path_join("Preview/Models").path_join(asset + ".mini")
    if cache.has(path):
        return cache[path]
    if not FileAccess.file_exists(path):
        return null
    var file := FileAccess.open(path, FileAccess.READ)
    if not file:
        return null
    var total := file.get_length() - 4
    if total < 72 or total > MAX_FACES * 72 or total % 72 or file.get_buffer(4) != "PBM1".to_ascii_buffer():
        return null
    var points := vectors(file, total / 2, false)
    var normals := vectors(file, total / 2, true)
    if points.is_empty() or normals.is_empty():
        return null
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_NORMAL] = normals
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    if cache.size() >= 64:
        cache.erase(cache.keys().front())
    cache[path] = mesh
    return mesh

static func vectors(file: FileAccess, length: int, normal: bool) -> PackedVector3Array:
    var numbers := file.get_buffer(length).to_float32_array()
    if numbers.size() * 4 != length:
        return PackedVector3Array()
    var points := PackedVector3Array()
    points.resize(length / 12)
    for i in points.size():
        var j := i * 3
        var p := Vector3(numbers[j], numbers[j + 1], numbers[j + 2])
        if not p.is_finite() or p.length_squared() > 3.001 or (normal and not p.is_normalized()):
            return PackedVector3Array()
        points[i] = p
    return points

static func _mount(node: Node3D, mesh: ArrayMesh, look: Dictionary) -> void:
    var sculpture := node.get_node_or_null("Sculpture") as MeshInstance3D
    if not sculpture:
        var boat := node.get_node_or_null("Craft") as MeshInstance3D
        if not boat:
            return
        boat.visible = false
        if not bed:
            # The shared plate sits at 64 mm with 1 mm of clearance below the print.
            var model := BED_MODEL.instantiate()
            bed = (model.get_node(^"PrintBed") as MeshInstance3D).mesh
            model.free()
            bed_finish = ShaderMaterial.new()
            bed_finish.shader = preload("res://plugins/external/snapmaker/bed.gdshader")
        var platform := MeshInstance3D.new()
        platform.name = "PrintBed"
        platform.mesh = bed
        platform.material_override = bed_finish
        platform.transparency = boat.transparency
        node.add_child(platform)
        sculpture = MeshInstance3D.new()
        sculpture.name = "Sculpture"
        sculpture.transparency = boat.transparency
        sculpture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
        node.add_child(sculpture)
    var paint: int = look.get("paint", 0)
    if not finishes.has(paint):
        var glaze := ShaderMaterial.new()
        glaze.shader = preload("res://plugins/external/snapmaker/finish.gdshader")
        U.bind_color(glaze,^"shader_parameter/pigment",glaze_role(paint))
        glaze.set_shader_parameter("rounded", true)
        finishes[paint] = glaze
    sculpture.mesh = mesh
    sculpture.material_override = finishes[paint]
    var basis := Basis(Vector3.UP, look.get("yaw", 0.0))
    if look.get("y", false):
        basis *= Basis(Vector3.RIGHT, PI * 0.5)
    var bounds := Transform3D(basis, Vector3.ZERO) * mesh.get_aabb()
    var fit := CLEARANCE / bounds.size.max(Vector3.ONE * 0.0001)
    var k: float = fit[fit.min_axis_index()]
    var center := bounds.get_center()
    sculpture.transform = Transform3D(basis.scaled(Vector3.ONE * k),
        Vector3(-k * center.x, 0.065 - k * bounds.position.y, -k * center.z))
