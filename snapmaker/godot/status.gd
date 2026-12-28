extends Node
## Shared live snapshot for the printer dashboard, HUD and island prop.
signal updated

const U = preload("res://ui/paint.gd")
const Colors = preload("res://plugins/external/snapmaker/colors.gd")
const Reading = preload("res://plugins/external/snapmaker/reading.gd")
const Instrument = preload("res://plugins/external/snapmaker/instrument.gd")
const Poll = preload("res://plugins/external/snapmaker/poll.gd")
const Camera = preload("res://plugins/external/snapmaker/camera.gd")
const Layout = preload("res://ui/menu_layout.gd")

var app
var db
var ui
var directory
var links
var service
var poll := Poll.new()
var clock := Timer.new()
var readings: Dictionary[String, Reading] = {}
var empty := Reading.new()
var selected := ""
var live: VBoxContainer
var scroll: ScrollContainer
var _live_progress: ProgressBar
var update_button: Button
var refresh_note: Label

func source() -> Dictionary:
    return {"group": "printers", "type": "moonraker", "address_field": "host",
        "address_error": L10n.text("Use a private IPv4 address and optional port."),
        "validate": Poll.printer_host, "title": "3D printers", "pair": L10n.text("Pair printer"),
        "submit": "Pair", "label": "printer", "link_title": L10n.text("Link a printer"),
        "subtitle": L10n.text("Moonraker  ·  Read only"), "edit": L10n.text("Edit printer"),
        "unlinked_title": L10n.text("No printer linked"), "unlinked_note": L10n.text("Choose a saved printer to see its print progress and camera here."),
        "empty_note": L10n.text("Pair your Snapmaker U1 to see print progress, temperatures, and the camera."),
        "picker": L10n.text("Saved printer"), "link": L10n.text("Link printer"),
        "form_note": L10n.text("Nooken connects to the local IPv4 address and port you save here. The default port is 7125."),
        "example_name": L10n.text("Workshop printer"), "address_label": L10n.text("Printer address"),
        "example_address": "Local IPv4 or IPv4:port", "address_length": 32,
        "palette": Colors.GROUP}

func start(controller) -> void:
    app = controller
    db = app.db
    ui = app.ui
    service = app.service
    directory = app.modules.devices
    links = directory.links
    poll.setup(links, service)
    poll.received.connect(_received)
    directory.register_provider("printer", self)
    # Older saves stored a slicer index on the starter printer.
    for item: Dictionary in db.objects.values():
        if item.kind != "printer" or not item.has("printer") or db.devices.bindings.has(item.id): continue
        var index := int(item.printer)
        db.devices.bindings[item.id] = db.devices.printers[index].id if index >= 0 and index < db.devices.printers.size() else ""
    links.changed.connect(_forget_old)
    U.watch_palette(self,_refresh_palette)
    add_child(clock)
    clock.ignore_time_scale = true
    clock.timeout.connect(_auto_query)
    clock.start(0.25)
    _auto_query()

func stop(redraw: bool) -> void:
    clock.stop()
    poll.stop()
    links.changed.disconnect(_forget_old)
    for id: String in app.stage.nodes:
        if links.prop_kind(id) == "printer":
            Instrument.reset(app.stage.nodes[id])
    directory.unregister_provider("printer",redraw)

func _forget_old() -> void:
    for uid: String in readings.keys():
        if not poll.readings.has(uid): readings.erase(uid)
    updated.emit()

func _refresh_palette() -> void:
    for id: String in app.stage.nodes:
        var node: Node3D = app.stage.nodes[id]
        if links.prop_kind(id) != "printer" or not node.has_meta("snapshot"): continue
        var reading: Reading = node.get_meta("snapshot")
        if reading != empty: Instrument.printer(node, reading, false)

func _auto_query() -> void:
    if service.auto_query: poll.query_all()

func _reading(uid: String) -> Reading:
    return readings.get(uid, empty)

func _received(uid: String, data: Dictionary) -> void:
    var current := Reading.new(data, Time.get_time_string_from_system())
    readings[uid] = current
    updated.emit()
    directory.provider_updated(uid)
    if app.mode in ["devices", "device_detail"] and directory.selected == uid: _render_live()
    elif app.mode == "device_preview" and app.args.get("device") == uid:
        if not current.preview or current.image_path != app.args.get("image"): app.back()

func update_prop(node: Node3D, uid: String, animate: bool) -> void:
    var reading := _reading(uid)
    if node.has_meta("snapshot") and node.get_meta("snapshot") == reading: return
    if reading != empty:
        Instrument.printer(node,reading,animate)
        node.set_meta("snapshot",reading)
    else:
        Instrument.reset(node)

