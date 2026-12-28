extends RefCounted
## Mount the fitted shell and front visor on the player head joint.
const Models := preload("res://plugins/external/moon/models.gd")
const Kit := preload("res://plugins/external/moon/kit.gd")
static var _shell: ArrayMesh
static var _visor: ArrayMesh


static func equip(player) -> void:
    var shell := helmet()
    if not player.attach_accessory(&"LunarHelmet",&"Head",shell,true): shell.free()


static func helmet() -> MeshInstance3D:
    if not _shell: _make_shell()
    var shell := MeshInstance3D.new()
    shell.name = "Helmet"
    shell.mesh = _shell
    shell.material_override = Kit._paint(0)
    var dome := MeshInstance3D.new()
    dome.name = "Visor"
    dome.mesh = _visor
    dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var glass := ShaderMaterial.new()
    glass.shader = preload("res://plugins/external/moon/visor.gdshader")
    dome.material_override = glass
    shell.add_child(dome)
    return shell


static func _make_shell() -> void:
    _shell = Models.mesh(&"helmet_shell")
    _visor = Models.mesh(&"helmet_visor")
    # Sample the fitted shell and visor without testing every shaded vertex.
    var shell_fit := Models.mesh(&"helmet_fit")
    var visor_fit := Models.mesh(&"visor_fit")
    _shell.set_meta(&"clearance_points", shell_fit.create_convex_shape(true).points)
    _visor.set_meta(&"clearance_points", visor_fit.create_convex_shape(true).points)
