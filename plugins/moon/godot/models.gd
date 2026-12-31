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
const ROOT := "res://plugins/native/moon/"
static var _textures: Dictionary[String, ImageTexture] = {}
static var _meshes: Dictionary[StringName, ArrayMesh] = {}


# A downloaded resource pack has no editor import cache. Read the original
# image and model bytes, and share the decoded resources across every instance.
static func texture(file: String) -> ImageTexture:
    if not _textures.has(file):
        var bytes := FileAccess.get_file_as_bytes(ROOT + file)
        var image := Image.new()
        var error := image.load_svg_from_buffer(bytes) if file.ends_with(".svg") else image.load_png_from_buffer(bytes)
        if error != OK:
            push_error("Cannot read Moon artwork " + file)
            return null
        image.generate_mipmaps()
        _textures[file] = ImageTexture.create_from_image(image)
    return _textures[file]


static func mesh(part: StringName) -> ArrayMesh:
    if not _meshes.has(part):
        var library := "horizon" if part in HORIZON else "lunar"
        var bytes := FileAccess.get_file_as_bytes(ROOT + library + ".glb")
        var document := GLTFDocument.new()
        var state := GLTFState.new()
        # Keep the original high-precision horizon import. Quantizing the
        # globe vertices moves the ground outside the rover wheel clearance.
        var flags := GLTFDocument.IMPORT_FLAG_FORCE_DISABLE_MESH_COMPRESSION if library == "horizon" else 0
        if document.append_from_buffer(bytes, "", state, flags) != OK:
            push_error("Cannot read Moon model library " + library)
            return null
        var workshop := document.generate_scene(state)
        for assembly: MeshInstance3D in workshop.get_children():
            _meshes[assembly.name] = assembly.mesh
        workshop.free()
    return _meshes[part]
