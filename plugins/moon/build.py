"""Build the byte-reproducible native Moon package for the official catalog."""

import argparse
from hashlib import sha256
from io import BytesIO
import json
from pathlib import Path
from zipfile import ZipFile, ZipInfo

SOURCE = Path(__file__).resolve().parent
ROOT = "plugins/native/moon/"
FORMATS = {".gd", ".gdshader", ".gdshaderinc", ".svg", ".glb", ".png", ".json"}


def bundle(files: dict[str, bytes]) -> bytes:
    # Fixed metadata and stored entries avoid zlib, filesystem and platform differences.
    output = BytesIO()
    with ZipFile(output, "w") as archive:
        for name, data in sorted(files.items()):
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data)
    return output.getvalue()


def package() -> bytes:
    source = SOURCE / "godot"
    resources = {
        ROOT + path.name: path.read_bytes()
        for path in source.iterdir()
        if path.suffix in FORMATS and path.name != "catalog.json" and not path.is_symlink()
    }
    # Only non-executable save metadata is retained after the plugin is removed.
    layout = {
        "catalog": json.loads((source / "catalog.json").read_bytes()),
        "surfaces": json.loads(resources[ROOT + "areas.json"]),
    }
    return bundle({
        "plugin.json": (SOURCE / "plugin.json").read_bytes(),
        "icon.png": (SOURCE / "icon.png").read_bytes(),
        "layout.json": json.dumps(layout, separators=(",", ":")).encode(),
        "native.zip": bundle(resources),
    })


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    output = parser.parse_args().output
    output.parent.mkdir(parents=True, exist_ok=True)
    data = package()
    output.write_bytes(data)
    print(f"{output} ({len(data)} bytes, SHA-256 {sha256(data).hexdigest()})")
