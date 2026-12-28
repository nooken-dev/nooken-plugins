"""Pack the Harbor Notes sample from the editable Blender marker and its manifest."""

import argparse
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZipInfo

import bpy


SOURCE = Path(__file__).resolve().parent
TARGET = SOURCE.parent / "samples/harbor-notes.zip"


def export_marker():
    bpy.ops.wm.open_mainfile(
        filepath=str(SOURCE / "marker.blend"), load_ui=False, use_scripts=False
    )
    marker = bpy.data.objects["HarborMarker"]
    if not marker.matrix_world.is_identity or any(
        abs(a - b) > 1e-6 for a, b in zip(marker.dimensions, (0.60, 0.30, 0.30))
    ):
        raise ValueError("Keep the marker at its original orientation and size")
    if abs(min(v.co.z for v in marker.data.vertices)) > 1e-6:
        raise ValueError("Place the rubber foot on the ground plane")

    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = marker
    marker.select_set(True)
    marker.data.color_attributes.active_color = marker.data.color_attributes["Enamel"]
    with TemporaryDirectory() as folder:
        model = Path(folder) / "marker.glb"
        bpy.ops.export_scene.gltf(
            filepath=str(model),
            export_format="GLB",
            use_selection=True,
            export_animations=False,
            export_vertex_color="MATERIAL",
            export_all_vertex_colors=False,
            export_texcoords=True,
            export_normals=True,
            export_yup=True,
            export_apply=False,
            export_cameras=False,
            export_lights=False,
        )
        return model.read_bytes()


def package():
    # Keep the sample's stored entries, fixed timestamps and LF text on every OS.
    manifest = (SOURCE / "plugin.json").read_text(encoding="utf-8").rstrip("\n")
    readme = (SOURCE / "README.txt").read_text(encoding="utf-8")
    entries = [("plugin.json", manifest), ("marker.glb", export_marker()), ("README.txt", readme)]
    data = BytesIO()
    with ZipFile(data, "w") as archive:
        for name, contents in entries:
            info = ZipInfo(name, (2026, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o600 << 16
            archive.writestr(info, contents)
    return data.getvalue()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare without writing the sample ZIP")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    data = package()
    if args.check:
        if not TARGET.is_file() or TARGET.read_bytes() != data:
            raise ValueError("Repack Harbor Notes to update harbor-notes.zip")
        print("Verified harbor-notes.zip byte for byte")
    else:
        TARGET.write_bytes(data)
        print("Packed harbor-notes.zip")
    print(f"SHA-256  {sha256(data).hexdigest()}")
