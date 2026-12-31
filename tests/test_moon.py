from io import BytesIO
import json
from pathlib import Path
import re
import unittest
from zipfile import ZipFile

from plugins.moon.build import package, ROOT, SOURCE


class MoonRelease(unittest.TestCase):
    def test_complete_reproducible_native_package(self):
        data = package()
        self.assertEqual(data, package())
        self.assertLess(len(data), 16 * 1024 * 1024)
        with ZipFile(BytesIO(data)) as archive:
            self.assertEqual(set(archive.namelist()), {"plugin.json", "icon.png", "layout.json", "native.zip"})
            manifest = json.loads(archive.read("plugin.json"))
            self.assertEqual(manifest["id"], "nooken.moon")
            self.assertEqual(manifest["native_api"], 1)
            self.assertEqual(archive.read(manifest["icon"])[:8], b"\x89PNG\r\n\x1a\n")
            layout = json.loads(archive.read("layout.json"))
            self.assertTrue(layout["catalog"]["moon_rover"]["vehicle"])
            with ZipFile(BytesIO(archive.read("native.zip"))) as pack:
                self.assertEqual(layout["surfaces"], json.loads(pack.read(ROOT + "areas.json")))
                for name in ("plugin.gd", "terrain.gd", "launch.gd", "rover.gd", "cabin.gd",
                             "earth.svg", "badge.svg", "miniatures.png", "lunar.glb", "horizon.glb"):
                    self.assertEqual(pack.read(ROOT + name), (SOURCE / "godot" / name).read_bytes())
                for name in pack.namelist():
                    self.assertTrue(name.startswith(ROOT))
                    self.assertNotIn(Path(name).suffix, (".uid", ".import"))
                    if name.endswith((".gd", ".gdshader")):
                        text = pack.read(name).decode()
                        self.assertNotIn("plugins/external/", text)
                        for dependency in re.findall(r'res://(plugins/native/[^"]+)', text):
                            if dependency != ROOT:
                                self.assertIn(dependency, pack.namelist())
