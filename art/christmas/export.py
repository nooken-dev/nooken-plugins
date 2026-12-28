"""Export the Christmas masters with their linear paint and raw shader keys."""

import argparse
import json
from pathlib import Path
import struct
import sys

import bpy
import numpy as np


HERE = Path(__file__).resolve().parent
DEST = HERE.parents[1] / "plugins/christmas/godot/meshes"


def array(items, key, width, dtype="<f4"):
    values = np.empty((len(items), width), dtype=dtype)
    items.foreach_get(key, values.ravel())
    return values


def y_up(values):
    result = values[:, [0, 2, 1]].copy()
    result[:, 2] *= -1
    return result


def painted(mesh):
    if len(mesh.loops) != 3 * len(mesh.polygons):
        raise ValueError("Triangulate the painted mesh before export")
    index = array(mesh.loops, "vertex_index", 1, "<i4").ravel()
    position = y_up(array(mesh.vertices, "co", 3))
    # The nested bevels retain weighted shading at higher precision than split normals.
    layer = mesh.attributes.get("Surface normal")
    normal = y_up(array(layer.data, "vector", 3) if layer else array(mesh.vertices, "normal", 3))
    paint = array(mesh.color_attributes["Color"].data, "color", 4)
    corners = array(mesh.uv_layers["Island channels"].data, "uv", 2)
    uv = np.empty((len(position), 2), dtype="<f4")
    uv[index] = corners
    if not np.array_equal(uv[index], corners):
        raise ValueError("Split vertices where Island channels has a seam")
    tag = np.rint(corners[:, 0] * 32)
    if (tag.min() < 0 or tag.max() > 15 or not np.allclose(tag, corners[:, 0] * 32)
            or np.any(np.ptp(tag.reshape(-1, 3), axis=1))):
        raise ValueError("Each triangle needs one surface tag in 0..15")
    joint = np.rint(np.maximum(-corners[:, 1], 0))
    if joint.max() > 10 or np.any(np.ptp(joint.reshape(-1, 3), axis=1)):
        raise ValueError("Keep every triangle on a single animation joint")
    return position, normal, paint, uv, index


def glass(mesh):
    # Real UVs on the subdivided glass. Split only along the unwrapped seams.
    mesh.calc_loop_triangles()
    layer = mesh.uv_layers.active.data
    table, index = {}, []
    for face in mesh.loop_triangles:
        for corner in face.loops:
            u, v = layer[corner].uv
            key = mesh.loops[corner].vertex_index, round(u, 6), round(v, 6)
            if key not in table:
                table[key] = (len(table), u, 1 - v)
            index.append(table[key][0])
    vertices = [mesh.vertices[key[0]] for key in table]
    position = y_up(np.array([v.co[:] for v in vertices], dtype="<f4"))
    normal = y_up(np.array([v.normal[:] for v in vertices]))
    normal /= np.linalg.norm(normal, axis=1, keepdims=True)
    uv = np.array(list(table.values()), dtype="<f4")[:, 1:]
    return position, normal.astype("<f4"), np.ones((len(vertices), 4)), uv, np.array(index)


def geometry(name):
    bpy.ops.wm.open_mainfile(filepath=str(HERE / f"{name}.blend"), load_ui=False, use_scripts=False)
    obj, = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if obj.name != name or not obj.matrix_world.is_identity or obj.data.shape_keys:
        raise ValueError(f"Keep {name} at the origin with applied transforms and no shape keys")
    if name == "snow_globe_glass":
        obj = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        return glass(obj.data)
    if obj.modifiers:
        raise ValueError(f"Apply {name} modifiers before export")
    return painted(obj.data)


def glb(name):
    p, n, c, uv, index = geometry(name)
    if not 0 < len(p) < 65535 or len(np.unique(index)) != len(p) or len(c) != len(p):
        raise ValueError(f"Check {name} for loose vertices, missing paint or excess vertex count")
    if not all(np.isfinite(a).all() for a in (p, n, c, uv)) or not np.allclose(np.linalg.norm(n, axis=1), 1):
        raise ValueError(f"Check {name} coordinates, paint and unit normals")
    faces = index.reshape(-1, 3)
    a, b, d = p[faces.T]
    if np.any(np.einsum("ij,ikj->ik", np.cross(b - a, d - a), n[faces]) <= 0):
        raise ValueError(f"Check {name} for collapsed triangles or inverted normals")
    color = np.rint(np.clip(c, 0, 1) * 255).astype("u1")
    blob, views, accessors = bytearray(), [], []
    for i, (data, component, kind) in enumerate((
        (p, 5126, "VEC3"), (n, 5126, "VEC3"), (color, 5121, "VEC4"),
        (uv, 5126, "VEC2"), (index.astype("<u2"), 5123, "SCALAR"),
    )):
        views.append(dict(buffer=0, byteOffset=len(blob), byteLength=data.nbytes,
                          target=34963 if kind == "SCALAR" else 34962))
        accessor = dict(bufferView=i, componentType=component, count=len(data), type=kind)
        if i == 0:
            accessor.update(min=data.min(0).tolist(), max=data.max(0).tolist())
        if component == 5121:
            accessor["normalized"] = True
        accessors.append(accessor)
        blob.extend(data.tobytes())
        blob.extend(b"\0" * (-len(blob) % 4))
    material = dict(name="BayPigment", pbrMetallicRoughness=dict(metallicFactor=0.0, roughnessFactor=0.77))
    if name == "snow_globe_glass":
        tint = ((np.array([188, 234, 255]) / 255 + 0.055) / 1.055) ** 2.4
        pbr = dict(metallicFactor=0.0, roughnessFactor=0.14, baseColorFactor=[*tint, 50 / 255])
        material = dict(name="WinterGlass", alphaMode="BLEND", pbrMetallicRoughness=pbr)
    attributes = dict(POSITION=0, NORMAL=1, COLOR_0=2, TEXCOORD_0=3)
    surface = dict(attributes=attributes, indices=4, material=0)
    document = dict(
        asset=dict(version="2.0", generator="Nooken / Blender 5.2"),
        scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=name)],
        meshes=[dict(name=name, primitives=[surface])], materials=[material],
        buffers=[dict(byteLength=len(blob))], bufferViews=views, accessors=accessors,
    )
    data = json.dumps(document, separators=(",", ":")).encode()
    data += b" " * (-len(data) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(data) + len(blob), len(data), b"JSON")
    return header + data + struct.pack("<I4s", len(blob), b"BIN\0") + blob


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare bytes without writing")
    parser.add_argument("names", nargs="*", help="Asset IDs, defaults to the whole collection")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    masters = {path.stem for path in HERE.glob("*.blend")}
    selected = args.names or sorted(masters)
    missing = (set(selected) | {path.stem for path in DEST.glob("*.glb")}) - masters
    if missing or not selected:
        raise ValueError(f"Missing Christmas masters {sorted(missing)}")
    stale = []
    if not args.check:
        DEST.mkdir(parents=True, exist_ok=True)
    for name in selected:
        data = glb(name)
        path = DEST / f"{name}.glb"
        if args.check:
            if not path.exists() or path.read_bytes() != data:
                stale.append(name)
        else:
            path.write_bytes(data)
    if stale:
        raise ValueError(f"Missing or stale Christmas GLBs {stale}")
    print("Verified" if args.check else "Exported", len(selected), "Christmas GLBs")


if __name__ == "__main__":
    main()
