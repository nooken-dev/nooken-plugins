extends RefCounted
## A read-only snapshot for the HUD, phone and physical prop.
const Props=preload("res://world/props.gd")
const U=preload("res://ui/paint.gd")
const STATES={
    "standby":"Ready", "printing":"Printing", "paused":"Paused",
    "complete":"Finished", "cancelled":"Cancelled", "error":"Printer error",
    "not ready":"Not ready", "unknown":"Waiting", "offline":"Offline"
}
const REELS=[&"plugins.nooken.snapmaker.reel_1", &"plugins.nooken.snapmaker.reel_2",
    &"plugins.nooken.snapmaker.reel_3", &"plugins.nooken.snapmaker.reel_4"]

class Spool:
    var empty := false
    var detected := false
    var material := ""
    var colours: PackedColorArray
    var from_file := false

    func colour_codes() -> String:
        var codes := PackedStringArray()
        for shade in colours: codes.append("#" + shade.to_html(false).to_upper())
        return " / ".join(codes)

var state:String
var filename:String
var error:String
var progress:float
var has_progress:bool
var seconds:float
var elapsed:String
var layer:int
var layers:int
var estimate:float
var height:float
var layer_height:float
var materials:PackedStringArray
var colours:PackedColorArray
var bed:Dictionary
var tools:Array
var active_tool:int
var spools: Array[Spool] = []
var position:Vector3
var speed:float
var image_path:String
var preview:Texture2D
var received:String

func _init(source:Dictionary={},stamp:=""):
    received=stamp
    error=_line(source.get("error"))
    state="offline" if error else _line(source.get("state"))
    if state not in STATES:state="unknown"
    filename=_line(source.get("file"))
    var fraction := number(source.get("progress"))
    has_progress = state == "complete" or fraction >= 0.
    progress = 1. if state == "complete" else clampf(fraction, 0., 1.)
    seconds=number(source.get("seconds"))
    if seconds>=0.:elapsed=duration(seconds)
    layer=int(number(source.get("layer")))
    layers=int(number(source.get("layers")))
    speed=number(source.get("speed"))
    bed=source.bed if source.get("bed") is Dictionary else {}
    if source.get("tools") is Array:tools=source.tools.slice(0,4)
    var head:Dictionary=source.head if source.get("head") is Dictionary else {}
    active_tool=["extruder","extruder1","extruder2","extruder3"].find(head.get("extruder"))
    var at=head.get("position")
    position=Vector3.INF
    if at is Array and at.size()>=3:
        position=Vector3(number(at[0],INF),number(at[1],INF),number(at[2],INF))
    var model:Dictionary=source.model if source.get("model") is Dictionary else {}
    estimate=number(model.get("estimated"))
    height=number(model.get("height"))
    layer_height=number(model.get("layer_height"))
    materials=_list(model.get("materials"))
    for value:String in _list(model.get("colours")):
        colours.append(_colour(value))
    var config: Dictionary = source.filament if source.get("filament") is Dictionary else {}
    for index in REELS.size(): spools.append(_read_spool(config, index))
    image_path=_line(model.get("image"))
    if image_path:preview=Props.image(image_path)

static func number(value,fallback:=-1.)->float:
    return float(value) if (value is float or value is int) and is_finite(value) else fallback

static func _line(value)->String:
    return value.strip_escapes().strip_edges().left(512) if value is String else ""

static func _list(value)->PackedStringArray:
    var result:=PackedStringArray()
    var fields:Array=value if value is Array else Array(_line(value).replace(",",";").split(";"))
    # The U1 can map up to 32 slicer filaments onto its four physical spools.
    for entry in fields.slice(0,32):result.append(_line(entry))
    return result

static func _colour(value: String) -> Color:
    var hex := value.trim_prefix("#")
    if hex.length() in [6, 8] and Color.html_is_valid(hex): return Color.html(hex.left(6))
    return Color.TRANSPARENT

static func _slot(values: Variant, index: int) -> Variant:
    return values[index] if values is Array and index < values.size() else null

func _read_spool(config: Dictionary, index: int) -> Spool:
    var spool := Spool.new()
    var loaded: Variant = _slot(config.get("filament_exist"), index)
    spool.empty = loaded is bool and not loaded
    spool.detected = loaded is bool and loaded
    if spool.empty: return spool

    spool.material = _line(_slot(config.get("filament_type"), index))
    if spool.material.nocasecmp_to("NONE") == 0: spool.material = ""
    var primary := _line(_slot(config.get("filament_color_rgba"), index))
    # Unconfigured tools report white with no material on stock firmware.
    if spool.material or primary.trim_prefix("#").left(6).to_upper() != "FFFFFF":
        var multi: Variant = _slot(config.get("filament_color_multi"), index)
        if multi is Dictionary and multi.get("colors") is Array:
            for value: Variant in multi.colors.slice(0, 4):
                var shade := _colour(_line(value))
                if shade.a > 0. and not shade in spool.colours: spool.colours.append(shade)
        var shade := _colour(primary)
        if spool.colours.is_empty() and shade.a > 0.: spool.colours.append(shade)
    if spool.material or not spool.colours.is_empty() or index != active_tool or not working(): return spool

    var file_tool := index if config.is_empty() else _file_tool(config.get("extruder_map_table"))
    if file_tool < 0: return spool
    spool.material = material(file_tool)
    if file_tool < colours.size() and colours[file_tool].a > 0.: spool.colours.append(colours[file_tool])
    spool.from_file = not spool.material.is_empty() or not spool.colours.is_empty()
    return spool

func _file_tool(mapping: Variant) -> int:
    if not mapping is Array: return -1
    var found := -1
    for index in mini(mapping.size(), maxi(colours.size(), materials.size())):
        if mapping[index] != active_tool: continue
        if not material(index) and (index >= colours.size() or colours[index].a == 0.): continue
        if found >= 0: return -1
        found = index
    return found

static func duration(value:float)->String:
    var secs:=maxi(0,int(value))
    if secs>=3600:return "%dh %02dm"%[secs/3600,secs%3600/60]
    return "%dm %02ds"%[secs/60,secs%60] if secs>=60 else "%ds"%secs

func status(busy:=false)->String:
    return "Checking…" if busy and state=="unknown" else STATES[state]

func has_job()->bool:
    return state in ["printing","paused","complete","cancelled"] or (state=="error" and filename)

func working()->bool:
    return state in ["printing","paused"]

func percent()->String:
    return str(roundi(progress*100.))+"%"

func build_fraction()->float:
    if state=="complete":return 1.
    if layer>=0 and layers>0:return clampf(float(layer)/layers,0.,1.)
    if position.is_finite() and height>0. and working():return clampf(position.z/height,0.,1.)
    return progress

func reel(index:int)->Color:
    return U.color(reel_paint(index))

func reel_paint(index:int)->Variant:
    if index>=0 and index<colours.size() and colours[index].a>0.:return colours[index]
    return REELS[clampi(index,0,3)]

func material(index:int)->String:
    return materials[index] if index>=0 and index<materials.size() else ""

func layer_caption()->String:
    if layer>0:
        return "Layer %d of %d"%[layer,layers] if layers>0 else "Layer %d"%layer
    return "%d layers"%layers if layers>0 else ""

func position_caption()->String:
    if not position.is_finite():return ""
    return "X %.1f   Y %.1f   Z %.1f mm"%[position.x,position.y,position.z]
