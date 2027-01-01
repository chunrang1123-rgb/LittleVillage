"""Caption actual Godot footage without covering gameplay. See docs/개발관리/일터의_하루_044.md."""
import argparse
from pathlib import Path
import json
import re
import subprocess as sp
import tempfile
import wave
from make_year_movie import VISITS

FPS=15
RATE=48000
# Original visits are named by the game. Short subtitles describe a landmark
# or point out the action, leaving the game's own Korean dialogue unobscured.
NOTES={
    "면사무소":"왼쪽 민원 창구와 2층 마을 기록실", "우체국":"오른쪽 창구에서 소포 분류를 돕는 일",
    "농협":"모종을 나누는 창구와 수매용 저울", "솔내병원":"외래 대기실에서 병동을 지나 3층 찻방까지",
    "소방서":"다음 출동을 앞두고 호스를 손보는 대원", "경찰서":"귀가를 돕는 경찰관과 분실물 민원 한 시간",
    "동네 마트":"채소부터 그릇과 학용품까지", "철물점":"나뭇결을 고르고 연장을 쥐어 보는 곳",
    "편의점":"도시락과 삼각김밥이 놓인 진열대", "솔내초등학교":"콩잎을 그려 넣은 관찰 일지",
    "햇살유치원":"아이들이 그린 우리 마을", "기와집":"떡살을 꺼내 둔 할머니 댁",
    "고갯마루집":"마당엔 가마솥, 방 안에는 맷돌", "돌담찌개":"장독 선반과 낮은 밥상",
    "솔바람 카페":"창가 책장과 차 한 잔", "산골반점":"양파 볶는 냄새와 배달 철가방",
    "빨간 지붕집":"누비옷을 깁는 이웃의 집", "중앙시장 좌판":"옥수수 찌는 상인이 들려주는 이야기",
    "장독대 옆집":"장 담그는 이웃의 손맛", "달비연못에 드리운 낚싯줄":"입질을 기다렸다가 줄을 감는다",
    "갱등 너머의 바위령":"구리와 철을 캐고 바위령과 맞서다", "봉인석 속 어둑시니":"한 수씩 주고받는 설화 전투",
    "붉은 가마터의 불마노":"지하 19층에서 찾은 두 광맥", "마당의 가마솥":"담장 너머로 퍼지는 점심 냄새",
}
STYLES="""[Script Info]
ScriptType: v4.00+
PlayResX: 960
PlayResY: 600
ScaledBorderAndShadow: yes
[V4+ Styles]
Format: Name,Fontname,Fontsize,PrimaryColour,SecondaryColour,OutlineColour,BackColour,Bold,Italic,Underline,StrikeOut,ScaleX,ScaleY,Spacing,Angle,BorderStyle,Outline,Shadow,Alignment,MarginL,MarginR,MarginV,Encoding
Style: yr,Noto Sans CJK KR,27,&H0084DAFF,&H0,&H0,&H0,-1,0,0,0,100,100,0,0,1,0,0,4,24,0,0,1
Style: head,Noto Sans CJK KR,28,&H00E1F7FF,&H0,&H0,&H0,-1,0,0,0,100,100,0,0,1,0,0,4,141,0,0,1
Style: tail,Noto Sans CJK KR,23,&H00D3DBB8,&H0,&H0,&H0,0,0,0,0,100,100,0,0,1,0,0,6,0,22,0,1
[Events]
Format: Layer,Start,End,Style,Name,MarginL,MarginR,MarginV,Effect,Text
"""

def run(*args):
    sp.run(['ffmpeg','-nostdin','-y','-loglevel','error','-xerror','-threads','2','-filter_threads','2',*map(str,args)],check=True)

def stamp(n):
    x=round(n*100/FPS)
    return f"{x//360000}:{x//6000%60:02d}:{x//100%60:02d}.{x%100:02d}"

def get_marks(data,frames):
    rows=[(int(f),int(y),name.strip()) for f,y,name in re.findall(r'^MARK (\d+)\s+(\d+)년 차\s+·\s+(.+)$',data,re.M) if int(f)<frames]
    if not rows:
        dates=[(0,1)]+[(int(f),int(d)) for f,d in re.findall(r'^DATE (\d+) (\d+) ',data,re.M)]
        assert [d for _,d in dates]==[d for d,_,_ in VISITS]
        rows=[(f,1 if d<=112 else 2,n) for (f,d),(_,n,_) in zip(dates,VISITS) if f<frames]
        rows[0]=(0,1,"새 게임  ·  강아지와 첫 농사")
        for check, label in (("봄비로 물을 먹은 텃밭", "비 오는 날  ·  나무밭에 묘목 심기"),
                             ("수확한 당근", "첫 수확  ·  마을 장보기")):
            match=re.search(rf'^YEAR (\d+)  \d+  {check}',data,re.M)
            if match and int(match[1])<frames: rows.append((int(match[1]),1,label))
    assert rows and rows[0][0]==0
    return sorted(rows)

