extends Node3D
## Map x and z are arc lengths at the equator and along a meridian. Keep
## the avatar at the origin of its local tangent plane and roll one common
## frame under it. Furnishings and their pick volumes are projected once.
const Kit := preload("res://plugins/external/moon/kit.gd")
const Terrain := preload("res://plugins/external/moon/terrain.gd")
const Heavens := preload("res://plugins/external/moon/heavens.gd")
const Suit := preload("res://plugins/external/moon/suit.gd")
const Dust := preload("res://plugins/external/moon/dust.gd")
const Models := preload("res://plugins/external/moon/models.gd")
const RoverTracks := preload("res://plugins/external/moon/rover_tracks.gd")
const RADIUS := 60. / PI
var dishes: Array[Node3D] = []
var _stage
var _ground: ShaderMaterial
var _build_belt: Vector2
var _sky: MeshInstance3D
var _heavens := Heavens.new()
var _time := 0.
var _still := false
var _last_focus := Vector2.INF
var _dust := Dust.new()
var _rover_dust := Dust.new(true)
var _rover_tracks := RoverTracks.new(RADIUS)
var _optics: MeshInstance3D
var _previous_lens: CameraAttributes
var _cinematic := false
var _lens_profile := Vector4.ZERO


static func axes(at: Vector2) -> Basis:
    return Basis(Vector3.FORWARD,at.x / RADIUS) * Basis(Vector3.RIGHT,at.y / RADIUS)


static func coordinates(n: Vector3) -> Vector2:
    return Vector2(atan2(n.x,n.y), atan2(n.z,Vector2(n.x,n.y).length())) * RADIUS


# Affine change of basis around a map anchor. A tabletop and all of its
# contents share one frame, so they stay rigid when carried round a curve.
static func frame(at: Vector3) -> Transform3D:
    var tilt := axes(Vector2(at.x,at.z))
    return Transform3D(tilt, tilt * Vector3(-at.x,RADIUS+Terrain.elevation(tilt.y),-at.z))


func build(stage, spec: Dictionary) -> void:
    _stage = stage
    name = "LunarGlobe"
    _build_belt = Vector2(spec.build[0],spec.build[1])
    _ground = Terrain.build(self,RADIUS,_build_belt)
    _sky = Heavens.build(self)
    if not stage.light.compatibility:
        # Keep the stock lens off the Moon. High uses a separate pass for
        # solid lunar geometry so the stars and visor stay sharp.
        _previous_lens = stage.camera.attributes
        stage.camera.attributes = null
        _optics = _focus_plane()
        _optics.hide()
        _sky.add_child(_optics)
    add_child(_dust)
    add_child(_rover_dust)
    add_child(_rover_tracks)
    Suit.equip(stage.player)
    refresh_effects()
    GameConfig.watch(self,["preferences.display","profile","world.lighting"],refresh_effects)


static func warm_graphics(samples: Node3D, spec: Dictionary) -> void:
    var terrain := Node3D.new()
    samples.add_child(terrain)
    terrain.position = Vector3(-42.,0.,0.)
    Terrain.build(terrain,RADIUS,Vector2(spec.build[0],spec.build[1]))
    var sky := Heavens.build(samples,true)
    sky.scale = Vector3.ONE*.08
    sky.position = Vector3(37.,0.,0.)
    if RenderingServer.get_current_rendering_method() != "gl_compatibility":
        samples.add_child(_focus_plane())
    var helmet := Suit.helmet()
    samples.add_child(helmet)
    helmet.position = Vector3(6.,0.,0.)
    var dust := Dust.new()
    samples.add_child(dust)
    dust.kick(Transform3D.IDENTITY,3.)
    var tracks := RoverTracks.new(RADIUS)
    samples.add_child(tracks)
    tracks.stamp(Transform3D.IDENTITY)


