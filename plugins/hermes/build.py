#!/usr/bin/env python3
"""Build the installable Hermes Agent ZIP."""

import argparse
import json
import subprocess
import tomllib
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo


PLUGIN = Path(__file__).resolve().parent
ROOT = PLUGIN.parents[1]
TARGET = ROOT / "target/plugins/hermes"
GUEST = PLUGIN / "guest/Cargo.toml"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "target/plugins/hermes.zip")
    args = parser.parse_args()
    manifest = json.loads((PLUGIN / "plugin.json").read_text(encoding="utf-8"))
    with GUEST.open("rb") as cargo:
        version = tomllib.load(cargo)["package"]["version"]
    if version != manifest["version"]:
        parser.error("plugin.json and guest/Cargo.toml must declare the same version")
    subprocess.run([
        "cargo", "build", "--locked", "--release", "--manifest-path", str(GUEST),
        "--target", "wasm32-unknown-unknown", "--target-dir", str(TARGET),
    ], check=True)
    wasm = TARGET / "wasm32-unknown-unknown/release/nooken_hermes.wasm"
    files = {
        "plugin.json": PLUGIN / "plugin.json",
        manifest["wasm"]: wasm,
        manifest["icon"]: PLUGIN / manifest["icon"],
        manifest["visitor"]["asset"]: PLUGIN / manifest["visitor"]["asset"],
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    with ZipFile(args.output, "w") as package:
        for name, path in files.items():
            entry = ZipInfo(name)
            entry.external_attr = 0o100644 << 16
            package.writestr(entry, path.read_bytes(), compress_type=ZIP_DEFLATED)
    print(args.output)


if __name__ == "__main__":
    main()
