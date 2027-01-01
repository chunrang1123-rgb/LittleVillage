"""Package the verified Godot year replay and its log as a chaptered MP4.

Requires ffmpeg and ffprobe. The source is a 15 fps Godot MJPEG AVI with
stereo PCM. Trim immediate returns to the farm before a staged travel cut.
Only complete video frames and corresponding audio samples are removed.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess
import tempfile

FPS = 15
# Absolute day, chapter title, number of transition frames to omit *before* it.
VISITS = [
    (1, "봄 1일  ·  강아지와 첫 농사", 0),
    (7, "봄 7일  ·  꽃길과 바람개비", 0),
    (11, "봄 11일  ·  달항아리 빚기", 5),
    (14, "춘분  ·  할머니의 냉이전", 9),
    (21, "봄 21일  ·  탁구", 0),
    (26, "봄 26일  ·  철봉", 8),
    (29, "여름  ·  물가에서 한나절", 8),
    (30, "여름 2일  ·  방파제 원투낚시", 0),
    (35, "여름 7일  ·  계곡 물수제비", 3),
    (38, "여름 10일  ·  공원 자유투", 5),
    (46, "여름 18일  ·  복숭아와 닭장 돌보기", 8),
    (52, "여름 24일  ·  배드민턴", 0),
    (57, "가을  ·  고갯길에 단풍 들면", 8),
    (63, "가을 7일  ·  낙엽 속 다람쥐", 0),
    (68, "가을 12일  ·  저수지 루어낚시", 5),
    (74, "가을 18일  ·  사과 수확과 거름 만들기", 3),
    (76, "가을 20일  ·  볼링", 0),
    (82, "가을 26일  ·  감자밭 두더지", 8),
    (85, "겨울  ·  눈 내린 마당", 9),
    (87, "겨울 3일  ·  하늘 자전거", 0),
    (91, "겨울 7일  ·  눈사람과 눈싸움", 8),
    (98, "동지 아침  ·  계곡 견지낚시", 5),
    (98, "동지 저녁  ·  툇마루 팥죽", 3),
    (104, "겨울 20일  ·  당구", 6),
    (108, "겨울 24일  ·  오목", 8),
    (112, "겨울 28일  ·  노래방에서 보낸 한 해의 끝", 8),
    (113, "다시 봄  ·  아기 사방신과 첫인사", 0),
]

def edit(log):
    match = re.search(r"YEAR REPLAY (\d+) checks, 0 failures, (\d+) frames", log)
    if not match or re.search(r"^(?:FAIL|SCRIPT ERROR|ERROR:)", log, re.M):
        raise ValueError("Verify the replay before encoding")
    frames = int(match[2])
    dates = [(0, 1)] + [(int(t), int(day)) for t, day in re.findall(r"^DATE (\d+) (\d+) ", log, re.M)]
    if [d for _, d in dates] != [d for d, _, _ in VISITS]:
        raise ValueError("The replay itinerary has changed")
    removed = 0
    skips, titles = [], []
    for (start, _), (_, label, gap) in zip(dates, VISITS):
        if gap:
            skips.append(f"between(n,{start-gap},{start-1})")
            removed += gap
        titles.append((start-removed, label))
    total = frames - removed
    metadata = [";FFMETADATA1", "title=LittleVillage  ·  솔내마을에서 보낸 1년"]
    for (start, label), (end, _) in zip(titles, titles[1:]+[(total,"")]):
        metadata.extend(("[CHAPTER]",f"TIMEBASE=1/{FPS}",f"START={start}",f"END={end}","title="+label))
        print(f"{start//(60*FPS):02d}:{start//FPS%60:02d}  {label}")
    return frames, total, "not("+"+".join(skips)+")", "\n".join(metadata)+"\n"

def probe(path):
    return json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-show_chapters", "-of", "json", str(path)]))

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("avi","log","output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    if args.output.exists():
        raise FileExistsError(args.output)
    frames, total, keep, metadata = edit(args.log.read_text(encoding="utf-8"))
    streams = probe(args.avi)["streams"]
    v = next(s for s in streams if s["codec_type"]=="video")
    a = next(s for s in streams if s["codec_type"]=="audio")
    hz = int(a["sample_rate"])
    if v["r_frame_rate"]!="15/1" or int(v["nb_frames"])<frames or hz%FPS or v["width"]*9!=v["height"]*16:
        raise ValueError("Expected a complete 16:9 year replay at 15 fps")
    samples = hz//FPS
    tail = total/FPS-0.83
    vf = (f"trim=end_frame={frames},select='{keep}',setpts=N/({FPS}*TB),"
          "scale=1280:720:in_range=auto:out_range=tv:out_color_matrix=bt709:flags=lanczos,"
          f"format=yuv420p,setsar=1,fade=out:st={tail:.3f}:d=0.8")
    af = (f"atrim=end_sample={frames*samples},asetnsamples=n={samples}:p=0,"
          f"aselect='{keep}',asetpts=N/SR/TB,afade=in:st=0:d=0.20,afade=out:st={tail:.3f}:d=0.8")
    with tempfile.TemporaryDirectory() as folder:
        meta = Path(folder)/"year.ffmeta"
        meta.write_text(metadata,encoding="utf-8")
        subprocess.run([
            "ffmpeg","-nostdin","-n","-v","error","-xerror","-threads","3","-filter_threads","2",
            "-i",str(args.avi),"-f","ffmetadata","-i",str(meta),"-map","0:v:0","-map","0:a:0",
            "-map_metadata","1","-map_chapters","1","-vf",vf,"-af",af,
            "-color_range","tv","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709",
            "-c:v","libx264","-threads","4","-preset","veryfast","-profile:v","baseline","-level:v","3.1",
            "-bf","0","-refs","2","-g","30","-keyint_min","15","-r:v",str(FPS),"-fps_mode","cfr","-video_track_timescale","24000",
            "-crf","20","-maxrate","2600k","-bufsize","5200k","-c:a","aac","-profile:a","aac_low",
            "-ar","44100","-ac","2","-b:a","112k","-movflags","+faststart","-brand","mp42",str(args.output)
        ], check=True)
    result=probe(args.output)
    video,audio=result["streams"][:2]
    if (len(result["chapters"])!=len(VISITS) or int(video["nb_frames"])!=total
            or abs(float(audio["duration"])-total/FPS)>0.05):
        raise ValueError("Chapter, frame count or audio sync error")
    subprocess.run(["ffmpeg","-nostdin","-xerror","-loglevel","error","-i",str(args.output),"-f","null","-"],check=True)
    print(f"Checked {total} frames, {len(VISITS)} chapters, {total/FPS:.2f} seconds")

if __name__ == "__main__":
    main()
