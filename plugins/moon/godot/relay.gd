extends Node3D
## A short transfer for enclosed spaces. The pad, light and orbiting ice
## live in the room. The lens bends the scene around the actual traveller.
signal finished
const Kit := preload("res://plugins/external/moon/kit.gd")
const Motes := preload("res://plugins/external/moon/motes.gd")
const HALF := .72
var elapsed := 0.
var _stage
var _arrival: Callable
var _rate := 1.
var _pilot: Transform3D
var _camera: Transform3D
var _pad: Node3D
var _field := MeshInstance3D.new()
var _column := ShaderMaterial.new()
var _sparks := Motes.new(preload("res://plugins/external/moon/relay_dust.gdshader"),5.)
var _beam := ShaderMaterial.new()
var _screen := ColorRect.new()
var _lamp := OmniLight3D.new()


func _ready() -> void:
    hide()
    _pad = Kit.relay_pad()
    add_child(_pad)
    _lamp.light_color = Color("65dcff")
    _lamp.omni_range = 2.8
    _lamp.light_specular = .4
    add_child(_lamp)
    _field.mesh = Kit.Models.mesh(&"conduit")
    _field.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _column.shader = preload("res://plugins/external/moon/conduit.gdshader")
    _column.render_priority = 125
    _field.material_override = _column
    add_child(_field)
    _sparks.paint.render_priority = 126
    add_child(_sparks)
    _beam.shader = preload("res://plugins/external/moon/relay.gdshader")
    # Refract the finished frame, including glass and translucent sparks.
    # This also gives both rooms the same colour response inside the gate.
    _beam.set_shader_parameter("field",preload("res://plugins/external/moon/heavens.gd").noise_field())
    _screen.material = _beam
    _screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _screen.hide()
    add_child(_screen)
    _screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func warm_graphics() -> void:
    _animate(.54)
    _screen.show()
    show()


func start(app, land: Callable) -> void:
    elapsed = 0.
    _stage = app.stage
    _arrival = land
    _rate = GameConfig.number("world.animation","travel_speed",1.,.5,3.)
    _stage.stand(true)
    _stage.velocity = Vector2.ZERO
    _stage.player.set_interest()
    _stage.travel_director = self
    if app.feeds.nested: app.monitors.workspace.refresh_dock()
    _capture()
    _stage.sound.cue("pickup")
    _screen.show()
    show()
    advance(0.)


func _capture() -> void:
    _pilot = _stage.player.transform
    _camera = _stage.camera.transform
    _pad.position = _pilot.origin+Vector3.UP*.042
    _field.position = _pad.position+Vector3.UP*1.5
    _sparks.position = _pad.position
    _lamp.position = _pilot.origin+Vector3.UP*.55


func _restore() -> void:
    _stage.player.transform = _pilot
    _stage.camera.transform = _camera


func advance(delta: float) -> void:
    elapsed += minf(delta,.075)*_rate
    if _arrival.is_valid() and elapsed>=HALF:
        _restore()
        _arrival.call()
        _arrival = Callable()
        _capture()
        _stage.sound.cue("success")
    if elapsed>=2.*HALF:
        _restore()
        _stage.travel_director = null
        _stage.snap_view()
        _screen.hide()
        hide()
        _stage = null
        finished.emit()
        return

    var phase := 1.-absf(1.-elapsed/HALF)
    var glow := smoothstep(.02,.72,phase)
    var rise := smoothstep(.25,.94,phase)
    _pad.scale = Vector3.ONE*maxf(.001,smoothstep(.0,.31,phase))
    _pad.rotation.y = elapsed*1.3+rise*.6
    _lamp.light_energy = glow*(1.78+rise*2.3)
    _lamp.position.y = _pilot.origin.y+.42+rise*1.15
    _stage.player.position = _pilot.origin+Vector3.UP*(.042*glow+.44*rise)
    var eye: Camera3D = _stage.camera
    var subject := _pilot.origin+Vector3.UP*(.94+.28*rise)
    var arc := _camera.basis.rotated(Vector3.UP,.16*(elapsed/HALF-1.))
    var look := Transform3D(arc,subject+arc.z*minf(_stage.distance,5.55))
    eye.transform = _camera.interpolate_with(look,smoothstep(0.,.87,phase))
    var size := eye.get_viewport().get_visible_rect().size
    var centre := eye.unproject_position(subject)/size
    var rim := eye.unproject_position(subject+eye.basis.x*.84)/size
    _beam.set_shader_parameter("anchor",Vector3(centre.x,centre.y,absf(rim.x-centre.x)*size.aspect()))
    _animate(phase)
    _stage.light.focus(_stage.distance,false,false)
    _stage._occlusion(delta)


func _animate(phase: float) -> void:
    for paint: ShaderMaterial in [_beam,_column,_sparks.paint]:
        paint.set_shader_parameter("phase",phase)
        paint.set_shader_parameter("clock",elapsed)
