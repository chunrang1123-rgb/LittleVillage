"""LittleVillage offline preflight and SteamPipe preview. Python 3.10+, no SDK."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import shutil
import stat
import struct
import sys

PROJECT = Path(__file__).resolve().parents[1]
EXE = "LittleVillage.exe"
MANIFEST = "preview.json"
REQUIRED = {"project.binary", "scenes/main.tscn.remap", "assets/minhwa/layout.json",
            "scripts/farm_demo.gdc", "scripts/game_state.gdc", "assets/solnae_summer.json"}
# Fail closed if a new export needs additional asset types or plugins.
ALLOWED = re.compile(
    r"project\.binary|scripts/[\w/-]+\.(?:gdc|gd\.remap)|scenes/[\w/-]+\.tscn\.remap|"
    r"assets/(?:solnae_summer\.json|minhwa/layout\.json|icon\.png|[\w./-]+\.import)|"
    r"\.godot/(?:global_script_class_cache\.cfg|uid_cache\.bin|exported/[\w/-]+\.scn|"
    r"imported/[\w.-]+\.(?:ctex|oggvorbisstr|fontdata|sample|mp3str))"
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def project_version(root=PROJECT):
    def value(text, key):
        m = re.search(r"^" + re.escape(key) + '=(.+)$', text, re.M)
        require(m, "Missing project setting: " + key)
        return m[1].strip().strip('"')

    conf = (root / "project.godot").read_text(encoding="utf-8")
    version = value(conf, "config/version")
    require(re.fullmatch(r"[0-9]+(?:\.[0-9]+){2,3}", version), "Check project version")
    require(value(conf, "config/name") == "LittleVillage", "Check save directory and project name")
    preset = (root / "export_presets.cfg").read_text(encoding="utf-8")
    for key, expected in {
        "platform": "Windows Desktop", "binary_format/architecture": "x86_64",
        "binary_format/embed_pck": "true", "application/file_version": version,
        "application/product_version": version,
    }.items():
        require(value(preset, key) == expected, "Check export preset: " + key)
    exclude = set(value(preset, "exclude_filter").split(","))
    require({"tests/*", "tools/*", "docs/*", "README.md", "AGENTS.md", "builds/*", "dist/*"} <= exclude,
            "Export exclusions incomplete")
    return version


def unpack_at(stream, offset, fmt):
    stream.seek(offset)
    return struct.unpack(fmt, stream.read(struct.calcsize(fmt)))


def inventory(path, version, *, embedded=False):
    """Inspect only headers, resource names and project metadata. Never run the input."""
    with path.open("rb") as stream:
        end = stream.seek(0, 2)
        start = 0
        if embedded:
            stream.seek(0)
            require(end >= 256 and stream.read(2) == b"MZ", "Expected a Windows EXE")
            pe, = unpack_at(stream, 60, "<I")
            signature, arch = unpack_at(stream, pe, "<4sH")
            require(signature == b"PE\0\0" and arch == 0x8664, "Expected Windows x86-64")
            size, magic = unpack_at(stream, end - 12, "<Q4s")
            end -= 12
            start = end - size
            require(magic == b"GDPC" and start > pe + 6, "Expected unsigned EXE with embedded PCK")
        header = unpack_at(stream, start, "<4s5I2Q")
        magic, fmt, major, _, _, flags, base, directory = header
        require(magic == b"GDPC" and fmt in (3, 4) and major == 4 and flags in (0, 2),
                "Expected unencrypted Godot 4 PCK v3/v4")
        base += start
        directory += start
        require(start + 40 <= base <= directory <= end - 4, "Invalid PCK directory")
        count, = unpack_at(stream, directory, "<I")
        require(0 < count <= 100000, "Unexpected PCK file count")
        names = set()
        for _ in range(count):
            length, = struct.unpack("<I", stream.read(4))
            require(0 < length <= 4096, "Invalid PCK resource name")
            name = stream.read(length).rstrip(b"\0").decode("utf-8")
            offset, size, mode = struct.unpack("<QQ16xI", stream.read(36))
            require(stream.tell() <= end and not mode and base + offset + size <= directory, "Invalid PCK entry")
            blocked = {"tests", "docs", "tools", ".git", ".env", "debug"} & set(name.lower().split("/"))
            require(name not in names and ".." not in name and not blocked and ALLOWED.fullmatch(name),
                    "Unapproved or duplicate resource: " + repr(name))
            names.add(name)
            if name == "project.binary":
                saved = stream.tell()
                require(size < 4 * 1024 * 1024, "Invalid project settings")
                stream.seek(base + offset)
                metadata = stream.read(size)
                for setting, wanted in [(b"name", b"LittleVillage"), (b"version", version.encode("ascii"))]:
                    marker = b"application/config/" + setting
                    pos = metadata.find(marker)
                    want = struct.pack("<II", 4, len(wanted)) + wanted
                    require(pos >= 0 and metadata.startswith(want, pos + len(marker) + 4),
                            "Mismatched game or version in package")
                stream.seek(saved)
        require(REQUIRED <= names, "Missing: " + ", ".join(sorted(REQUIRED - names)))
        return len(names)


def ids(app, depot):
    for label, n in (("AppID", app), ("DepotID", depot)):
        require(isinstance(n, str) and re.fullmatch(r"[1-9][0-9]{0,9}", n) and int(n) <= 4294967295,
                "Supply the numeric " + label + " from Steamworks")
    require(app != "480", "A Steamworks sample AppID cannot be used for LittleVillage")


def preview(app, depot, version):
    ids(app, depot)
    require(re.fullmatch(r"[0-9]+(?:\.[0-9]+){2,3}", version), "Check project version")
    return f'''"AppBuild"
{{
    "AppID" "{app}"
    "Desc" "LittleVillage {version} Windows x64 preview"
    "Preview" "1"
    "ContentRoot" "..\\content"
    "BuildOutput" "..\\output"
    "Depots"
    {{
        "{depot}"
        {{
            "FileMapping"
            {{
                "LocalPath" "{EXE}"
                "DepotPath" "."
                "Recursive" "0"
            }}
        }}
    }}
}}
'''


def regular(path, directory=False):
    mode = path.lstat()
    require(not (getattr(mode, "st_file_attributes", 0) & stat.FILE_ATTRIBUTE_REPARSE_POINT)
            and (stat.S_ISDIR(mode.st_mode) if directory else stat.S_ISREG(mode.st_mode)),
            "Expected a regular file/directory (no links): " + str(path))


def content_file(folder):
    regular(folder, True)
    require([item.name for item in folder.iterdir()] == [EXE], "Source folder must contain only " + EXE)
    regular(folder / EXE)
    return folder / EXE


def digest(path):
    checksum = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(block)
    return checksum.hexdigest()


def report(path, app, depot, version):
    ids(app, depot)
    return {"app_id": app, "depot_id": depot, "version": version, "preview": True,
            "windows_launch": EXE, "resources": inventory(path, version, embedded=True),
            "bytes": path.stat().st_size, "sha256": digest(path)}


def verify(folder, version):
    regular(folder, True)
    regular(folder / MANIFEST)
    data = json.loads((folder / MANIFEST).read_text(encoding="utf-8"))
    require(isinstance(data, dict), "Invalid manifest")
    app, depot = data.get("app_id"), data.get("depot_id")
    ids(app, depot)
    script = folder / "scripts" / f"app_build_{app}.vdf"
    regular(script.parent, True)
    regular(script)
    require(list(script.parent.iterdir()) == [script], "Expected one preview VDF")
    require(script.read_text(encoding="utf-8") == preview(app, depot, version), "Unexpected VDF changes")
    require(data == report(content_file(folder / "content"), app, depot, version), "Content changed")
    return data


def stage(source, destination, app, depot, version):
    path = content_file(source)
    data = report(path, app, depot, version)
    require(not destination.resolve().is_relative_to(PROJECT)
            and not destination.resolve().is_relative_to(source.resolve()), "Choose a new folder outside the project and export")
    destination.mkdir(exist_ok=False)
    try:
        for sub in ("content", "output", "scripts"):
            (destination / sub).mkdir()
        shutil.copyfile(path, destination / "content" / EXE)
        (destination / MANIFEST).write_text(json.dumps(data, indent=2), encoding="utf-8")
        (destination / "scripts" / f"app_build_{app}.vdf").write_text(preview(app, depot, version), encoding="utf-8")
        return verify(destination, version)
    except BaseException:
        # Only remove the new directory created by this invocation.
        shutil.rmtree(destination)
        raise


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--check-project", action="store_true")
    group.add_argument("--check-pack", type=Path)
    group.add_argument("--stage", type=Path, metavar="EXPORT_DIRECTORY")
    group.add_argument("--verify", type=Path, metavar="PREVIEW_DIRECTORY")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--app-id")
    parser.add_argument("--depot-id")
    args = parser.parse_args()
    try:
        version = project_version()
        extra = (args.output, args.app_id, args.depot_id)
        if args.stage:
            require(all(extra), "Staging needs --output, --app-id and --depot-id")
            result = stage(args.stage, *extra, version)
        else:
            require(not any(extra), "Extra parameters apply only to --stage")
            if args.verify:
                result = verify(args.verify, version)
            elif args.check_pack:
                result = {"version": version, "resources": inventory(args.check_pack, version)}
            else:
                result = {"version": version, "preset": "Windows x86_64"}
        print("Offline check OK (no Steam connection or upload)", json.dumps(result))
    except (OSError, ValueError, struct.error) as error:
        print("Preflight failed:", error, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
