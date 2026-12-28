extends RefCounted
## All poses are local to the furniture, so a rotated or newly placed U1
## follows a new reading without rebuilding its model or changing collision.
const Reading=preload("res://plugins/external/snapmaker/reading.gd")
const Relief=preload("res://plugins/external/snapmaker/relief.gd")
const LCD=preload("res://features/devices/display.gdshader")
const PRINT=preload("res://plugins/external/snapmaker/relief.gdshader")
const U=preload("res://ui/paint.gd")
const SPAN_MM=270.
# Match the pivots and units in scripts/objects/u1.py. The travel is a 270 mm cube.
const MODEL_SCALE := 1.36 / 1.46
const BED_TRAVEL := .540 * MODEL_SCALE
const BED_CEILING := .655 * MODEL_SCALE
const SHEET_HEIGHT := .007 * MODEL_SCALE
const FILAMENT_BANDS := [&"printer_filament_band_1", &"printer_filament_band_2",
    &"printer_filament_band_3", &"printer_filament_band_4"]
const MINT=&"plugins.nooken.snapmaker.display_ready"
const AMBER=&"plugins.nooken.snapmaker.display_paused"
const CORAL=&"plugins.nooken.snapmaker.display_error"

static func reset(node: Node3D) -> void:
    if not node.has_meta("printer_rest"): return
    if node.has_meta("travel"):
        var tween: Tween = node.get_meta("travel")
        if tween and tween.is_valid(): tween.kill()
        node.remove_meta("travel")
    var rest: Array = node.get_meta("printer_rest")
    for index: int in rest.size():
        var assembly: Node3D = node.get_node(["Carriage","Rails","Bed"][index])
        assembly.position = rest[index]
    _carry_tool(node, node.get_node("Carriage") as MeshInstance3D, -1)
    _spools(node)
    var part := node.get_node_or_null("Bed/Print")
    if part: part.free()
    node.get_node("Screen").material_override = null
    node.remove_meta("printer_rest")
    if node.has_meta("snapshot"): node.remove_meta("snapshot")

static func _display(node:Node3D,mode:int,tint:StringName,progress:=0.,preview:Texture2D=null):
    var panel:=node.get_node("Screen") as MeshInstance3D
    var material:=panel.material_override as ShaderMaterial
    if not material or material.shader!=LCD:
        material=ShaderMaterial.new()
        material.shader=LCD
        panel.material_override=material
    material.set_shader_parameter("status",mode)
    material.set_shader_parameter("accent",U.color(tint))
    material.set_shader_parameter("progress",progress)
    material.set_shader_parameter("has_image",preview!=null)
    material.set_shader_parameter("preview",preview)

static func _print(bed:Node3D,s:Reading,room:float)->MeshInstance3D:
    var part:=bed.get_node_or_null("Print") as MeshInstance3D
    if not s.preview or not s.has_job():
        if part:part.free()
        return null
    if part and part.get_meta("image_path","")!=s.image_path:
        part.free()
        part=null
    if not part:
        var relief:=Relief.model(s.image_path,s.preview)
        if not relief:return null
        part=MeshInstance3D.new()
        part.name="Print"
        part.mesh=relief
        part.set_meta("image_path",s.image_path)
        # Clear the lettering just above the PEI surface.
        part.position.y = SHEET_HEIGHT + .0027 * MODEL_SCALE
        bed.add_child(part)
        var finish:=ShaderMaterial.new()
        finish.shader=PRINT
        finish.set_shader_parameter("thumbnail",s.preview)
        part.material_override=finish
    var fraction:=s.build_fraction()
    # Fit the miniature below the nozzle at the reported Z height. Its
    # thickness is decorative. The actual model dimensions are on the phone.
    var full:=clampf(BED_TRAVEL*s.height/SPAN_MM,.06,BED_TRAVEL) if s.height>0. else .308
    var pose:=minf(full,maxf(.001,room)/maxf(fraction,.001))
    var wide:=clampf(full*float(part.mesh.get_meta("aspect",1.)),.103,.483)
    part.scale=Vector3(wide,pose,minf(wide*.7,.305))
    part.material_override.set_shader_parameter("filament",s.reel(s.active_tool))
    part.material_override.set_shader_parameter("complete",fraction)
    return part

