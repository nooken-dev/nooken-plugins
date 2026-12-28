"""Export the one shared miniature platform from the editable Blender source.

Run from the repository root with Blender 5.2.
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --python art/snapmaker/export.py
"""

import argparse
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

import bpy


def export(destination):
    folder = Path(__file__).resolve().parent
    bpy.ops.wm.open_mainfile(
        filepath=str(folder / "print_bed.blend"), load_ui=False, use_scripts=False
    )
    bed = bpy.data.objects["PrintBed"]
    if not bed.matrix_world.is_identity or any(
        abs(a - b) > 1e-6 for a, b in zip(bed.dimensions, (0.54, 0.37, 0.064))
    ):
        raise ValueError("Keep the platform at its original orientation and size")
    if abs(min(vertex.co.z for vertex in bed.data.vertices)) > 1e-6:
        raise ValueError("Place the rubber foot on the ground plane")

    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = bed
    bed.select_set(True)
    bed.data.materials[0] = bpy.data.materials["Slate enamel and brass"]
    bed.data.color_attributes.active_color = bed.data.color_attributes["Underpaint"]
    bpy.ops.export_scene.gltf(
        filepath=str(destination),
        export_format="GLB",
        export_animations=False,
        export_vertex_color="MATERIAL",
        export_all_vertex_colors=False,
        export_texcoords=True,
        export_normals=True,
        export_yup=True,
        export_apply=False,
        use_selection=True,
        export_cameras=False,
        export_lights=False,
    )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="check the model without writing game files")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    target = Path(__file__).resolve().parents[2] / "snapmaker/godot/print_bed.glb"
    with TemporaryDirectory() as directory:
        candidate = Path(directory) / target.name
        export(candidate)
        data = candidate.read_bytes()
        if args.check:
            if not target.is_file() or target.read_bytes() != data:
                raise ValueError("Re-export print_bed.blend to update print_bed.glb")
            print("Verified print_bed.glb byte for byte")
        else:
            target.write_bytes(data)
            print("Exported print_bed.glb")