static func _focus_plane() -> MeshInstance3D:
    var plane := MeshInstance3D.new()
    plane.name = "LunarFocus"
    plane.mesh = QuadMesh.new()
    plane.extra_cull_margin = 2.
    plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var material := ShaderMaterial.new()
    material.shader = preload("res://plugins/external/moon/focus.gdshader")
    material.render_priority = -112
    plane.material_override = material
    return plane


func refresh_effects() -> void:
    _still = GameConfig.preferred(_stage.db.settings,"preferences.display","reduced_motion",false)
    Heavens.set_weather(_sky.material_override,_stage.weather,_still)
    _dust.visible = not _still
    _rover_dust.visible = not _still
    if _still:
        _sky.material_override.set_shader_parameter("passage",Vector4.ZERO)
        _sky.get_node("CometDust").hide()


func focus_lens(light) -> void:
    if _cinematic != light.cinematic: relight()
    if not _optics: return
    var lens: CameraAttributesPractical = light.lens
    var active: bool = light.quality == 2 and lens.dof_blur_far_enabled and not _stage.travel_director
    if _optics.visible != active: _optics.visible = active
    if not active: return
    # At the default walking distance the lunar horizon is just five
    # metres past the player. Start the ramp inside that short interval.
    var distance: float = _stage.distance
    var band := 1.85+.058*distance
    var ramp := maxf(.1,lens.dof_blur_far_transition*.65)
    var radius := minf(6.,lens.dof_blur_amount*57.)
    var profile := Vector4(distance,band,ramp,radius)
    if profile.is_equal_approx(_lens_profile): return
    _lens_profile = profile
    _optics.material_override.set_shader_parameter("lens",profile)


func footfall(speed: float) -> void:
    if _still or _stage.editing or speed < .1: return
    _dust.kick(_ground_frame(_stage.db.player,_stage.db.heading),speed)


static func _ground_frame(at: Vector2, yaw: float) -> Transform3D:
    var base := axes(at)
    return Transform3D(base*Basis(Vector3.UP,yaw),base.y*(RADIUS+Terrain.elevation(base.y)))


static func _wheel_contact(frame_on_ground: Transform3D, side: float) -> Transform3D:
    var offset := Vector3(side*Models.WHEEL_HALF_TRACK,0.,-Models.WHEEL_AXLE_SPACING)
    var normal := (frame_on_ground*offset).normalized()
    var surface_rotation := Basis(Quaternion(frame_on_ground.basis.y,normal))
    return Transform3D(surface_rotation*frame_on_ground.basis,normal*(RADIUS+Terrain.elevation(normal)))


func rover_treads(at: Vector2, yaw: float) -> void:
    var base := _ground_frame(at,yaw)
    for side in [-1.,1.]:
        _rover_tracks.stamp(_wheel_contact(base,side))


func rover_spray(at: Vector2, yaw: float, speed: float) -> void:
    if _still: return
    var base := _ground_frame(at,yaw)
    for side in [-1.,1.]: _rover_dust.kick(_wheel_contact(base,side),speed,side)