static func _spools(node: Node3D, reading: Reading = null) -> void:
    for index in 4:
        var reel := node.get_node("Spool%d" % index) as MeshInstance3D
        var spool: Reading.Spool = reading.spools[index] if reading else null
        reel.visible = spool == null or not spool.empty
        # Slicer estimates do not identify the filament physically on the reel.
        var shades := spool.colours if spool and not spool.from_file else PackedColorArray()
        reel.set_instance_shader_parameter(&"printer_filament_bands", shades.size())
        for band in shades.size():
            var shade := shades[band].srgb_to_linear()
            reel.set_instance_shader_parameter(FILAMENT_BANDS[band], Vector3(shade.r, shade.g, shade.b))

static func _carry_tool(node: Node3D, carriage: MeshInstance3D, active: int) -> MeshInstance3D:
    var parked: MeshInstance3D
    var cable: MeshInstance3D
    for i in 4:
        var dock := node.get_node("Dock%d" % i) as MeshInstance3D
        var tether := node.get_node("Tube%d" % i) as MeshInstance3D
        dock.visible = i != active
        if i == active:
            parked = dock
            cable = tether
            tether.extra_cull_margin = 2. * BED_TRAVEL
        else:
            tether.extra_cull_margin = 0.
            tether.set_instance_shader_parameter(&"printer_tether_shift", Vector3.ZERO)

    var carried := carriage.get_node_or_null("CarriedToolhead") as MeshInstance3D
    if not parked:
        if carried: carried.hide()
        return null
    if not carried:
        carried = MeshInstance3D.new()
        carried.name = "CarriedToolhead"
        carriage.add_child(carried)
    carried.mesh = parked.mesh
    carried.material_override = parked.material_override
    carried.show()
    return cable


static func _move_head(position: Vector3, carriage: MeshInstance3D, cable: MeshInstance3D) -> void:
    carriage.position = position
    if cable: cable.set_instance_shader_parameter(&"printer_tether_shift", position - cable.position)


static func printer(node:Node3D,s:Reading,animate:bool):
    var old:Tween=node.get_meta("travel",null) if node.has_meta("travel") else null
    if old and old.is_valid():old.kill()
    var carriage := node.get_node("Carriage") as MeshInstance3D
    var rails:=node.get_node("Rails") as Node3D
    var bed:=node.get_node("Bed") as Node3D
    if not node.has_meta("printer_rest"):
        node.set_meta("printer_rest",[carriage.position,rails.position,bed.position])
    var rest: Array = node.get_meta("printer_rest")
    var head: Vector3 = rest[0]
    var room:=BED_TRAVEL
    _spools(node, s)
    match s.state:
        "printing":_display(node,2,MINT,s.progress,s.preview)
        "paused":_display(node,3,AMBER,s.progress,s.preview)
        "complete":_display(node,4,MINT)
        "standby":_display(node,1,MINT)
        "unknown":node.get_node("Screen").material_override=null
        _:_display(node,5,AMBER if s.state in ["cancelled","not ready"] else CORAL)
    var cable := _carry_tool(node, carriage, s.active_tool if s.working() else -1)
    if s.position.is_finite() and (s.working() or s.state in ["complete","standby","cancelled"]):
        # The game faces +Z. Moonraker Y increases away from that face.
        head.x = bed.position.x + (clampf(s.position.x / SPAN_MM, 0., 1.) - .5) * BED_TRAVEL
        head.z = bed.position.z + (.5 - clampf(s.position.y / SPAN_MM, 0., 1.)) * BED_TRAVEL
        room=BED_TRAVEL*clampf(s.position.z/SPAN_MM,0.,1.)
        if s.preview and s.state=="complete":
            var full:=clampf(BED_TRAVEL*s.height/SPAN_MM,.06,BED_TRAVEL) if s.height>0. else .308
            room=maxf(room,full)
    elif s.working():
        room=BED_TRAVEL*s.build_fraction()
    var next_y := BED_CEILING - room
    var part:=_print(bed,s,room)
    var rail_z: float = head.z + rest[1].z - rest[0].z
    # A newly picked tool starts on the current gantry pose, even mid-transition.
    _move_head(carriage.position if animate else head, carriage, cable)
    if not animate:
        rails.position.z=rail_z
        bed.position.y=next_y
        return
    var tween:=node.create_tween().set_parallel(true)
    node.set_meta("travel",tween)
    tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tween.tween_method(_move_head.bind(carriage, cable), carriage.position, head, .66)
    tween.tween_property(rails,"position:z",rail_z,.66)
    tween.tween_property(bed,"position:y",next_y,.66)
    if part and bed.position.y>next_y:
        # The platform must descend before a taller layer can occupy that space.
        tween.tween_property(part,"scale:y",part.scale.y,.66).from(part.scale.y*maxf(.001,BED_CEILING-bed.position.y)/maxf(.001,room))
