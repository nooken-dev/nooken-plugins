#!/usr/bin/env python3
"""Build one versioned first-party plugin source archive."""

import argparse
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from plugin_versions import build_manifest

ROOT = Path(__file__).resolve().parents[1]
PLUGIN_ROOT = ROOT / "plugins"
PLUGINS = ("christmas", "moon", "tailscale")


def package(name: str, output: Path) -> Path:
    source = PLUGIN_ROOT / name
    manifest = build_manifest(source / "manifest.json", f"nooken.{name}")
    version = manifest["version"]

    # Use the tracked source list so machine-local files cannot enter a release.
    paths = subprocess.check_output(
        ["git", "ls-files", "-z", "--", source.relative_to(ROOT).as_posix() + "/"], cwd=ROOT, text=True,
    ).rstrip("\0").split("\0")
    entries = [ROOT / path for path in paths if path]
    required = (source / "manifest.json", source / "godot/plugin.gd")
    if any(path not in entries for path in required):
        raise ValueError(f"Track the manifest and entry script for {name} before packaging.")
    output.mkdir(parents=True, exist_ok=True)
    archive = output / f"nooken-{name}-{version}-source.zip"
    with TemporaryDirectory(dir=output) as temporary:
        staged = Path(temporary) / archive.name
        with ZipFile(staged, "w") as bundle:
            for path in sorted(entries):
                if path.is_symlink() or not path.is_file():
                    raise ValueError(f"Expected a regular plugin source file at {path}")
                info = ZipInfo(path.relative_to(source.parent).as_posix())
                info.external_attr = 0o100644 << 16
                bundle.writestr(info, path.read_bytes(), compress_type=ZIP_DEFLATED)
        staged.replace(archive)
    return archive


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plugin", choices=PLUGINS)
    parser.add_argument("--output", type=Path, default=ROOT / "target/plugins")
    args = parser.parse_args()
    print(package(args.plugin, args.output))


if __name__ == "__main__":
    main()
