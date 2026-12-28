extends MultiMeshInstance3D
## Ballistic grains stay over their launch point while the globe rolls.
const GRAINS := 13
var _bursts: int
var _wheel_dust: bool
var _next := 0
var _time := 0.
var _live_until := 0.


func _init(wheel_dust := false) -> void:
    _wheel_dust = wheel_dust
    _bursts = 48 if wheel_dust else 6
    name = "RoverDust" if wheel_dust else "Footprints"
    var batch := MultiMesh.new()
    batch.transform_format = MultiMesh.TRANSFORM_3D
    batch.use_custom_data = true
    batch.mesh = QuadMesh.new()
    batch.instance_count = _bursts * GRAINS
    batch.visible_instance_count = 0
    multimesh = batch
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var powder := ShaderMaterial.new()
    powder.shader = preload("res://plugins/external/moon/dust.gdshader")
    if wheel_dust: powder.set_shader_parameter("dust_tint",Vector3(.55,.62,.76))
    material_override = powder


func _ready() -> void:
    set_process(false)


func kick(frame: Transform3D, speed: float, side := 0.) -> void:
    if side == 0.: side = 1. if _next%2 else -1.
    var strength := clampf(.44 + speed*.105,.5,1.1)
    for i in GRAINS:
        var id := _next*GRAINS+i
        var seed := fmod(id*.61803399,1.)
        var at := Vector3(side*.16,.04,.075)
        var velocity := Vector3(side*.23+sin(id*2.4)*.53,.52+seed*.74,-.46+cos(id*2.4)*.5)*strength
        var mist := i<5
        if mist: velocity *= .83
        var size := (.68+.51*seed if mist else .018+.033*seed)*strength
        var life := 1.05+seed*.33 if mist else .48+seed*.51
        if _wheel_dust:
            at = Vector3(side*.1,.04,-.15)
            velocity.x += side*.24
            velocity.y *= .78
            velocity.z -= clampf(speed*.28,.25,2.5)
            size *= 1.36 if mist else .68
        multimesh.set_instance_transform(id,Transform3D(Basis(frame.basis*velocity,frame.basis.y,frame.basis.z),frame*at))
        multimesh.set_instance_custom_data(id,Color(_time,life,size,seed))
    multimesh.visible_instance_count = maxi(multimesh.visible_instance_count,(_next+1)*GRAINS)
    _next = (_next+1)%_bursts
    _live_until = _time+1.4
    set_process(true)


func _process(delta: float) -> void:
    _time += delta
    material_override.set_shader_parameter("elapsed",_time)
    if _time > _live_until:
        multimesh.visible_instance_count = 0
        _next = 0
        set_process(false)
