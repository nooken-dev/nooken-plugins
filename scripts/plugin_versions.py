"""Validate build extension versions before staging their scripts."""

import argparse
import json
from pathlib import Path
import re

BUILD_API = 1
VERSION = re.compile(r"(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})\.(0|[1-9][0-9]{0,8})")


def version_parts(value: object) -> tuple[int, int, int]:
    match = VERSION.fullmatch(value) if isinstance(value, str) else None
    if match is None:
        raise ValueError("Expected a version such as 1.1.0")
    major, minor, patch = match.groups()
    return int(major), int(minor), int(patch)


def project_version(project: Path) -> str:
    match = re.search(r'^config/version="([^"]+)"$', project.read_text(encoding="utf-8"), re.M)
    value = match[1] if match else ""
    version_parts(value)
    return value


def build_manifest(path: Path, expected_id: str) -> dict:
    manifest = json.loads(path.read_text(encoding="utf-8"))
    api = manifest.get("build_api") if isinstance(manifest, dict) else None
    if type(api) not in (int, float) or api != BUILD_API or manifest.get("id") != expected_id:
        raise ValueError(f"Expected ID {expected_id} and build_api {BUILD_API}")
    for field in ("version", "min_game_version"):
        try:
            version_parts(manifest.get(field))
        except ValueError as error:
            raise ValueError(f"{field} must be a version such as 1.1.0") from error
    return manifest


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path)
    parser.add_argument("manifest", type=Path)
    parser.add_argument("id")
    args = parser.parse_args()
    try:
        game_version = project_version(args.project)
        minimum = build_manifest(args.manifest, args.id)["min_game_version"]
        if version_parts(game_version) < version_parts(minimum):
            raise ValueError(f"Requires Nooken {minimum} or later. This game is {game_version}")
    except (OSError, ValueError) as error:
        parser.exit(1, f"{args.manifest}: {error}\n")


if __name__ == "__main__":
    main()
