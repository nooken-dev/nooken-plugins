#!/usr/bin/env python3
"""Build the Office gameplay package using the Nooken Rust SDK."""
import argparse
import subprocess
import zipfile
from pathlib import Path


def main():
    folder = Path(__file__).resolve().parent
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", nargs="?", type=Path, default=folder / "office.zip")
    args = parser.parse_args()
    layout = subprocess.check_output(
        ["cargo", "run", "--locked", "--quiet", "--manifest-path", folder / "Cargo.toml"],
    )
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(args.output, "w", zipfile.ZIP_DEFLATED) as archive:
        for name, content in (("plugin.json", (folder / "plugin.json").read_bytes()), ("locations/office.json", layout)):
            info = zipfile.ZipInfo(name)
            archive.writestr(info, content, zipfile.ZIP_DEFLATED)


if __name__ == "__main__":
    main()
