extends MultiMeshInstance3D
## Tread impressions share one draw and remain in the globe's frame.
const Models := preload("res://plugins/external/moon/models.gd")
const SPACING := .24
const LIFETIME := 24.
const CAPACITY := 2048
var _next := 0
var _time := 0.
var _live_until := 0.


func _init(radius: float) -> void:
    name = "RoverTracks"
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_custom_data = true
    batch.mesh = Models.mesh(&"tread")
    batch.instance_count = CAPACITY
    batch.visible_instance_count = 0
    var extent := Vector3.ONE*(radius+1.)
    batch.custom_aabb = AABB(-extent,extent*2.)
    multimesh = batch
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var paint := ShaderMaterial.new()
    paint.shader = preload("res://plugins/external/moon/rover_tracks.gdshader")
    paint.set_shader_parameter("lifetime",LIFETIME)
    paint.set_shader_parameter("radius",radius)
    paint.render_priority = -1
    material_override = paint


func _ready() -> void:
    set_process(false)


func stamp(contact: Transform3D) -> void:
    # Only the highlands need conforming treads. Include the tyre's full
    # extent in the test and pack its local rotation in the three free lanes.
    var axis := Vector3.ZERO
    if absf(contact.basis.y.z) > .675:
        var q := contact.basis.get_rotation_quaternion()
        if q.w < 0.: q = -q
        axis = Vector3(q.x,q.y,q.z)/(1.+q.w)
    else:
        contact.origin += contact.basis.y*.012
    multimesh.set_instance_transform(_next,contact)
    multimesh.set_instance_custom_data(_next,Color(_time,axis.x,axis.y,axis.z))
    multimesh.visible_instance_count = maxi(multimesh.visible_instance_count,_next+1)
    _next = (_next+1)%CAPACITY
    _live_until = _time+LIFETIME
    set_process(true)


func _process(delta: float) -> void:
    _time += delta
    material_override.set_shader_parameter("elapsed",_time)
    if _time >= _live_until:
        multimesh.visible_instance_count = 0
        _next = 0
        set_process(false)