func fit_ground_prop(model: Node3D, kind: String, pose: Transform3D) -> void:
    if kind != "moon_rover": return
    var base := _ground_frame(Vector2(pose.origin.x,pose.origin.z),pose.basis.get_euler().y)
    var local := base.affine_inverse()
    var wheels := model.get_node("Wheels").get_children()
    var heights := PackedFloat32Array()
    var sum := 0.
    var slopes := Vector2.ZERO
    var moments := Vector2.ZERO
    for wheel: Node3D in wheels:
        var offset := Vector2(wheel.position.x,wheel.position.z)
        var normal := (base*Vector3(offset.x,0.,offset.y)).normalized()
        var height := (local*(normal*(RADIUS+Terrain.wheel_height(normal,RADIUS)))).y
        heights.append(height)
        sum += height
        slopes += offset*height
        moments += offset*offset
    # Fit the chassis to the wheel contacts. A tall rock under one tire can
    # lift the body once that wheel has used its suspension travel.
    const SUSPENSION := .24
    var grade := slopes/moments
    var tilt := Basis(Quaternion(Vector3.UP,Vector3(-grade.x,1.,-grade.y).normalized()))
    var lift := sum/wheels.size()
    for i in wheels.size():
        var wheel: Node3D = wheels[i]
        var arm := (tilt*Vector3(wheel.position.x,0.,wheel.position.z)).y
        lift = maxf(lift,heights[i]-arm-SUSPENSION)
    for i in wheels.size():
        var wheel: Node3D = wheels[i]
        var arm := (tilt*Vector3(wheel.position.x,0.,wheel.position.z)).y
        wheel.position.y = Models.WHEEL_HUB_HEIGHT+clampf((heights[i]-arm-lift)/tilt.y.y,-SUSPENSION,SUSPENSION)
    model.transform = base*Transform3D(tilt,Vector3.UP*(lift+pose.origin.y))


func _offroad_rover_distance(id: String, from: Vector2) -> float:
    var data: Dictionary = _stage.boxes.get(id,{})
    if data.get("kind") != "moon_rover" or data.packed: return INF
    var item: Dictionary = _stage.db.objects[id]
    var at := Vector2(item.x,item.z)
    if absf(at.x) <= _build_belt.x and absf(at.y) <= _build_belt.y: return INF
    if axes(at).y.dot(axes(from).y) < .985: return INF
    var half := Vector2(data.box.size.x,data.box.size.z)*.5
    var offset := bearing(at,from).rotated(item.yaw)
    return offset.distance_to(offset.clamp(-half,half))


func nearby_prop(from: Vector2) -> String:
    var nearest := ""
    var reach := 1.
    for id: String in _stage.boxes:
        var distance := _offroad_rover_distance(id,from)
        if distance < reach:
            reach = distance
            nearest = id
    return nearest


func rover_in_reach(id: String, from: Vector2) -> bool:
    return _offroad_rover_distance(id,from) < 1.


func _exit_tree() -> void:
    if _previous_lens and is_instance_valid(_stage.camera):
        _stage.camera.attributes = _previous_lens
    if is_instance_valid(_stage.player): _stage.player.detach_accessory(&"LunarHelmet")


func relight() -> void:
    var light = _stage.light
    light.lamps.visible = false
    light.env.fog_density = 0.
    _cinematic = light.cinematic
    # Preserve a cool night side under the low sun. Cinematic changes
    # the lighting even with depth of field switched off.
    light.env.ambient_light_color = Color("9aaeff" if _cinematic else "afbeff")
    light.env.ambient_light_energy = .41 if _cinematic else .53
    light.env.tonemap_exposure = 1.02 if _cinematic else .96
    light.daylight.light_energy = 1.88 if _cinematic else 1.63
    light.daylight.light_color = Color("ffdfbf" if _cinematic else "fff1dd")
    light.daylight.rotation_degrees = Vector3(-26. if _cinematic else -35.,-43.,0.)
    light.bounce.light_color = Color("81caff" if _cinematic else "90cfff")
    light.bounce.light_energy = .76 if _cinematic else .42


func reset_view() -> void:
    _stage.pitch = 14.
    _stage.zoom = _stage.clamp_zoom(11.)

func flight_sky() -> MeshInstance3D:
    return _sky


func grid(active: bool, spacing: float) -> void:
    _ground.set_shader_parameter("spacing",spacing if active else 0.)


func _process(delta: float) -> void:
    if _stage.travel_director:
        _sky.global_position = _stage.camera.global_position
        if _optics: _optics.hide()
    if _still: return
    if not _stage.travel_director:
        _heavens.advance(_sky,_stage.camera,delta)
    _time += delta
    _sky.material_override.set_shader_parameter("elapsed", _time)
    for i in range(dishes.size()-1,-1,-1):
        if not is_instance_valid(dishes[i]): dishes.remove_at(i)
        else: Kit.set_azimuth(dishes[i], .48 * sin(_time * .37 + i))


