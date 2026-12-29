"""Build the separately installed Godot resource archive for the island tutorial."""

import argparse
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

NAME = "nooken-tutorial.zip"
PREFIX = "plugins/native/tutorial/"


def package_tutorial(output: Path) -> Path:
    source = Path(__file__).resolve().parents[1] / "plugins" / "tutorial"
    output.mkdir(parents=True, exist_ok=True)
    target = output / NAME
    with TemporaryDirectory(dir=output) as temporary:
        staged = Path(temporary) / NAME
        with ZipFile(staged, "w") as bundle:
            bundle.write(source / "manifest.json", PREFIX + "manifest.json")
            for entry in sorted((source / "godot").rglob("*.gd")):
                bundle.write(entry, PREFIX + entry.relative_to(source / "godot").as_posix())
        staged.replace(target)
    return target


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    print(package_tutorial(parser.parse_args().output))
