"""Cut verified Godot diary recordings into a chaptered film plus compact annual files.

Provide a working directory with y34_{11,12,2,3,4}.avi and logs of those
names, recorded by record_life.gd at 15 fps. For a continuous first-year
recording use y34_1.avi instead of the two cuts. The program never touches
game saves and refuses to overwrite a deliverable. Requires ffmpeg/ffprobe.
"""
import argparse
import json
import re
import subprocess
from pathlib import Path

FPS = 15
SEASONS = {
    1: "처음 만난 식구들", 5: "마을 마트와 첫 개간", 25: "오일장과 경찰서",
    29: "방파제와 계곡", 33: "닭장 짓기", 48: "철망 수리와 우사",
    57: "사과 수확과 저수지", 85: "눈싸움과 동지팥죽",
    113: "가게 인수와 혼례", 148: "우리 집 증축", 160: "통발과 달숨섬",
    169: "아이의 발걸음", 197: "열 가지 가축",
    225: "두 아이와 봄나물", 241: "백년산삼과 광산", 242: "백호의 시련",
    253: "들판으로", 260: "고랭지 농장과 오일장", 281: "황금 다람쥐와 납품",
    309: "겨울의 마을 일자리", 326: "표고버섯밥과 산삼차", 337: "다시 봄",
}


def run(*args):
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-xerror", *args], check=True)


def read_part(folder, index):
    log = (folder / f"y34_{index}.log").read_text(encoding="utf-8")
    end = re.search(r"YEAR REPLAY (\d+) checks, 0 failures, (\d+) frames", log)
    if not end or re.search(r"^(?:FAIL|SCRIPT ERROR|ERROR:)", log, re.M):
        raise ValueError(f"Unverified recording {index}")
    n = int(end[2])
    entries = {}
    for frame, day in re.findall(r"^MARK (\d+) (\d+) ", log, re.M):
        if int(day) in SEASONS:
            entries.setdefault(int(day), int(frame))
    if index in (1, 11):
        entries[1] = 0
    clip = folder / f"clip34_{index}.mp4"
    if not clip.is_file():
        run("-threads", "2", "-i", folder / f"y34_{index}.avi", "-t", str(n / FPS),
            "-map", "0:v:0", "-map", "0:a:0", "-filter_threads", "1",
            "-vf", "scale=iw:ih:in_range=full:out_range=tv,format=yuv420p,setsar=1", "-color_range", "tv", "-c:v", "libx264", "-profile:v", "main",
            "-level", "3.1", "-threads", "2", "-preset", "veryfast", "-crf", "21",
            "-maxrate", "630k", "-bufsize", "1050k", "-g", "30", "-r", "15",
            "-af", "aresample=async=1:first_pts=0", "-ar", "48000", "-ac", "2",
            "-c:a", "aac", "-b:a", "64k", "-movflags", "+faststart", "-brand", "mp42", clip)
    verify(clip, n, False)
    return clip, n, entries


def verify(path, frames, decode=True):
    info = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-of", "json",
                                                "-show_streams", "-show_chapters", path]))
    v, a = info["streams"][:2]
    assert v["codec_name"] == "h264" and v["pix_fmt"] == "yuv420p"
    assert a["codec_name"] == "aac" and abs(float(a["duration"]) - float(v["duration"])) < 0.22
    assert abs(int(v["nb_frames"]) - frames) <= 1, (path, v["nb_frames"], frames)
    if decode:
        assert info["chapters"]
        run("-threads", "2", "-i", path, "-map", "0:v", "-map", "0:a", "-f", "null", "-")
        print(path.name, frames, len(info["chapters"]), path.stat().st_size, flush=True)


def build(folder, output, name, parts, compact):
    dst = output / (name + ".mp4")
    if dst.exists():
        raise FileExistsError(dst)
    listing = folder / (name + ".ffconcat")
    meta = folder / (name + ".ffmeta")
    entries = []
    total = 0
    with listing.open("w", encoding="utf-8") as fout:
        fout.write("ffconcat version 1.0\n")
        for clip, frames, marks in parts:
            fout.write(f"file {clip.name}\nduration {frames/FPS:.6f}\n")
            entries.extend((pos + total, d) for d, pos in marks.items())
            total += frames
    entries.sort()
    ends = [n for n, _ in entries[1:]] + [total]
    with meta.open("w", encoding="utf-8") as fout:
        fout.write(";FFMETADATA1\ntitle=솔내마을에서 보낸 세 해\nartist=LittleVillage\n")
        for (start, day), stop in zip(entries, ends):
            y = (day-1)//112 + 1
            title = f"{y}년 차 · {SEASONS[day]}" if y <= 3 else SEASONS[day]
            fout.write(f"[CHAPTER]\nTIMEBASE=1/{FPS}\nSTART={start}\nEND={stop}\ntitle={title}\n")
    enc = ["-c:v", "copy"]
    if compact:
        enc = ["-c:v", "libx264", "-threads", "2", "-preset", "veryfast", "-profile:v", "main",
               "-b:v", "244k", "-maxrate", "550k", "-bufsize", "1100k", "-g", "30",
               "-filter_threads", "1", "-vf", "scale=640:360:flags=lanczos,setsar=1,format=yuv420p",
               "-r", str(FPS)]
    run("-n", "-threads", "2", "-f", "concat", "-safe", "0", "-i", listing,
        "-i", meta, "-map", "0:v:0", "-map", "0:a:0", "-map_metadata", "1",
        "-map_chapters", "1", *enc, "-af", "aresample=async=1:first_pts=0", "-ar", "48000",
        "-c:a", "aac", "-ac", "2", "-b:a", "56k" if compact else "80k", "-brand", "mp42",
        "-movflags", "+faststart", "-t", str(total/FPS), dst)
    verify(dst, total)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    first = [11, 12] if (args.folder / "y34_11.log").exists() else [1]
    years = [[read_part(args.folder, k) for k in ks] for ks in [first, [2], [3, 4]]]
    build(args.folder, args.output, "LV34_ThreeYears", sum(years, []), False)
    for y, parts in enumerate(years, 1):
        build(args.folder, args.output, f"LV34_Year{y}", parts, True)


if __name__ == "__main__":
    main()