func focus() -> void:
    var p: Vector2 = _stage.ride.at if _stage.ride else _stage.db.player
    if p != _last_focus:
        var tilt := axes(p)
        transform = Transform3D(tilt.transposed(),Vector3(p.x,-RADIUS-Terrain.elevation(tilt.y),p.y))
        _stage.table.transform = transform
        _stage.ground.transform = transform
        _stage.footpath.transform = transform
        _last_focus = p
    var camera: Camera3D = _stage.camera
    if _stage.editing or _stage.free_cam or _stage.screen_view:
        camera.transform = transform * frame(_stage.look) * camera.transform
    _sky.global_position = camera.global_position


static func bearing(at: Vector2, to: Vector2) -> Vector2:
    var local := axes(at).transposed()*axes(to).y
    var tangent := Vector2(local.x,local.z)
    return tangent.normalized()*(RADIUS*atan2(tangent.length(),local.y))


# A point just across a seam can be many map metres away. Take the short
# arc only when clear. Occupied routes still go through the native planner.
func clear_crossing(at: Vector2, to: Vector2) -> bool:
    if absf(at.x-to.x)<PI*RADIUS and maxf(absf(at.y),absf(to.y))<14.: return false
    var start := axes(at).y
    var end := axes(to).y
    var steps := ceili(start.angle_to(end)*RADIUS/.15)
    var db = _stage.db
    for i in range(1,steps):
        var p := coordinates(start.slerp(end,float(i)/steps))
        if absf(p.y)<15. and not db.native.can_stand(db.area,p,_stage.RADIUS): return false
    return true


static func step_frame(at: Vector2, step: Vector2) -> Basis:
    if step.is_zero_approx(): return axes(at)
    var axis := Vector3(step.y,0.,-step.x).normalized()
    return axes(at) * Basis(axis,step.length()/RADIUS)


static func transported_turn(moved: Basis, to: Vector2) -> float:
    var after := axes(to)
    return atan2(moved.z.dot(after.x),moved.z.dot(after.z))


# Parallel transport keeps the view continuous at the seam and both poles.
func advance(at: Vector2, step: Vector2, radius: float) -> Vector2:
    var moved := step_frame(at,step)
    var to := coordinates(moved.y)
    var db = _stage.db
    if absf(to.y)<15. and absf(to.x-at.x)<1.:
        to = db.native.walk(db.area,at,to-at,radius)
    elif not db.native.can_stand(db.area,to,radius):
        return at
    var turn := transported_turn(moved,to)
    _stage.orbit += turn
    _stage.yaw += turn
    db.heading += turn
    _stage.velocity = _stage.velocity.rotated(-turn)
    if absf(to.x-at.x)>1. or absf(turn)>.1:
        var offset: Vector3 = _stage.look-Vector3(at.x,0.,at.y)
        _stage.look = Vector3(to.x,0.,to.y)+offset.rotated(Vector3.UP,turn)
    return to


static func ground_distance(eye: Vector3, ray: Vector3, height := 0.) -> float:
    var along := -eye.dot(ray)
    var r := RADIUS + height
    var h := along*along + r*r - eye.length_squared()
    if h < 0. or along < 0.: return INF
    var distance := along - sqrt(h)
    for i in 3:
        var extra := Terrain.elevation((eye + ray*distance).normalized())
        if extra == 0.: break
        distance = along - sqrt(h + extra*(2.*r+extra))
    return distance


func point(eye: Vector3, ray: Vector3, height: float) -> Variant:
    var local := transform.affine_inverse()
    eye = local*eye
    ray = local.basis*ray
    var d := ground_distance(eye,ray,height)
    if not is_finite(d): return null
    var at := coordinates(eye+ray*d)
    return Vector3(at.x,height,at.y)
