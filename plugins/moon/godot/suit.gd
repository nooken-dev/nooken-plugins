extends RefCounted
## Clip a clear bubble and radio earpieces onto the head joint. The
## player's chosen face, hair, hat and outfit remain the ones in the save.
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
    dome.position.y = .32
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
    # Build the immutable shell hull once under the startup curtain.
    # The support cage samples the glass silhouette without testing the
    # entire visor when a player brushes past a wall.
    _shell.set_meta(&"clearance_points",_shell.create_convex_shape(true,false).points)
    var fit := Models.mesh(&"visor_fit")
    _visor.set_meta(&"clearance_points",fit.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