func summary(record: Dictionary) -> Array:
    var snapshot := _reading(record.id)
    var busy := poll.jobs.has(record.id)
    return [snapshot.status(busy) + ("  ·  " + snapshot.percent() if snapshot.working() else ""),
        U.CORAL if snapshot.error else Colors.PINE]

func header(parent: Control, uid: String) -> void:
    selected = uid
    var camera_button := U.button(parent, L10n.text("Camera"), app.open.bind("printer_camera", {"device": uid}),
        U.FACE, U.INK, "video_camera", U.TOOL)
    camera_button.accessibility_name = L10n.text("View printer camera")
    update_button = U.button(parent, L10n.text("Refresh"), _user_refresh, U.FACE, U.INK, "reload", U.TOOL)
    U.min_width(update_button, U.NORMAL)

func draw(parent: Control, _record: Dictionary) -> void:
    live = parent
    scroll = parent.find_parent("DeviceReadout") as ScrollContainer
    _render_live()

func draw_device_settings(page, parent: Control) -> void:
    var widgets = app.ui.widgets
    var change := func():
        widgets.set_hidden_card("printer", not widgets.hidden_ids.has("printer"))
        return not widgets.hidden_ids.has("printer")
    var card: VBoxContainer = page.section(parent, L10n.text("Island HUD"))
    page.preference(card, L10n.text("Show printer widget"), L10n.text("Show your current print and filament on the HUD."),
        not widgets.hidden_ids.has("printer"), change, U.Config.prefers_file("preferences.hud_widgets", "hidden")).name = "ShowPrinter"

func address_saved(uid: String) -> void:
    poll.query(uid)

func ambience(point: Vector3, right: Vector3) -> Vector3:
    var gain := Vector3.ZERO
    var hearing := U.Config.vector2("audio.spatial","printer_range_m",Vector2(1.55,6.)).clamp(Vector2.ZERO,Vector2(10,10))
    hearing = Vector2(minf(hearing.x,maxf(0.,hearing.y-.01)),maxf(hearing.y,.01))
    for id: String in app.stage.nodes:
        var uid: String = links.linked(id)
        if not readings.has(uid) or readings[uid].state != "printing": continue
        var node: Node3D = app.stage.nodes[id]
        if not node.is_inside_tree(): continue
        var offset := node.global_position - point
        var distance := offset.length()
        var level := 1. - smoothstep(hearing.x,hearing.y,distance)
        var weight := level * level
        gain.x = maxf(gain.x,level)
        gain.y += weight
        gain.z += .63 * offset.dot(right) / maxf(1.25,distance) * weight
    return gain

func _user_refresh():
    if app.mode not in ["devices", "device_detail"]: return
    poll.query(selected)
    directory.provider_updated(selected)
    if is_instance_valid(update_button):
        update_button.disabled=poll.jobs.has(selected)
        if update_button.disabled:
            update_button.text=L10n.text("Checking…")
            refresh_note.text=L10n.text("Requesting a new reading")

