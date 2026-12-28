"""Build the archives published by the official plugin release workflow."""

import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
from zipfile import ZIP_DEFLATED, ZipFile

from package_source import PLUGINS as SOURCE_PLUGINS, package
from plugin_versions import version_parts

ROOT = Path(__file__).resolve().parents[1]
SAMPLES = ("harbor-colors", "harbor-notes", "harbor-paint", "harbor-robot", "neutral-theme")
ZIP_PLUGINS = (*SAMPLES, "hermes", "office")


def build_zip(slug: str, source: Path, target: Path, manifest: dict) -> None:
    archive = target / f"{slug}.zip"
    if slug in SAMPLES:
        shutil.copyfile(ROOT / "samples" / archive.name, archive)
        with ZipFile(archive) as sample:
            if json.loads(sample.read("plugin.json")) != manifest:
                raise ValueError(f"{archive.name} must be rebuilt with its current source manifest")
    elif slug == "office":
        subprocess.run([sys.executable, source / "build.py", archive], check=True)
    else:
        subprocess.run([sys.executable, source / "build.py", "--output", archive], check=True)
        # Preserve the existing 1.4.0 game ZIP so its installed package digest stays valid.
        original = source / f"release-{manifest['version']}" / archive.name
        if original.is_file():
            shutil.copyfile(original, archive)
        observer = source / "observer"
        with ZipFile(target / "hermes-observer.zip", "w", ZIP_DEFLATED) as companion:
            for filename in ("serve.py", "nooken/plugin.yaml", "nooken/__init__.py"):
                companion.write(observer / filename, filename)
        shutil.copyfile(source / "guide.html", target / "guide.html")

    with ZipFile(archive) as bundle:
        packaged = json.loads(bundle.read("plugin.json"))
        for field in ("id", "version", "min_game_version"):
            if packaged[field] != manifest[field]:
                raise ValueError(f"{archive.name} has an unexpected {field}")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    output = args.output.resolve()

    for slug in (*SOURCE_PLUGINS, *ZIP_PLUGINS):
        source = ROOT / slug
        is_source = slug in SOURCE_PLUGINS
        manifest_file = source / ("manifest.json" if is_source else "plugin.json")
        manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
        version = manifest["version"]
        version_parts(version)
        target = output / f"{slug}-v{version}"
        target.mkdir(parents=True, exist_ok=True)
        if is_source:
            package(slug, target)
        else:
            build_zip(slug, source, target, manifest)
        print(target.name)


if __name__ == "__main__":
    main()
