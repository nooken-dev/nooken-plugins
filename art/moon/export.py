"""Export both Moon scenes or compare their game files with --check."""

import argparse
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

import bpy
from mathutils import Matrix


HERE = Path(__file__).resolve().parent
OUTPUT = HERE.parents[1] / "plugins/moon/godot"
EFFECTS = {"basalt": "Rock", "dust_clump": "Smoke", "ember": "Ember", "exhaust": "Jet"}
ASSEMBLIES = {
    "moon_habitat_Craft", "moon_habitat_Hatch", "moon_greenhouse_Craft", "moon_greenhouse_Glass",
    "moon_rover_Craft", "rover_left", "rover_right", "moon_dish_Craft", "moon_dish_Receiver",
    "moon_solar_Craft", "moon_flag_Craft", "moon_crate_Craft", "moon_beacon_Craft",
    "rocket_Craft", "rocket_Hatch", "relay_pad_Craft", "helmet_shell", "helmet_visor",
    "cabin_base", "cabin_locker", "cabin_window", "cabin_lens", *EFFECTS,
}


OBSERVATORY = {"regolith": "Survey", "firmament": None, "visor_fit": None, "helmet_fit": None,
               "tread": "Tread", "conduit": "Pulse"}
SCENES = (
    ("LunarWorkshop.blend", "lunar.glb", ASSEMBLIES, "moon_rover_Craft"),
    ("Observatory.blend", "horizon.glb", set(OBSERVATORY), "regolith"),
)


def export(source, destination, expected, active):
    bpy.ops.wm.open_mainfile(filepath=str(source), load_ui=False, use_scripts=False)
    bpy.ops.object.select_all(action="DESELECT")
    parts = [obj for obj in bpy.context.scene.objects if obj.get("assembly")]
    names = {obj.name for obj in parts}
    if names != expected:
        raise ValueError(f"Missing or unexpected Moon assemblies {sorted(names ^ expected)}")
    for obj in parts:
        if obj.type != "MESH" or obj.name != obj["assembly"] or obj.parent or obj.modifiers:
            raise ValueError(f"{obj.name} requires a named, unparented mesh with applied modifiers")
        mesh = obj.data
        layer = OBSERVATORY.get(obj.name, EFFECTS.get(obj.name, "Glaze"))
        if [uv.name for uv in mesh.uv_layers] != ([layer] if layer else []):
            raise ValueError(f"Check the UV layout on {obj.name}, expected {layer}")
        if obj.name == "regolith":
            mesh.color_attributes.active_color = mesh.color_attributes["Mare pigment"]
        elif obj.name not in EFFECTS and obj.name not in OBSERVATORY:
            mesh.color_attributes.active_color = mesh.color_attributes["Underpaint"]
        if obj.name == "basalt" and any(v.co.length > 1.000001 for v in mesh.vertices):
            raise ValueError("Keep basalt inside the unit sphere used by the wheel clearance test")
        # The game supplies the placement and animation of each local pivot.
        obj.matrix_world = Matrix.Identity(4)
        obj.select_set(True)
    bpy.context.view_layer.objects.active = bpy.data.objects[active]
    bpy.context.view_layer.update()
    result = bpy.ops.export_scene.gltf(
        filepath=str(destination),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_materials="NONE",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_active_vertex_color_when_no_material=True,
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )
    if "FINISHED" not in result:
        raise RuntimeError(f"Could not export {source.name}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare without writing game files")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    with TemporaryDirectory() as folder:
        for source, filename, parts, active in SCENES:
            candidate = Path(folder) / filename
            export(HERE / source, candidate, parts, active)
        for source, filename, parts, _ in SCENES:
            target = OUTPUT / filename
            data = (Path(folder) / filename).read_bytes()
            if args.check:
                if not target.is_file() or target.read_bytes() != data:
                    raise ValueError(f"Re-export {source} to update {filename}")
                print(f"Verified {filename} byte for byte ({len(parts)} assemblies)")
            else:
                target.write_bytes(data)
                print(f"Exported {filename} ({len(parts)} assemblies)")


if __name__ == "__main__":
    main()