func _render_live():
    if not is_instance_valid(live) or not is_instance_valid(update_button):return
    var offset := scroll.scroll_vertical
    var s:=_reading(selected)
    # Each reading rebuilds the card. Start at the displayed value only when
    # the previous card belongs to this view and this print job.
    var start := s.progress * 100.
    if is_instance_valid(_live_progress) and live.is_ancestor_of(_live_progress):
        if _live_progress.get_meta(&"print_file") == s.filename: start = _live_progress.value
    U.clear(live)
    var busy:bool=poll.jobs.has(selected)
    update_button.disabled=busy
    update_button.text=L10n.text("Checking…") if busy else L10n.text("Refresh")
    var card := U.sheet(live, U.WHITE, U.R_CARD, U.MD, U.MD)
    var row := U.row(U.col(card, U.SM), U.MD)
    if s.preview:
        var thumbnail := U.button(row, "", app.open.bind("device_preview", {"device": selected, "image": s.image_path}),
            U.PAPER, U.INK, "", U.TILE_SM, 0, U.R_CONTROL)
        U.min_width(thumbnail, U.TILE_SM)
        U.fill(U.texture(thumbnail, s.preview, 0), U.SM)
        thumbnail.accessibility_name = L10n.text("Enlarge slicer preview")
        thumbnail.tooltip_text = thumbnail.accessibility_name
    else:
        var art := U.sheet(row, U.FACE, U.R_CONTROL, U.SM, U.SM)
        art.size_flags_vertical = U.MID
        U.texture(art, U.Art.icon("printer"), U.EMBLEM)
    var info := U.col(row, U.XS, BoxContainer.ALIGNMENT_CENTER)
    U.stretch(info)
    var head:=U.row(info,U.SM)
    var trouble:bool=s.state in ["offline","not ready","error","cancelled"]
    U.badge(head, s.status(busy), Colors.PINK if trouble else (U.ACTIVE if s.state == "paused" else U.MINT),
        Colors.RUST if trouble else (U.ACTIVE_INK if s.state == "paused" else U.PINE), U.CAPTION)
    if s.has_job():
        U.gap(head)
        var percent := U.txt(head, s.percent(), U.HEADING, U.PINE)
        percent.accessibility_name = L10n.text("Print progress ") + s.percent()
        var file := U.trim(U.txt(info, s.filename if s.filename else L10n.text("Print job"), U.LEAD, U.INK, U.HEAVY))
        file.mouse_filter=Control.MOUSE_FILTER_PASS
        file.tooltip_text=s.filename
        var bar := U.progress_bar(info, U.SM)
        bar.value=start
        bar.set_meta(&"print_file",s.filename)
        _live_progress=bar
        U.progress_to(bar,s.progress*100.)
        var timing:=[]
        if s.elapsed:timing.append(s.elapsed+" elapsed")
        if s.estimate>s.seconds and s.seconds>=0 and s.working():timing.append("~"+Reading.duration(s.estimate-s.seconds)+" left")
        if timing: U.wrap(U.txt(info, "  ·  ".join(timing), U.SMALL, U.INK, U.REGULAR))
        var summary:=[]
        if s.layer_caption():summary.append(s.layer_caption())
        if s.height>0:summary.append("%.1f mm tall"%s.height)
        if s.layer_height>0:summary.append("%.2f mm layers"%s.layer_height)
        if summary: U.wrap(U.txt(info, "  ·  ".join(summary), U.CAPTION, U.SOFT, U.REGULAR))
    else:
        var headline:=L10n.text("No active print")
        var detail := L10n.text("Your next print will appear here once it starts.")
        match s.state:
            "unknown":
                headline=L10n.text("Checking the printer") if busy else L10n.text("Waiting for a reading")
                detail=L10n.text("Asking Moonraker for the latest status.") if busy else L10n.text("Use Refresh to request printer status.")
            "offline":
                headline=L10n.text("Can’t reach this printer")
                detail=s.error
            "not ready","error":
                headline=L10n.text("Printer needs attention")
                detail=L10n.text("Check the printer’s own display and refresh when it’s ready.")
        U.wrap(U.txt(info, headline, U.HEADING, U.INK))
        U.wrap(U.txt(info, detail, U.SMALL, U.SOFT, U.REGULAR))
    if s.tools or s.bed:_temperatures(s)
    var note:=U.row(live,U.SM)
    U.glyph(note,"history",U.ICON_SM,Colors.SOFT)
    var update:=L10n.text("Checked ")+s.received if s.received else L10n.text("No reading yet")
    if busy:update=L10n.text("Requesting a new reading")
    elif not service.auto_query:update+="  ·  Manual refresh"
    refresh_note = U.trim(U.txt(note, update, U.CAPTION, U.SOFT, U.REGULAR))
    U.interface_text(refresh_note)
    if s.speed > 0.: U.interface_text(U.txt(note, L10n.text("%d%% speed") % roundi(s.speed * 100.), U.CAPTION, U.SOFT))
    scroll.set_deferred("scroll_vertical",offset)

func _temperatures(s:Reading):
    var header:=U.row(live,U.SNUG)
    U.txt(header,L10n.text("Temperatures"),U.BODY,Colors.INK,U.HEAVY)
    var position:=s.position_caption()
    if position:
        var axes := U.trim(U.txt(header, position, U.CAPTION, U.SOFT, U.STRONG, HORIZONTAL_ALIGNMENT_RIGHT))
        U.interface_text(axes)
        axes.tooltip_text = position
    var slots := Layout.tiles(live, s.tools.size() + int(not s.bed.is_empty()), U.TILE_MD, U.SM)
    if s.bed:_temperature(slots,L10n.text("Bed"),s.bed,false)
    for i in s.tools.size():
        if s.tools[i] is Dictionary:_temperature(slots,L10n.text("Tool ")+str(i+1),s.tools[i],s.active_tool==i,s.reel_paint(i),s.material(i))

