extends Control
## A read-only glance at the paired printer, using the existing status poll.
const U := preload("res://ui/paint.gd")
const Reading := preload("res://plugins/external/snapmaker/reading.gd")
const Status := preload("res://plugins/external/snapmaker/status.gd")
const Diagram := preload("res://plugins/external/snapmaker/printer_diagram.gd")
const DetailGuest := preload("res://plugins/external/snapmaker/detail_guest.gd")
const SURFACE := &"plugins.nooken.snapmaker.widget_surface"
const EDGE := &"plugins.nooken.snapmaker.widget_edge"
const INK := &"plugins.nooken.snapmaker.widget_ink"
const MUTED := &"plugins.nooken.snapmaker.widget_muted"
const PRINTING := &"plugins.nooken.snapmaker.widget_progress"
const PAUSED := &"plugins.nooken.snapmaker.widget_paused"
const TROUBLE := &"plugins.nooken.snapmaker.widget_error"
const TRACK := &"plugins.nooken.snapmaker.widget_track"
const ILLUSTRATION_WIDTH := .36

var _app
var _status: Status
var _card: Button
var _body: VBoxContainer
var _summary: VBoxContainer
var _diagram := Diagram.new()
var _detail_guest := DetailGuest.new()
var _title: Label
var _job_name: Label
var _printer_name := ""
var _state: Label
var _extra: Label
var _progress: Label
var _meter: ProgressBar
var _progress_paint: StringName
var _camera: Button
var _snapshot: Reading
var _uid := ""
var _themed := false
var _show_controls := true


func attach(app, status: Status, module_path: String) -> Button:
    _app = app
    _status = status
    _card = app.ui.widgets.create_card("printer", "Printer", _open, _height_for)
    _card.name = "PrinterWidget"
    U.style_button(_card, SURFACE, INK, U.R_CARD, 0, EDGE)
    _card.add_child(self)
    mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
    U.fill(self)

    _diagram.name = "PrinterDiagram"
    add_child(_diagram)
    U.fill(_diagram)
    _diagram.anchor_right = ILLUSTRATION_WIDTH
    U.inset_x(_diagram, U.XS, U.XXS)

    _body = U.col(self, U.SNUG)
    U.fill(_body)
    _build_header()
    _summary = U.col(_body, U.SNUG, BoxContainer.ALIGNMENT_CENTER)
    U.stretch(_summary, true)
    _job_name = U.trim(U.txt(_summary, "", U.BODY, INK, U.STRONG))
    _job_name.name = "PrinterWidgetJob"
    var status_row := U.row(_summary, U.SM)
    _state = U.trim(U.txt(status_row, "", U.SMALL, MUTED, U.HEAVY))
    _state.name = "PrinterWidgetState"
    _progress = U.txt(status_row, "", U.LEAD, INK, U.HEAVY, HORIZONTAL_ALIGNMENT_RIGHT)
    _progress.name = "PrinterWidgetProgress"
    _meter = U.progress_bar(_summary, U.SNUG, 1., 0., TRACK, PRINTING)
    _meter.name = "PrinterWidgetProgressBar"
    _extra = U.trim(U.txt(_summary, "", U.CAPTION, MUTED))
    _extra.name = "PrinterWidgetDetail"
    add_child(_detail_guest)
    _detail_guest.setup(module_path)
    _detail_guest.changed.connect(_apply_guest_detail)

    _app.ui.widgets.presentation_changed.connect(_adapt)
    _app.applied_settings.connect(_motion)
    U.Config.watch(self, ["preferences.display", "profile", "ui.motion"], _motion)
    _motion()
    _status.updated.connect(_refresh)
    _adapt()
    _refresh()
    return _card


func _build_header() -> void:
    var heading := U.row(_body, U.XS)
    _title = U.trim(U.txt(heading, "", U.CAPTION, INK, U.STRONG))
    _title.name = "PrinterWidgetTitle"
    _title.resized.connect(_fit_title)
    _camera = U.round_btn(heading, "video_camera", L10n.text("View printer camera"), _open_camera, U.DENSE)
    _camera.name = "PrinterWidgetCamera"
    U.icon_width(_camera, U.ICON_MD)
    _camera.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_ENABLED
    _camera.mouse_filter = Control.MOUSE_FILTER_STOP
    _app.ui.widgets._accept_drops(_camera)


