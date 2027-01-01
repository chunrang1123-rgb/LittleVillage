"""Offline LittleVillage press-kit checker. Uses ffprobe and ffmpeg only.
Dimensions, codecs and filenames are the house export profile. This cannot
verify rights, platform approval or that a picture depicts actual gameplay.
"""
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import sys
from fractions import Fraction

SIZES = {
    "Store/Header.png": (920, 430),
    "Store/Small.png": (462, 174),
    "Store/Main.png": (1232, 706),
    "Store/Vertical.png": (748, 896),
    "Store/Page_1438x810.png": (1438, 810),
    "Library/Capsule.png": (600, 900),
    "Library/Hero_3840x1240.png": (3840, 1240),
    "Library/Header.png": (920, 430),
    "Library/Logo.png": (1280, 277),
    "Icons/App.jpg": (184, 184),
    "Icons/Shortcut.png": (256, 256),
    "Event/Cover_800x450.png": (800, 450),
    "Event/Header_1920x622.png": (1920, 622),
}


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def streams(path):
    # Only inspect regular local kit files, never open streams or playlists.
    require(path.is_file() and not path.is_symlink(), f"Missing {path.name}")
    info = subprocess.check_output([
        "ffprobe", "-v", "error", "-protocol_whitelist", "file",
        "-of", "json", "-show_streams", str(path)], timeout=30)
    return json.loads(info)["streams"]


def still(path, shape):
    video, = streams(path)
    want = "png" if path.suffix.lower() == ".png" else "mjpeg"
    require(video["codec_name"] == want and (video["width"],video["height"]) == shape,
            f"Expected {want} at {shape} for {path.name}")
    if path.name == "Logo.png":
        require(video["pix_fmt"] == "rgba", "Export the wordmark with an alpha channel")


def check(kit):
    for name, dims in SIZES.items():
        still(kit / name, dims)
    shots = sorted(p for p in (kit / "Screens").iterdir() if p.suffix.lower() in (".jpg", ".png"))
    require(len(shots) >= 5, "Five different gameplay screenshots are needed")
    for shot in shots:
        still(shot, (1920, 1080))
    require(len({hashlib.sha256(p.read_bytes()).digest() for p in shots}) == len(shots),
            "Duplicate screenshot")
    film = kit / "Trailer" / "LittleVillage_Gameplay_KO.mp4"
    v, a = streams(film)
    require(v["codec_name"] == "h264" and (v["width"],v["height"]) == (1920,1080)
            and v["pix_fmt"] == "yuv420p" and Fraction(v["avg_frame_rate"]) == 30, "Video profile")
    require(a["codec_name"] == "aac" and a["sample_rate"] == "48000"
            and abs(float(a["duration"])-float(v["duration"])) < .08, "Audio or duration")
    subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-protocol_whitelist", "file",
                    "-threads", "2", "-i", str(film), "-f", "null", "-"], check=True, timeout=180)
    print(f"PASS {len(SIZES)} graphics, {len(shots)} screens, {float(v['duration']):.2f}s 1080p30 AVC/AAC")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    try:
        check(parser.parse_args().folder.resolve())
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as exc:
        sys.exit(f"Media verification failed: {exc}")
