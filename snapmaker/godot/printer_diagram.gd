extends Control
## The printer and its mounted reels in the wider widget.

const U := preload("res://ui/paint.gd")
const Reading := preload("res://plugins/external/snapmaker/reading.gd")
const REEL := preload("res://plugins/external/snapmaker/spool.gdshader")
const UNKNOWN := &"plugins.nooken.snapmaker.widget_spool_unknown"
const EXTENT := Vector2(360, 432)
# Only a sliver of the windings on the right clears the front door.
const MOUNTS := [Vector2(48, 220), Vector2(58, 324), Vector2(276, 198), Vector2(278, 300)]

var reels: Array[ColorRect] = []
var _angles := PackedFloat32Array([0., 0., 0., 0.])
var _case: Texture2D
var _reading: Reading
var _signal: StringName
var _turn_seconds := 0.
var _active := -1
var _view := Transform2D.IDENTITY


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    for index in MOUNTS.size():
        var reel := ColorRect.new()
        var paint := ShaderMaterial.new()
        paint.shader = REEL
        paint.set_shader_parameter("angle", 0.)
        reel.material = paint
        reel.show_behind_parent = index >= 2
        reel.mouse_filter = Control.MOUSE_FILTER_IGNORE
        reels.append(reel)
        add_child(reel)
    resized.connect(_fit)
    visibility_changed.connect(_update_motion)
    U.watch_palette(self, _paint_reels)
    U.watch_draw(self)
    _fit()
    _update_motion()


func _fit() -> void:
    var factor := minf(size.x / EXTENT.x, size.y / EXTENT.y)
    _view = Transform2D(0., Vector2.ONE * factor, 0., (size - EXTENT * factor) * .5)
    for index in reels.size():
        var radius := factor * (47. if index >= 2 else 50.)
        var reel := reels[index]
        reel.size = Vector2(1.6, 2.4) * radius
        reel.position = _view * MOUNTS[index] - Vector2(.6, 1.2) * radius
    queue_redraw()


func show_reading(reading: Reading, status_paint: StringName) -> void:
    if not _case: _case = U.badge_texture("res://assets/badges/snapmaker_u1.svg")
    _reading = reading
    _signal = status_paint
    _active = reading.active_tool if reading.working() else -1
    _paint_reels()
    _update_motion()
    queue_redraw()


func _paint_reels() -> void:
    if not _reading: return
    var hub := U.color(&"plugins.nooken.snapmaker.widget_chamber")
    var flange := U.color(&"plugins.nooken.snapmaker.widget_spool_flange")
    var rim := U.color(&"plugins.nooken.snapmaker.widget_spool_rim")
    var active_color := U.foreground(_signal)
    for index in reels.size():
        var spool := _reading.spools[index]
        var shades := spool.colours.duplicate()
        if shades.is_empty(): shades.append(U.color(UNKNOWN))
        var paint := reels[index].material as ShaderMaterial
        paint.set_shader_parameter("bands", shades.size())
        shades.resize(4)
        paint.set_shader_parameter("filament", shades)
        paint.set_shader_parameter("empty", spool.empty)
        paint.set_shader_parameter("flange", flange)
        paint.set_shader_parameter("hub", hub)
        paint.set_shader_parameter("rim", rim)
        paint.set_shader_parameter("accent", active_color if index == _active and not spool.empty else hub)


func set_motion(reduced: bool) -> void:
    _turn_seconds = 0. if reduced else U.seconds(3.)
    _update_motion()


func _update_motion() -> void:
    set_process(is_visible_in_tree() and _turn_seconds > 0. and _active >= 0
        and _reading.state == "printing" and not _reading.spools[_active].empty)


func _process(delta: float) -> void:
    _angles[_active] = fposmod(_angles[_active] + TAU * delta / _turn_seconds, TAU)
    reels[_active].material.set_shader_parameter("angle", _angles[_active])


func _draw() -> void:
    if not _reading or not _case: return
    draw_set_transform_matrix(_view)
    draw_texture_rect(_case, Rect2(Vector2.ZERO, EXTENT), false)
    var trim := U.color(&"plugins.nooken.snapmaker.widget_trim")
    var shell := U.color(&"plugins.nooken.snapmaker.widget_shell")
    for index in reels.size():
        var colors := _reading.spools[index].colours
        var indicator := colors[0] if colors else U.color(UNKNOWN)
        var inlet := Vector2(94 + index * 36, 147 - index * 5)
        draw_circle(inlet, 8., shell if index == _active else trim, true, -1., true)
        draw_circle(inlet, 6., indicator, true, -1., true)
    draw_circle(Vector2(216, 253), 4., U.foreground(_signal), true, -1., true)
    if _reading.has_job() and _reading.preview:
        var extent := _reading.preview.get_size()
        var fit := extent * minf(103. / extent.x, 82. / extent.y)
        draw_texture_rect(_reading.preview, Rect2(Vector2(211. - fit.x * .5, 348. - fit.y), fit), false)