func _motion() -> void:
    var reduced: bool = U.Config.preferred(_app.db.settings, "preferences.display", "reduced_motion", false)
    _diagram.set_motion(reduced)
    if reduced and _snapshot:
        U.progress_to(_meter, _snapshot.progress, 0.)


func show_controls(show: bool) -> void:
    _show_controls = show
    _app.ui.widgets.show_card("printer", show and not _uid.is_empty())


func _refresh() -> void:
    var chosen := {}
    var priority := -1
    # Follow a running print even when a different printer was paired first.
    for record: Dictionary in _status.links.items("printer"):
        var reading: Reading = _status.readings.get(record.id, _status.empty)
        var rank := 2 if reading.state == "printing" else (1 if reading.working() else 0)
        if rank > priority:
            chosen = record
            _snapshot = reading
            priority = rank
    var previous_id := _uid
    _uid = chosen.get("id", "")
    show_controls(_show_controls)
    _app.ui.widgets.reflow()
    if _uid.is_empty(): return

    var s := _snapshot
    _printer_name = chosen.name
    _camera.accessibility_name = L10n.text("View camera on ") + chosen.name
    _camera.tooltip_text = _camera.accessibility_name
    _job_name.text = s.filename.get_file().get_basename() if s.has_job() else ""
    _state.text = s.status(_status.poll.jobs.has(_uid))
    var progress_visible := s.has_job() and s.has_progress
    var animate := previous_id == _uid and _meter.is_visible_in_tree() and progress_visible
    U.progress_to(_meter, s.progress if progress_visible else 0., .18 if animate else 0.)
    _meter.visible = progress_visible
    _progress.visible = progress_visible
    _progress.text = s.percent() if progress_visible else ""
    var detail: Variant = _detail_guest.update(s)
    _extra.text = detail if detail is String else _detail(s)
    _adapt()

    var lines := PackedStringArray([_printer_name, _state.text])
    if s.has_job() and s.filename: lines.append(s.filename)
    if progress_visible: lines.append(_progress.text + " complete")
    if s.has_job() and s.layer_caption(): lines.append(s.layer_caption())
    if s.working() and not s.has_progress: lines.append("Progress unavailable")
    lines.append_array(_spool_details(s))
    if s.error: lines.append(s.error)
    if not _status.service.auto_query: lines.append("Manual refresh in Devices")
    _card.accessibility_name = ", ".join(lines)
    lines.append("Open in Devices")
    _card.tooltip_text = "\n".join(lines)


func _apply_guest_detail(text: String) -> void:
    if _uid.is_empty(): return
    _extra.text = text
    _adapt()


func _detail(s: Reading) -> String:
    if s.has_job():
        if s.layer_caption(): return s.layer_caption()
        if s.elapsed: return s.elapsed + " elapsed"
    var bed := Reading.number(s.bed.get("temperature"), INF)
    if is_finite(bed): return "Bed %d °C" % roundi(bed)
    return ""


func _layout(width: int, compact: bool) -> Dictionary:
    var illustrated := not compact and width >= U.px(U.WIDGET_ILLUSTRATED_WIDTH)
    var wide := illustrated and width >= U.px(U.WIDGET_ILLUSTRATED_WIDTH) + U.px(U.TOOL)
    return {
        "illustrated": illustrated,
        "wide": wide,
        "camera": width >= U.px(U.NORMAL),
        "pad": U.SM if compact else U.MD,
        "gap": U.XS if compact else U.SNUG,
        "crown": U.px(U.SECTION) if illustrated else 0,
        "title": U.CAPTION,
        "job": U.LEAD if illustrated else U.SMALL,
        "status": U.CAPTION if compact else U.SMALL,
        "percentage": U.SMALL if compact else (U.HEADING if wide else U.LEAD),
        "track": U.XS if compact else U.SNUG,
        "height": U.HERO if compact else (U.TILE_LG if illustrated else U.WIDGET_HEIGHT),
    }


func _height_for(width: int, compact: bool) -> int:
    var layout := _layout(width, compact)
    var gap := U.px(layout.gap)
    var heading := ceili(U.font(U.STRONG).get_height(U.px(layout.title)))
    if layout.camera: heading = maxi(heading, U.px(U.DENSE))
    var height := heading + ceili(U.font(U.HEAVY).get_height(U.px(layout.percentage)))
    height += U.px(layout.track) + 2 * gap
    if not compact:
        height += ceili(U.font(U.STRONG).get_height(U.px(layout.job))) + gap
    if layout.wide:
        height += ceili(U.font(U.STRONG).get_height(U.px(U.CAPTION))) + gap
    return layout.crown + maxi(U.px(layout.height), height + 2 * U.px(layout.pad))


