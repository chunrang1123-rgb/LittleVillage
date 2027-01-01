"""Local tests with inert, synthetic byte fixtures. No Windows or Steam runtime."""
from pathlib import Path
from tempfile import TemporaryDirectory
import struct
import unittest

import steam_stage as steam


def metadata():
    result = b"ECFG"
    for k, v in ((b"name", b"LittleVillage"), (b"version", b"0.0.0")):
        result += b"application/config/" + k + struct.pack("<III", 8 + len(v), 4, len(v)) + v
    return result


def pack(extra=(), flags=2, missing=None):
    body = bytearray()
    entries = bytearray()
    names = sorted(steam.REQUIRED - {missing}) + list(extra)
    for name in names:
        blob = metadata() if name == "project.binary" else b"simulation"
        encoded = name.encode()
        entries.extend(struct.pack("<I", len(encoded)) + encoded)
        entries.extend(struct.pack("<QQ16xI", len(body), len(blob), 0))
        body.extend(blob)
    header = struct.pack("<4s5I2Q", b"GDPC", 4, 4, 8, 0, flags, 40, 40 + len(body))
    return header + body + struct.pack("<I", len(names)) + entries


def sample(body):
    # Header markers only. Deliberately no executable code or PE sections.
    markers = b"MZ" + bytes(58) + struct.pack("<I4sH", 64, b"PE\0\0", 0x8664)
    return markers + bytes(58) + body + struct.pack("<Q4s", len(body), b"GDPC")


class TestSteam(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.path = Path(temp.name)
        self.dist = self.path / "dist"
        self.dist.mkdir()
        self.exe = self.dist / steam.EXE
        self.exe.write_bytes(sample(pack()))
        self.dest = self.path / "preview"

    def stage(self):
        return steam.stage(self.dist, self.dest, "4294967294", "4294967293", "0.0.0")

    def test_project(self):
        self.assertTrue(steam.project_version())

    def test_reject_unexpected_project_files(self):
        root = Path(__file__).resolve().parents[1]
        config = (root / "project.godot").read_text(encoding="utf-8")
        (self.path / "project.godot").write_text(config, encoding="utf-8")
        preset = (root / "export_presets.cfg").read_text(encoding="utf-8")
        for old, new in (("tests/*", ""), ("x86_64", "x86"), ("embed_pck=true", "embed_pck=false")):
            (self.path / "export_presets.cfg").write_text(preset.replace(old, new), encoding="utf-8")
            with self.assertRaises(ValueError):
                steam.project_version(self.path)

    def test_preview(self):
        before = self.exe.read_bytes()
        result = self.stage()
        self.assertEqual(result["resources"], len(steam.REQUIRED))
        self.assertEqual(steam.verify(self.dest, "0.0.0"), result)
        self.assertEqual((self.dest / "content" / steam.EXE).read_bytes(), before)
        script = next((self.dest / "scripts").glob("*.vdf")).read_text()
        self.assertIn('"Preview" "1"', script)
        self.assertIn('"Recursive" "0"', script)
        self.assertIn('"LocalPath" "LittleVillage.exe"', script)
        self.assertNotIn("*", script)
        self.assertNotIn("SetLive", script)
        self.assertNotIn(str(self.dist), script)

    def test_unsafe_id(self):
        for bad in ["", "0", "-1", " 1", "10.1", "4294967296", "١", '123"\n"SetLive"']:
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    steam.preview(bad, "4294967293", "0.0.0")
                with self.assertRaises(ValueError):
                    steam.preview("4294967294", bad, "0.0.0")
        with self.assertRaises(ValueError):
            steam.preview("480", "4294967293", "0.0.0")

    def test_no_overwrite(self):
        self.dest.mkdir()
        file = self.dest / "personal.txt"
        file.write_bytes(b"test")
        with self.assertRaises(FileExistsError):
            self.stage()
        self.assertEqual(file.read_bytes(), b"test")

    def test_reject_leaks(self):
        for name in ("steam_appid.txt", "README.md", "qa.gd", ".env", "logs", ".git",
                     "save.json", "key.pfx", "debug.pdb", "log", "hidden.dll", "a.pck"):
            with self.subTest(name=name):
                file = self.dist / name
                file.write_bytes(b"")
                with self.assertRaises(ValueError):
                    self.stage()
                self.assertFalse(self.dest.exists())
                file.unlink()

    def test_reject_link(self):
        file = self.exe.rename(self.path / "outside")
        try:
            self.exe.symlink_to(file)
        except OSError:
            self.skipTest("No symlink capability")
        with self.assertRaises(ValueError):
            self.stage()
        self.assertFalse(self.dest.exists())

    def test_reject_unapproved_pack_paths(self):
        for name in ("tests/test.gdc", "docs/note.md", "tools/preview.gdc", "scripts/a.gd",
                     "scripts/../sample.gdc", "scripts/tests/qa.gdc", "project.binary", ".godot/editor/a.cfg", "assets/key.json"):
            with self.subTest(name=name):
                self.exe.write_bytes(sample(pack([name])))
                with self.assertRaises(ValueError):
                    self.stage()

    def test_check_pack_and_version(self):
        file = self.path / "test.pck"
        file.write_bytes(pack())
        self.assertEqual(steam.inventory(file, "0.0.0"), len(steam.REQUIRED))
        with self.assertRaises(ValueError):
            steam.inventory(file, "0.0.1")

    def test_reject_malformed(self):
        for bad in (b"", b"MZ", sample(pack())[:-1], sample(pack()).replace(b"MZ", b"!Z"),
                    sample(pack()).replace(b"\x64\x86", b"\x4c\x01"), sample(pack(flags=1)),
                    sample(pack(missing="scenes/main.tscn.remap"))):
            self.exe.write_bytes(bad)
            with self.assertRaises((ValueError, struct.error)):
                self.stage()
            self.assertFalse(self.dest.exists())

    def test_tampering(self):
        self.stage()
        script = next((self.dest / "scripts").glob("*.vdf"))
        correctly_staged = script.read_bytes()
        script.write_bytes(correctly_staged.replace(b'"Preview" "1"', b'"Preview" "0"'))
        with self.assertRaises(ValueError):
            steam.verify(self.dest, "0.0.0")
        script.write_bytes(correctly_staged)
        binary = self.dest / "content" / steam.EXE
        binary.write_bytes(binary.read_bytes().replace(b"simulation", b"SIMULATION", 1))
        with self.assertRaises(ValueError):
            steam.verify(self.dest, "0.0.0")


if __name__ == "__main__":
    unittest.main()
