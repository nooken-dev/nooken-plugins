extends RefCounted
const SPACE := preload("res://plugins/external/moon/space.gdshader")
const Motes := preload("res://plugins/external/moon/motes.gd")
const DUST := preload("res://plugins/external/moon/comet_dust.gdshader")
const LAND := preload("res://plugins/external/moon/earth.svg")
const U := preload("res://ui/paint.gd")
const EARTH := Vector3(.315,.124,-1.)
const Models := preload("res://plugins/external/moon/models.gd")
static var _field: ImageTexture
static var _sequence := 0

# The view selects a patch of sky only when a pass starts. After that
# the comet belongs to the stars, even if the player turns or walks.
var _age := -.8
var _duration := 0.
var _span := 0.
var _projection := 0.
var _slope := 0.
var _side := 1.
var _tint := 0.


static func set_weather(paint: ShaderMaterial, weather, still: Variant = null) -> void:
    # The island emitter is sheltered here, but its selected mode stays live.
    paint.set_shader_parameter("weather",weather.MODES.find(weather.mode))
    paint.set_shader_parameter("still",U.reduced_motion if still==null else still)


func advance(sky: MeshInstance3D, camera: Camera3D, delta: float) -> void:
    _age += delta
    if _age < 0.: return
    var paint := sky.material_override as ShaderMaterial
    var dust: Motes = sky.get_node("CometDust")
    if _duration == 0.:
        var index := _sequence
        _sequence += 1
        _side = 1. if index%2 == 0 else -1.
        _slope = [-.21,.17,.11,-.16,.24,-.08][index%6]
        _tint = fmod(float(index)*.618034,1.)
        _duration = lerpf(6.4,8.1,_tint)
        var viewport := camera.get_viewport().get_visible_rect().size
        _span = clampf(viewport.aspect()*.55,.54,1.45)
        _projection = .5*camera.get_camera_projection().y.y
        var axes := camera.global_basis.transposed()*sky.global_basis
        paint.set_shader_parameter("comet_axes",axes)
        dust.paint.set_shader_parameter("comet_axes",axes)
        dust.paint.set_shader_parameter("track",Vector3(_side*_span,_slope,_duration))
    var t := clampf(_age/_duration,0.,1.)
    var height := .24+_slope*(t-.5)+.035*sin(PI*t)
    var heading := Vector2(_side*2.*_span,_slope+.035*PI*cos(PI*t)).normalized()
    var head := Vector2(_side*lerpf(-_span,_span,t),height)
    var glow := smoothstep(0.,.11,t)*(1.-smoothstep(.86,1.,t))
    paint.set_shader_parameter("comet",Vector4(head.x,head.y,heading.x,heading.y))
    var passage := Vector4(_projection,_age,glow,_tint)
    paint.set_shader_parameter("passage",passage)
    dust.paint.set_shader_parameter("passage",passage)
    dust.visible = glow>0.
    if t>=1.:
        _age = -lerpf(5.5,9.5,_tint)
        _duration = 0.


static func noise_field() -> ImageTexture:
    if not _field:
        # The GPU interpolates this repeatable random field. Cloud detail
        # and the star shutter are evaluated at the viewport resolution.
        var rng := RandomNumberGenerator.new()
        rng.seed = 19571004
        var bytes := PackedByteArray()
        bytes.resize(256*256*4)
        for i in 256*256: bytes.encode_u32(i*4,rng.randi())
        var noise := Image.create_from_data(256,256,false,Image.FORMAT_RGBA8,bytes)
        noise.generate_mipmaps()
        _field = ImageTexture.create_from_image(noise)
    return _field


static func material() -> ShaderMaterial:
    var sky := ShaderMaterial.new()
    sky.shader = SPACE
    sky.set_shader_parameter("strokes",preload("res://world/scenery/strokes.res"))
    sky.set_shader_parameter("land",LAND)
    sky.set_shader_parameter("field",noise_field())
    return sky


static func firmament() -> MeshInstance3D:
    var sky := MeshInstance3D.new()
    sky.name = "Firmament"
    sky.mesh = Models.mesh(&"firmament")
    sky.material_override = material()
    sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    return sky


static func build(parent: Node3D, warming := false) -> MeshInstance3D:
    var sky := firmament()
    parent.add_child(sky)
    var dust := Motes.new(DUST,106.)
    dust.name = "CometDust"
    dust.visible = warming
    sky.add_child(dust)
    return sky
