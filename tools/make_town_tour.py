"""Extract the 17 workplaces and the adjoining courtyards from the chaptered film."""
from pathlib import Path
import argparse
import json
import subprocess
import tempfile

# Inclusive first chapter, exclusive boundary. Preserve the route within a visit.
VISITS=[
    ("3년 차","솔내병원","경찰서"),
    ("3년 차","경찰서","기와집"),
    ("2년 차","오늘의 장날 소식","중앙시장 좌판"),
    ("4년 차","동네 마트","마당의 가마솥"),
    ("5년 차","솔내초등학교","잣나무집"),
    ("6년 차","솔내치킨","햇살 드는 집"),
    ("7년 차","마당의 가마솥","바닷길 끝집"),
    ("3년 차","기와집","달비연못에 드리운 낚싯줄")
]
FPS=15

def probe(path):
    return json.loads(subprocess.check_output(['ffprobe','-v','error','-show_streams','-show_chapters','-of','json',path]))

def extract(movie,out):
    metadata=probe(movie)
    chapters={c["tags"]["title"]:round(float(c["start_time"])*FPS) for c in metadata['chapters']}
    with tempfile.TemporaryDirectory() as folder:
        prefix=Path(folder)
        clips=[]
        frames=0
        for i,(year,first,until) in enumerate(VISITS):
            a,b=[chapters[year+"  ·  "+s] for s in (first,until)]
            # Keep the exchange with the constable. The three-round work shift
            # that follows is in the full-length version.
            if first=="경찰서":b=a+115
            length=(b-a)/FPS
            print(f'{frames/FPS:6.2f}   {first}   {length:.2f}',flush=True)
            frames+=b-a
            clip=prefix/f'{i}.mkv'
            subprocess.run(['ffmpeg','-y','-v','error','-nostdin','-threads','2','-ss',str(a/FPS),'-i',movie,'-t',str(length),
                 '-map','0:v','-map','0:a','-map_metadata','-1','-map_chapters','-1',
                 '-af',f'afade=t=in:d=0.08,afade=t=out:st={length-.10}:d=0.09',
                 '-c:v','ffv1','-threads','2','-c:a','pcm_s16le',clip],check=True)
            clips.append(f"file '{clip}'\nduration {length:.9f}\n")
        listing=prefix/'cuts.ffconcat'
        listing.write_text('ffconcat version 1.0\n'+''.join(clips))
        args=['ffmpeg','-v','error','-y','-nostdin','-threads','2','-f','concat','-safe','0','-i',listing,
              '-map','0:v','-t',str(frames/FPS),'-c:v','libx264','-preset','fast','-threads','3','-profile:v','main','-level:v','3.1',
              '-r',str(FPS),'-g','30','-pix_fmt','yuv420p','-b:v',f'{int(73200*FPS/frames)-64}k','-passlogfile',str(prefix/'pass')]
        subprocess.run(args+['-pass','1','-an','-f','null','-'],check=True)
        subprocess.run(args+['-pass','2','-map','0:a','-c:a','aac','-b:a','64k','-ac','2','-ar','44100',
                             '-movflags','+faststart','-brand','mp42',out],check=True)
        v,a=probe(out)['streams']
        assert int(v['nb_frames'])==frames and abs(float(a['duration'])-float(v['duration']))<.08
        subprocess.run(['ffmpeg','-v','error','-xerror','-threads','2','-i',out,'-f','null','-'],check=True)
        print('Frames',frames,'Size',out.stat().st_size)
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('movie',type=Path)
    parser.add_argument('out',type=Path)
    opt=parser.parse_args()
    extract(opt.movie,opt.out)
