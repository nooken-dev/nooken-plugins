"""Package the authored Harbor Robot GLB and its plugin manifest."""

from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


def main():
    source = Path(__file__).resolve().parent
    package = source.parent / "samples/harbor-robot.zip"
    files = {name: (source / name).read_bytes() for name in ("plugin.json", "harbor-robot.glb")}
    with ZipFile(package, "w") as archive:
        for name, data in files.items():
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, data, compress_type=ZIP_DEFLATED)
    print(package)


if __name__ == "__main__":
    main()
