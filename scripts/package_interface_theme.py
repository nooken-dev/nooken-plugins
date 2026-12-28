"""Package an interface theme and verify sample ZIPs."""

import argparse
from io import BytesIO
import json
from pathlib import Path, PurePosixPath
from zipfile import ZIP_STORED, ZipFile, ZipInfo


def inputs(root: Path) -> list[str]:
    manifest = json.loads((root / "plugin.json").read_text(encoding="utf-8"))
    theme = manifest["host_theme"]["interface"]
    files = ["plugin.json"]
    files.extend(name for name in ("LICENSE", "LICENSE.txt", "README.txt") if (root / name).is_file())
    if icon := manifest.get("icon"):
        if not isinstance(icon, str) or PurePosixPath(icon).suffix != ".png":
            raise ValueError("The plugin icon needs a PNG file.")
        files.append(icon)
    for font in sorted(set(theme.get("fonts", {}).values())):
        path = PurePosixPath(font)
        if len(path.parts) != 2 or path.parts[0] != "fonts" or path.suffix not in {".ttf", ".otf"}:
            raise ValueError("Fonts need a .ttf or .otf file in fonts/.")
        files.append(font)
    return files


def build(root: Path) -> bytes:
    root = root.resolve()
    output = BytesIO()
    with ZipFile(output, "w") as archive:
        for name in inputs(root):
            path = PurePosixPath(name)
            source = (root / path).resolve()
            if "\\" in name or path.is_absolute() or ".." in path.parts or not source.is_relative_to(root):
                raise ValueError(f"The package file {name!r} must stay in the source folder.")
            is_text = name in {"plugin.json", "LICENSE", "LICENSE.txt", "README.txt"}
            data = source.read_text(encoding="utf-8").encode("utf-8") if is_text else source.read_bytes()
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            entry.compress_type = ZIP_STORED
            archive.writestr(entry, data)
    return output.getvalue()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="compare with the sample ZIP")
    parser.add_argument("--source", type=Path, required=True, help="folder with plugin.json and its assets")
    parser.add_argument("--output", type=Path, required=True, help="ZIP to write or check")
    arguments = parser.parse_args()
    try:
        data = build(arguments.source)
    except (OSError, TypeError, ValueError, KeyError) as problem:
        parser.error(str(problem))
    if arguments.check:
        if not arguments.output.is_file() or arguments.output.read_bytes() != data:
            parser.exit(1, "The theme ZIP is missing or out of date.\n")
    else:
        arguments.output.write_bytes(data)


if __name__ == "__main__":
    main()