def encode(src,log,out,stop=None):
    data=log.read_text(encoding='utf-8')
    if stop is None:
        complete=re.search(r'YEAR REPLAY (\d+) checks, 0 failures, (\d+) frames',data)
        assert complete and 'Done recording movie' in data
        stop=int(complete[2])
    else:
        assert re.search(rf'^YEAR {stop}  \d+  (?:\d+년 차 저장과 복원|닭장에서 가져온 분뇨로 퇴비 만들기)  true$',data,re.M)
    assert not re.search(r'^(?:FAIL|SCRIPT ERROR|ERROR:)',data,re.M)
    rows=get_marks(data,stop)
    sub=STYLES
    spring='새 게임  /  강아지와 고양이' in data
    tail='솔내마을    /    첫해의 기록' if spring else '솔내마을    /    열 해의 기록'
    for (f,y,name),(end,*_) in zip(rows,rows[1:]+[(stop,)]):
        for style,label in [('yr',f'{y}년 차'),('head',name),('tail',NOTES.get(name,tail))]:
            x={'yr':24,'head':141,'tail':938}[style]
            sub+=f'Dialogue: 0,{stamp(f)},{stamp(end)},{style},,0,0,0,,{{\\pos({x},570)}}{label}\n'
    length=stop/FPS
    with tempfile.TemporaryDirectory() as d:
        caption=Path(d)/'chapters.ass'
        caption.write_text(sub,encoding='utf-8')
        filt=(f'scale=960:540:in_range=full:out_range=tv:flags=lanczos,format=yuv420p,setsar=1,'
              'pad=960:600:0:0:color=0x142D32,drawbox=x=0:y=540:w=iw:h=2:color=0x88B494:t=fill,'
              'drawbox=x=113:y=559:w=2:h=22:color=0x527169:t=fill,ass='+str(caption))
        run('-i',src,'-map','0:v:0','-frames:v',stop,'-vf',filt,'-c:v','libx264','-threads',3,'-preset','fast',
            '-profile:v','main','-level:v','3.1','-pix_fmt','yuv420p','-crf','24','-maxrate','940k','-bufsize','1600k',
            '-g',30,'-r',FPS,'-fps_mode','cfr','-an',out.with_suffix('.mp4'))
        run('-i',src,'-map','0:a:0','-vn','-af',f'atrim=end_sample={stop*RATE//FPS},afade=t=in:d=0.1,afade=t=out:st={length-.16}:d=0.15',
            '-ac',2,'-ar',RATE,'-c:a','pcm_s16le',out.with_suffix('.wav'))
    out.with_suffix('.json').write_text(json.dumps([stop,rows],ensure_ascii=False),encoding='utf-8')
    print(out,stop,length,len(rows))

def merge(parts,out):
    total=0
    chapters=[]
    with tempfile.TemporaryDirectory() as d:
        work=Path(d)
        videos=work/'video.ffconcat'
        videos.write_text('ffconcat version 1.0\n'+''.join("file '"+str(p.with_suffix('.mp4').resolve()).replace("'","'\\''")+"'\n" for p in parts))
        with wave.open(str(work/'sound.wav'),'wb') as dst:
            dst.setparams((2,2,RATE,0,'NONE','not compressed'))
            for part in parts:
                frames,rows=json.loads(part.with_suffix('.json').read_text(encoding='utf-8'))
                chapters.extend((total+f,y,t) for f,y,t in rows)
                total+=frames
                with wave.open(str(part.with_suffix('.wav')),'rb') as src:
                    assert src.getnframes()==frames*RATE//FPS and src.getframerate()==RATE
                    dst.writeframes(src.readframes(src.getnframes()))
        title='솔내마을에서 보낸 십 년' if max(y for _,y,_ in chapters)==10 else '첫해의 생활과 두 번째 봄'
        meta=f';FFMETADATA1\ntitle=LittleVillage  ·  {title}\n'
        for (start,y,t),(end,*_) in zip(chapters,chapters[1:]+[(total,)]):
            print(stamp(start),y,t)
            meta+=f'[CHAPTER]\nTIMEBASE=1/{FPS}\nSTART={start}\nEND={end}\ntitle={y}년 차  ·  {t}\n'
        (work/'chapters.txt').write_text(meta,encoding='utf-8')
        run('-f','concat','-safe',0,'-i',videos,'-i',work/'sound.wav','-i',work/'chapters.txt','-map','0:v','-map','1:a',
            '-map_metadata',2,'-map_chapters',2,'-c:v','copy','-c:a','aac','-b:a','80k','-ar',44100,'-movflags','+faststart','-brand','mp42',out)
    probe=json.loads(sp.check_output(['ffprobe','-v','error','-show_streams','-show_chapters','-of','json',out]))
    v,a=probe['streams'][:2]
    assert len(probe['chapters'])==len(chapters) and int(v['nb_frames'])==total
    assert v['codec_name']=='h264' and v['pix_fmt']=='yuv420p' and a['codec_name']=='aac'
    assert abs(float(v['duration'])-float(a['duration']))<.08
    run('-i',out,'-f','null','-')
    print(total,v['duration'],out.stat().st_size)

if __name__=='__main__':
    arg=argparse.ArgumentParser(description=__doc__)
    arg.add_argument('out',type=Path)
    arg.add_argument('inputs',nargs='+',type=Path)
    arg.add_argument('--stop',type=int)
    options=arg.parse_args()
    if options.inputs[0].suffix=='.avi':
        encode(*options.inputs,options.out,options.stop)
    else:
        merge(options.inputs,options.out)