func _adapt() -> void:
    var widgets = _app.ui.widgets
    var layout := _layout(widgets.actual_width, widgets.compact)
    if _themed != widgets.game_style:
        _themed = widgets.game_style
        U.style_button(_card, U.FACE if _themed else SURFACE, U.INK if _themed else INK, U.R_CARD,
            0, U.CONTROL_OUTLINE if _themed else EDGE)
        U.font_color(_title, U.INK if _themed else INK)
        U.font_color(_job_name, U.INK if _themed else INK)
        U.font_color(_progress, U.INK if _themed else INK)
        U.font_color(_extra, U.SOFT if _themed else MUTED)
        _meter.add_theme_stylebox_override("background", U.plate(&"slider_track" if _themed else TRACK, U.R_TRACK))
    _camera.visible = layout.camera
    _job_name.visible = not widgets.compact and not _job_name.text.is_empty()
    _extra.visible = layout.wide and not _extra.text.is_empty()
    _diagram.visible = layout.illustrated
    _body.anchor_left = ILLUSTRATION_WIDTH if layout.illustrated else 0.
    U.inset_x(_body, U.SM if layout.illustrated else layout.pad, layout.pad)
    var inset := U.px(layout.pad)
    _body.offset_top = layout.crown + inset
    _body.offset_bottom = -inset
    U.separation(_body, layout.gap)
    U.separation(_summary, layout.gap)
    U.type_size(_title, layout.title)
    U.type_size(_job_name, layout.job)
    U.type_size(_state, layout.status if _job_name.visible or _progress.visible else layout.percentage)
    U.type_size(_progress, layout.percentage)
    U.min_height(_meter, layout.track)
    _fit_title()
    for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
        var plate := _card.get_theme_stylebox(state) as StyleBoxFlat
        plate.expand_margin_top = -layout.crown + (U.px(U.FOCUS) if state == "focus" else 0)
    if _snapshot:
        var ink := _state_paint()
        U.font_color(_state, ink)
        if _progress_paint != ink:
            _progress_paint = ink
            U.bind_color(_meter.get_theme_stylebox("fill"), ^"bg_color", ink, "text")
        _diagram.show_reading(_snapshot, ink)


func _spool_details(s: Reading) -> PackedStringArray:
    var active := s.active_tool if s.working() else -1
    var lines := PackedStringArray()
    if s.working() and active < 0:
        lines.append("Active spool unavailable")
    for index in s.spools.size():
        var spool := s.spools[index]
        var colors := spool.colour_codes()
        if index != active and not spool.detected and not spool.empty and not spool.material and not colors: continue
        var detail := spool.material
        if spool.empty: detail = L10n.text("No filament")
        elif spool.from_file: detail = L10n.text("Slicer ") + (detail if detail else "color")
        elif not detail and not colors: detail = L10n.text("Color unavailable")
        var caption := L10n.text("Spool %d") % (index + 1)
        if detail: caption += " · " + detail
        if colors: caption += " · " + colors
        if index == active and not spool.empty: caption += L10n.text(" · In use")
        lines.append(caption)
    return lines


func _state_paint() -> StringName:
    if _themed:
        if _snapshot.state in ["offline","not ready","error"]: return &"settings.destructive_text"
        return U.PINE
    match _snapshot.state:
        "printing", "complete", "standby": return PRINTING
        "paused": return PAUSED
        "offline", "not ready", "error": return TROUBLE
        _: return MUTED


func _fit_title() -> void:
    # Prefer the product ID when the full printer name does not fit.
    var label := _printer_name
    if label.nocasecmp_to("Snapmaker U1") == 0:
        var width := _title.get_theme_font("font").get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT,
            -1, _title.get_theme_font_size("font_size")).x
        if width > _title.size.x: label = "U1"
    _title.text = label


func _open() -> void:
    if not _uid.is_empty(): _app.open("devices", {"device": _uid})


func _open_camera() -> void:
    if not _uid.is_empty(): _app.open("printer_camera", {"device": _uid})
