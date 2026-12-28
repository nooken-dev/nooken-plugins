extends Node3D
## The real player climbs through the hatch. Only the visual pose moves,
## so an autosave during ignition retains a valid place to stand.
signal finished
const Kit := preload("res://plugins/external/moon/kit.gd")
const Engines := preload("res://plugins/external/moon/engines.gd")
const Heavens := preload("res://plugins/external/moon/heavens.gd")
const TRANSFER := 1.17
const DURATION := 2.52
const SKY_REVEAL := .78
const SKY_CLEAR := 1.56
const ORBIT_START := .92
const ORBIT_END := 1.42
const OUTBOUND_EXTENSION := .86
const RETURN_EXTENSION := 1.02
var elapsed := 0.
var _stage
var _arrival: Callable
var _ship: Node3D
var _fx
var _stars: MeshInstance3D
var _home_sky: MeshInstance3D
var _lunar_sky: MeshInstance3D
var _sky_time := 0.
var _return_heading := 0.
var _rate := 1.
var _base: Transform3D
var _pilot: Transform3D
var _lens: Transform3D
var _zoom: float
var _ignited := false
var _landed := false
var _outbound := false
var _bystanders: Array[Node3D] = []
static var _field: ImageTexture


func _ready() -> void:
    hide()
    _ship = Kit.rocket()
    add_child(_ship)
    _fx = Engines.new()
    add_child(_fx)
    _stars = backdrop()
    add_child(_stars)
    _home_sky = Heavens.firmament()
    _home_sky.hide()
    add_child(_home_sky)


func warm_graphics() -> void:
    _fx.fire(.24,0.,1.,.75)
    _stars.position = Vector3(13.,0.,0.)
    _stars.scale = Vector3.ONE*6.
    _stars.material_override.set_shader_parameter("cover",1.)
    _stars.material_override.set_shader_parameter("outbound",true)
    _stars.material_override.set_shader_parameter("crossing",.5)
    show()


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


static func backdrop() -> MeshInstance3D:
    var stars := MeshInstance3D.new()
    stars.mesh = QuadMesh.new()
    stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var paint := ShaderMaterial.new()
    paint.shader = preload("res://plugins/external/moon/transit.gdshader")
    paint.set_shader_parameter("field",noise_field())
    paint.set_shader_parameter("land",preload("res://plugins/external/moon/earth.svg"))
    paint.render_priority = -64
    stars.material_override = paint
    return stars


func start(app, land: Callable) -> void:
    elapsed = 0.
    _ignited = false
    _landed = false
    _outbound = app.locations.current() == "island"
    _stars.material_override.set_shader_parameter("outbound",_outbound)
    show()
    _stage = app.stage
    _stage.stand(true)
    _stage.velocity = Vector2.ZERO
    _stage.player.set_interest()
    _arrival = land
    _rate = GameConfig.number("world.animation","travel_speed",1.,.5,3.)
    _stage.travel_director = self
    if app.feeds.nested: app.monitors.workspace.refresh_dock()
    _setup_shot()
    if not _outbound: _carry_sky()
    _stage.sound.cue("door")
    advance(0.)


func _setup_shot() -> void:
    _pilot = _stage.player.transform
    _lens = _stage.camera.transform
    _zoom = _stage.camera.fov
    var at := _pilot.origin
    var db = _stage.db
    _find_site(at,db)
    _hide_bystanders()
    _fx.position = _base.origin


func _carry_sky() -> void:
    _lunar_sky = _stage.surface.flight_sky()
    _home_sky.global_transform = _lunar_sky.global_transform
    _sky_time = _lunar_sky.material_override.get_shader_parameter("elapsed")
    _home_sky.show()
    _lunar_sky.hide()
    # Orbit the ship toward the Earth already visible from this point on
    # the Moon. Keep the approach angle when the scene changes under clouds.
    var back := _base.basis.inverse() * -(_home_sky.global_basis * Heavens.EARTH)
    _return_heading = atan2(back.x,back.z) - .26


func _track_earth(camera: Camera3D, time: float) -> void:
    _home_sky.global_position = camera.global_position
    var into_orbit := smoothstep(.77,1.16,time)
    var aim := camera.global_basis * Vector3(-.19,-.24,-1.)
    var local := (_home_sky.global_basis.inverse() * aim).normalized()
    var earth := Heavens.EARTH.normalized().slerp(local, into_orbit * .82)
    var radius := lerpf(.092,.63,pow(into_orbit,1.9))
    var paint := _home_sky.material_override as ShaderMaterial
    paint.set_shader_parameter("approach",Vector4(earth.x,earth.y,earth.z,radius))
    paint.set_shader_parameter("elapsed",_sky_time+elapsed)


