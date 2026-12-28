extends RefCounted
## Artist-painted terrain and a single instanced field of basalt fragments.
const Models := preload("res://plugins/external/moon/models.gd")
const SURFACE := preload("res://plugins/external/moon/regolith.gdshader")
const ROCK_CELL := 2.
static var _stones: MultiMesh
static var _rock_cells: Dictionary[Vector3i, Array] = {}


# Reference survey for the Blender relief, wheel travel and scattered rocks.
# The construction belt stays level, where the planner measures in metres.
static func elevation(n: Vector3) -> float:
    if absf(n.z) <= .69: return 0.
    var h := smoothstep(.69,.85,absf(n.z)) * (.52 + .22*sin(19.*n.x)*cos(26.*n.y) + .12*sin(41.*(n.x+n.y)))
    return h*h*1.58


static func wheel_height(normal: Vector3, radius: float) -> float:
    var altitude := elevation(normal)
    var ground := normal*(radius+altitude)
    var cell := Vector3i((normal*radius/ROCK_CELL).floor())
    var lift := 0.
    # The basalt mesh fits inside a unit sphere in each rock's local frame.
    # Trace outward from the soil to find its exposed top at this wheel.
    for inverse: Transform3D in _rock_cells.get(cell,[]):
        var start := inverse*ground
        var ray := inverse.basis*normal
        var length := ray.length_squared()
        var along := start.dot(ray)
        var discriminant := along*along-length*(start.length_squared()-1.)
        if discriminant >= 0.: lift = maxf(lift,(sqrt(discriminant)-along)/length)
    return altitude+lift


static func build(parent: Node3D, radius: float, belt: Vector2) -> ShaderMaterial:
    var soil := MeshInstance3D.new()
    soil.name = "Regolith"
    soil.mesh = Models.mesh(&"regolith")
    var dust := ShaderMaterial.new()
    dust.shader = SURFACE
    dust.set_shader_parameter("strokes", preload("res://world/scenery/strokes.res"))
    dust.set_shader_parameter("radius",radius)
    dust.set_shader_parameter("build_limit",belt)
    soil.material_override = dust
    soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(soil)
    if not _stones: _stones = _scatter(radius)
    var rocks := MultiMeshInstance3D.new()
    rocks.name = "Basalt"
    rocks.multimesh = _stones
    parent.add_child(rocks)
    return dust


static func _scatter(radius: float) -> MultiMesh:
    var rng := RandomNumberGenerator.new()
    rng.seed = 19690720
    var field := MultiMesh.new()
    field.transform_format = MultiMesh.TRANSFORM_3D
    field.use_colors = true
    var stone := Models.mesh(&"basalt")
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.roughness = .96
    stone.surface_set_material(0, mat)
    field.mesh = stone
    field.instance_count = 1750
    var n := Vector3.UP
    for i in field.instance_count:
        if i%5 == 0: n = Vector3(rng.randfn(),rng.randfn(),rng.randfn()).normalized()
        var normal := (n+Vector3(rng.randfn(),rng.randfn(),rng.randfn())*.035).normalized()
        var angle := Basis(Quaternion(Vector3.UP,normal)) * Basis(Vector3.UP,rng.randf()*TAU)
        var size := rng.randf_range(.032,.135)
        if i%5 == 0: size *= 1.8
        if absf(normal.z) > .72: size *= 4.6
        if normal.y > .89: size *= .55
        var shape := Vector3(1.,rng.randf_range(.45,.84),rng.randf_range(.53,.98))*size
        angle = angle * Basis.from_scale(shape)
        var pose := Transform3D(angle,normal*(radius+elevation(normal)-.12*size))
        field.set_instance_transform(i,pose)
        field.set_instance_color(i,Color("56575a").lerp(Color("b7b8bb"),rng.randf()))
        _index_rock(normal*radius,size,pose.affine_inverse())
    return field


static func _index_rock(center: Vector3, radius: float, inverse: Transform3D) -> void:
    var extent := Vector3.ONE*radius
    var lo := Vector3i(((center-extent)/ROCK_CELL).floor())
    var hi := Vector3i(((center+extent)/ROCK_CELL).floor())
    for x in range(lo.x,hi.x+1):
        for y in range(lo.y,hi.y+1):
            for z in range(lo.z,hi.z+1):
                _rock_cells.get_or_add(Vector3i(x,y,z),[]).append(inverse)
