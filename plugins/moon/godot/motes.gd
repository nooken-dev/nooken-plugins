extends MultiMeshInstance3D
## One immutable set of seeds shared by the two effects and their warm-up
## draws. The shaders evaluate each particle at the animation's own time.
const COUNT := 768
static var _points: MultiMesh
var paint := ShaderMaterial.new()


func _init(shader: Shader, extent: float) -> void:
    if not _points:
        var rng := RandomNumberGenerator.new()
        rng.seed = 7253
        _points = MultiMesh.new()
        _points.transform_format = MultiMesh.TRANSFORM_3D
        _points.use_custom_data = true
        _points.mesh = QuadMesh.new()
        _points.instance_count = COUNT
        for i in COUNT:
            _points.set_instance_transform(i,Transform3D.IDENTITY)
            _points.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
    multimesh = _points
    custom_aabb = AABB(-Vector3.ONE*extent,Vector3.ONE*extent*2.)
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    gi_mode = GeometryInstance3D.GI_MODE_DISABLED
    paint.shader = shader
    material_override = paint