func _find_site(at: Vector3, db) -> void:
    var best := -1
    # Try a clear patch in view, then around the player's other sides.
    for angle in [0.,-.72,.72,-1.5,1.5,PI]:
        var facing := Basis(Vector3.UP, _stage.yaw+angle)
        var spot := at-facing.z*2.49
        var score := 0
        for sample: Vector2 in [Vector2.ZERO,Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
            var point := Vector2(spot.x,spot.z)+sample*.84
            if db.native.can_stand(db.area,point,.68): score += 1
        if score>best:
            best = score
            _base = Transform3D(facing,spot)
        if score==5: break
    if _stage.surface:
        _base.origin.y -= 2.49*2.49/(2.*_stage.surface.RADIUS)
    if best<4: _base.origin.y += .82


func _hide_bystanders() -> void:
    for guest: Dictionary in _stage.visitors.values():
        if guest.actor.visible and guest.actor.position.distance_to(_base.origin)<3.3:
            _bystanders.append(guest.actor)
            guest.actor.hide()
    for guest: Dictionary in _stage.interactive_characters.values():
        if guest.actor.visible and guest.actor.position.distance_to(_base.origin)<3.3:
            _bystanders.append(guest.actor)
            guest.actor.hide()


func _restore() -> void:
    for actor in _bystanders:
        if is_instance_valid(actor): actor.show()
    _bystanders.clear()
    _stage.player.transform = _pilot
    _stage.player.show()
    _stage.camera.transform = _lens
    _stage.camera.fov = _zoom


func _exit_tree() -> void:
    if is_instance_valid(_lunar_sky): _lunar_sky.show()


func advance(delta: float) -> void:
    elapsed += minf(delta,.075)*_rate
    var extra := OUTBOUND_EXTENSION if _outbound else RETURN_EXTENSION
    # Extend the space shot between launch and descent.
    var orbit_span := ORBIT_END - ORBIT_START + extra
    var time := elapsed - clampf(elapsed-ORBIT_START,0.,orbit_span)*extra/orbit_span
    var crossing := clampf(inverse_lerp(SKY_REVEAL,SKY_CLEAR+extra,elapsed),0.,1.)
    if not _ignited and time>=.57:
        _ignited = true
        _stage.sound.cue("attention_thunder")
        _stage.sound.gust((1.52+extra) / _rate)
    if _arrival.is_valid() and time>=TRANSFER:
        _home_sky.hide()
        _restore()
        _arrival.call()
        _arrival = Callable()
        _setup_shot()
    if elapsed>=DURATION+extra:
        _restore()
        _stage.travel_director = null
        _stage.snap_view()
        if is_instance_valid(_lunar_sky): _lunar_sky.show()
        _lunar_sky = null
        hide()
        _stage = null
        finished.emit()
        return
    if not _landed and time>=1.68:
        _landed = true
        _stage.sound.cue("drop")
    var leaving := time<TRANSFER
    var cover := smoothstep(SKY_REVEAL,1.02,time)*(1.-smoothstep(1.34,SKY_CLEAR,time))
    if not _outbound:
        # The leading cloud edge reaches the entire view before the island
        # loads. Open breaks in that same moving cloud bank as we descend.
        cover = smoothstep(.94,1.14,time)*(1.-smoothstep(1.27,1.62,time))
    var cruise := smoothstep(.72,1.085,time)*(1.-smoothstep(1.27,1.64,time))
    var approach := smoothstep(.30,.89,crossing)
    var bank := cruise*(1.07-.22*approach) if _outbound else cruise*(-.94+1.37*approach)
    var board := smoothstep(.13,.51,time)*(1.-smoothstep(1.78,2.16,time))
    var opening := smoothstep(.012,.19,time)*(1.-smoothstep(.43,.58,time))
    opening += smoothstep(1.63,1.79,time)*(1.-smoothstep(2.11,2.26,time))
    Kit.set_open(_ship, opening)
    var lift := maxf(0.,time-.59) if leaving else maxf(0.,1.69-time)
    var clear := maxf(0.,time-2.19)
    var height := lift*lift*42.+clear*clear*124.+16.*cruise
    if leaving: height += 1.2*(1.-smoothstep(.0,.16,time))
    var shake := .03*sin(time*111.)*smoothstep(.45,.57,time)*(1.-smoothstep(.62,.84,time))
    _ship.transform = _base.translated(Vector3(shake,height,0.))
    var glide := Vector3.ZERO
    if not _outbound:
        # Keep a continuous diagonal approach across the world swap, then
        # straighten above the landing site before the legs touch down.
        var drift := smoothstep(.76,1.16,time)*(1.-smoothstep(1.32,1.71,time))
        glide = _base.basis * Vector3(-3.55,0.,.94) * drift
        _ship.transform = _ship.transform.translated(glide).rotated_local(Vector3.BACK,.31*drift)
        _fx.position = _base.origin+glide
    if time<.15: _ship.scale = Vector3.ONE*lerpf(.03,1.,smoothstep(.0,.15,time))
    var burst := time-(.56 if leaving else 1.54)
    var power := smoothstep(.5,.63,time)*(1.-smoothstep(1.6,1.75,time)) + smoothstep(2.16,2.24,time)
    if not _outbound and not leaving:
        power *= 1. + .41*smoothstep(1.46,1.6,time)*(1.-smoothstep(1.66,1.76,time))
    _fx.fire(burst,height,power,elapsed)
    var pilot = _stage.player
    pilot.visible = board<.985
    if pilot.visible:
        var p := _pilot.origin.lerp(_base*Vector3(0.,1.,.79),board)
        p.y += .42*sin(board*PI)
        var turn := smoothstep(.0,.22,time) if leaving else smoothstep(2.04,2.31,time)
        var yaw := _base.basis.get_euler().y
        var start := _pilot.basis.get_euler().y
        pilot.transform = Transform3D(Basis(Vector3.UP,lerp_angle(start,yaw+PI,turn) if leaving else lerp_angle(yaw,start,turn)),p)
        pilot.scale = Vector3.ONE*(1.-.49*board)
        pilot.pose(2.8*sin(board*PI),"",delta)
    var camera: Camera3D = _stage.camera
    var track := smoothstep(.0,.32,time) if leaving else 1.-smoothstep(2.03,DURATION,time)
    var centre := _base.origin + Vector3.UP*(2.48 + height - 3.1*clear - 1.25*cruise)
    if _outbound: centre += _base.basis.x*(1.-2.*crossing)*.82*cruise
    else: centre += glide*.84 + _base.basis.x*.63*cruise*(1.-2.*approach)
    var arm := Vector3(.31 + .38*approach*cruise,.21-.24*cruise,1.).normalized()
    if not _outbound:
        var swivel := smoothstep(.69,1.07,time)*(1.-smoothstep(1.27,1.70,time))
        var pitch := .21 - .18 * cruise
        var heading := lerp_angle(.30,_return_heading,swivel)
        arm = Vector3(sin(heading),pitch,cos(heading)).normalized()
    var range_m := 10.3 + (6.4-2.1*approach)*cruise
    var eye := centre + _base.basis*arm*range_m
    var shot := Transform3D(Basis.looking_at(centre-eye)*Basis(Vector3.BACK,bank),eye)
    camera.transform = _lens.interpolate_with(shot,track)
    camera.fov = lerpf(_zoom,41.,track)
    if not _outbound and leaving: _track_earth(camera,time)
    _stage.light.focus(lerpf(_stage.distance,range_m,track),_stage._distance_blur and track<.98,false)
    _stars.visible = cover>0.
    if _stars.visible:
        var scale_m := 2.*(range_m+5.)*tan(deg_to_rad(camera.fov*.5))
        var pixels := camera.get_viewport().get_visible_rect().size
        _stars.transform = camera.transform.translated_local(Vector3.FORWARD*(range_m+5.))
        _stars.scale = Vector3(scale_m*pixels.x/pixels.y,scale_m,1.)*1.04
        _stars.material_override.set_shader_parameter("cover",cover)
        _stars.material_override.set_shader_parameter("progress",elapsed-TRANSFER)
        _stars.material_override.set_shader_parameter("bank",bank)
        _stars.material_override.set_shader_parameter("crossing",crossing)
    _stage._occlusion(delta)
    for guest: Dictionary in _stage.interactive_characters.values():
        if guest.actor.visible and guest.actor.position.distance_to(_base.origin)<3.3:
            _bystanders.append(guest.actor)
            guest.actor.hide()
