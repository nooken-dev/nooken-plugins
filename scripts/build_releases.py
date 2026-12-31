"""Build the archives published by the official plugin release workflow."""

import argparse
from base64 import b64encode
import json
from pathlib import Path
import shutil
import subprocess
import sys
from zipfile import ZIP_DEFLATED, ZipFile

from package_source import PLUGINS as SOURCE_PLUGINS, PLUGIN_ROOT, ROOT, package
from package_tutorial import package_tutorial
from plugin_versions import game_version_parts, version_parts

ZIP_PLUGINS = ("hermes", "moon", "neutral-theme", "office")


def hermes_guide(source: Path, target: Path, version: str) -> None:
    guide = (source / "guide.html").read_text(encoding="utf-8")
    download = f"https://github.com/nooken-dev/nooken-plugins/releases/download/hermes-v{version}/hermes.zip"
    guide = guide.replace('href="hermes.zip"', f'href="{download}"')
    media = {
        "media/hermes-setup.webp": "image/webp",
        "media/hermes-working.webp": "image/webp",
        "media/hermes-demo.mp4": "video/mp4",
    }
    for file, mime in media.items():
        data = b64encode((source / file).read_bytes()).decode("ascii")
        guide = guide.replace(f'"{file}"', f'"data:{mime};base64,{data}"')
    (target / "guide.html").write_text(guide, encoding="utf-8")


def build_zip(slug: str, source: Path, target: Path, manifest: dict) -> None:
    archive = target / f"{slug}.zip"
    if slug == "neutral-theme":
        shutil.copyfile(ROOT / "samples" / archive.name, archive)
        with ZipFile(archive) as sample:
            if json.loads(sample.read("plugin.json")) != manifest:
                raise ValueError(f"{archive.name} must be rebuilt with its current source manifest")
    elif slug in ("moon", "office"):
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
        hermes_guide(source, target, manifest["version"])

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

    tutorial = PLUGIN_ROOT / "tutorial"
    manifest = json.loads((tutorial / "manifest.json").read_text(encoding="utf-8"))
    version_parts(manifest["version"])
    game_version_parts(manifest["min_game_version"])
    target = output / f"tutorial-v{manifest['version']}"
    package_tutorial(target)
    shutil.copyfile(tutorial / "guide.html", target / "guide.html")
    print(target.name)

    for slug in (*SOURCE_PLUGINS, *ZIP_PLUGINS):
        source = PLUGIN_ROOT / slug
        is_source = slug in SOURCE_PLUGINS
        manifest_file = source / ("manifest.json" if is_source else "plugin.json")
        manifest = json.loads(manifest_file.read_text(encoding="utf-8"))
        version = manifest["version"]
        version_parts(version)
        game_version_parts(manifest["min_game_version"])
        target = output / f"{slug}-v{version}"
        target.mkdir(parents=True, exist_ok=True)
        if is_source:
            package(slug, target)
        else:
            build_zip(slug, source, target, manifest)
        print(target.name)


if __name__ == "__main__":
    main()