func _temperature(parent:Control,label:String,reading:Dictionary,active:bool,reel: Variant = Colors.CLEAR,material:=""):
    var tile:=U.sheet(parent,Colors.MINT if active else Colors.CREAM,U.R_CONTROL,U.GAP,U.GAP)
    U.stretch(tile)
    if active:tile.add_theme_stylebox_override("panel",U.plate(Colors.MINT,U.R_CONTROL,U.GAP,U.GAP,0,Colors.TEAL,U.FOCUS))
    var column:=U.col(tile,U.TIGHT)
    var top:=U.row(column,U.XS,BoxContainer.ALIGNMENT_CENTER)
    if U.color(reel).a>0:
        var swatch:=U.panel(top,reel,U.R_CHIP)
        U.min_width(swatch, U.ICON_XS)
        U.min_height(swatch, U.ICON_XS)
        swatch.size_flags_vertical=U.MID
        swatch.add_theme_stylebox_override("panel",U.plate(reel,U.R_CHIP,0,0,0,&"plugins.nooken.snapmaker.temperature_panel",U.RULE,false))
    U.txt(top,label,U.SMALL,Colors.PINE if active else Colors.SOFT,U.HEAVY)
    var now:=Reading.number(reading.get("temperature"),INF)
    var target:=Reading.number(reading.get("target"),INF)
    U.txt(column,"%d°"%roundi(now) if is_finite(now) else "—",U.HEADING,Colors.INK,U.HEAVY,HORIZONTAL_ALIGNMENT_CENTER)
    var goal:="Target %d°"%roundi(target) if target>0. and is_finite(target) else ("Off" if target==0. else "—")
    U.trim(U.txt(column,goal,U.CAPTION,Colors.PINE if active else Colors.SOFT,U.STRONG,HORIZONTAL_ALIGNMENT_CENTER))
    if material:U.trim(U.txt(column,material,U.CAPTION,Colors.SOFT,U.REGULAR,HORIZONTAL_ALIGNMENT_CENTER))
    tile.tooltip_text=(L10n.text("Active tool   ·   ") if active else "")+(L10n.text("Temperature %.1f °C")%now if is_finite(now) else L10n.text("No reading"))
    if material:tile.tooltip_text+="   ·   "+material

func camera(params: Dictionary) -> void:
    var uid: String = params.get("device", "")
    var record: Dictionary = links.entry(uid)
    var host := Poll.printer_host(record.get("host", ""))
    if links.kind_for(uid) != "printer" or not host:
        app.back.call_deferred()
        return
    var frame: VBoxContainer = ui.window("Printer camera", 1024, 720, record.name, false, "", 16. / 9.)
    var viewer := Camera.new()
    frame.add_child(viewer)
    viewer.start(host)
    links.changed.connect(viewer.check_pairing.bind(links, uid, record.host, app.back))

func preview(params:Dictionary):
    var current:=_reading(params.get("device",""))
    if not current.preview:
        app.back.call_deferred()
        return
    var bounds:=get_viewport().get_visible_rect().size
    var frame:VBoxContainer=ui.window("Slicer preview",mini(772,int(bounds.x)-48),mini(800,int(bounds.y)-48),"",false,Colors.GROUP)
    var backing:=U.sheet(frame,Colors.PALE,U.R_DIALOG,U.XL,U.XL)
    U.stretch(backing,true)
    var photo:=U.texture(backing,current.preview,0)
    U.stretch(photo,true)
    U.trim(U.txt(frame,current.filename,U.BODY,Colors.INK,U.HEAVY,HORIZONTAL_ALIGNMENT_CENTER))

func _available_printers(candidates: Array)->Array:
    var available:=[]
    var seen:={}
    for stored in db.devices.printers:seen[Poll.printer_host(stored.host)]=true
    for known: Dictionary in candidates:
        var host:=Poll.printer_host(known.host)
        if not host or seen.has(host):continue
        seen[host]=true
        available.append({"name":known.name,"host":host})
    return available

func _fill_printer(records:Array,label:LineEdit,address:LineEdit,saved:Button,count:Label):
    var index:int=saved.get_meta("next",0)
    label.text=records[index].name.left(48)
    address.text=records[index].host
    if records.size()>1:
        saved.text=L10n.text("Next saved printer")
        count.text=L10n.text("%d of %d from slicer")%[index+1,records.size()]
        saved.set_meta("next",(index+1)%records.size())
    address.grab_focus()

func suggest(fields: Control, label: LineEdit, address: LineEdit) -> void:
    service.request("printer_suggestions",{},_suggestions.bind(weakref(fields),label,address))

func _suggestions(result: Dictionary, container: WeakRef, label: LineEdit, address: LineEdit) -> void:
    var fields: Control = container.get_ref()
    if not is_instance_valid(fields) or fields.is_queued_for_deletion(): return
    var available := _available_printers(result.get("printers",[]))
    if available.is_empty(): return
    var suggestions := Layout.flow(fields)
    var saved := U.button(suggestions, L10n.text("Use saved printer from slicer"), Callable(), U.FACE, U.INK, "download", U.COMPACT)
    var count := U.txt(suggestions, L10n.text("%d available") % available.size(), U.CAPTION, U.SOFT, U.REGULAR)
    count.visible = available.size() > 1
    saved.pressed.connect(_fill_printer.bind(available,label,address,saved,count))
