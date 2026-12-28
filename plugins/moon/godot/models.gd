extends RefCounted
## Local mesh origins are the hatch hinges, wheel hubs and bearing axes in
## assets/moon/LunarWorkshop.blend. The game positions each moving assembly.
## The ground, effects and helmet supports come from Observatory.blend.
const HORIZON := [&"regolith", &"firmament", &"conduit", &"tread", &"visor_fit", &"helmet_fit"]
const HATCH := Vector3(-.50, 1.84, 1.08)
const AIRLOCK := Vector3(-.62, 1.22, 2.10)
const ROVER_SEAT := Vector3(0.,1.23,-.79)
const WHEEL_RADIUS := .402
const WHEEL_HALF_TRACK := .9
const WHEEL_AXLE_SPACING := 1.
const WHEEL_HUB_HEIGHT := .354
static var _meshes: Dictionary[StringName, ArrayMesh] = {}


static func mesh(part: StringName) -> ArrayMesh:
    if not _meshes.has(part):
        var library := "horizon" if part in HORIZON else "lunar"
        var source := load("res://plugins/external/moon/%s.glb" % library) as PackedScene
        var workshop := source.instantiate()
        for assembly: MeshInstance3D in workshop.get_children():
            _meshes[assembly.name] = assembly.mesh
        workshop.free()
    return _meshes[part]
