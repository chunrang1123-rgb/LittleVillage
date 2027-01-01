extends RefCounted
## Each teller knows one half of a place legend. Listening order does not matter.
const TITLES:=["세 번 울린 산종","돌이 기다린 해","물에 잠긴 분교"]
const TELLERS:=[["hill_0","backmountain"],["hill_2","coast"],["hill_3","reservoir"]]
const NAMES:=[["역전집 순덕 · 간이역 길","산지기 · 마을 뒷산"],["물새를 보는 나래 · 여울다리","해변지기 · 동해"],["숲지기 강우 · 찻집 길","댐 관리인 · 호숫가"]]
const WHISPERS:=[
	["구렁이한테서 꿩을 구한 나그네 얘기 들었어? 뒷산 샛길 위에 빈 종각이 있지.","밤이 오면 꿩이 종을 울려 길손을 구했대. 해 질 무렵 세 번, 띄엄띄엄."],
	["동해 북쪽 끝에 촛대 모양 돌이 있어요. 매일 아침 수평선만 바라본대요.","아홉 시가 되기 전이면 돼. 촛대 밑에서 빛을 따라가 봐. 왼쪽부터야."],
	["물이 차기 전엔 저수지 북서쪽에 분교가 있었지요. 운동장 느티나무가 컸어요.","수업이 끝나는 오후에 물가를 봐요. 파란 종은 돌고 돌아 집을 찾아오지요."]]
const WHERE:=["마을 뒷산  ·  도깨비 동쪽, 북쪽 숲 사이 오솔길","동해 바닷가  ·  갯바위 북쪽 모래 끝","호수와 댐  ·  북쪽 기슭 서편"]
const TIMES:=["17시부터 23시 전까지","06시부터 09시 전까지","14시부터 19시 전까지"]
const LANDS:=["backmountain","coast","reservoir"]
const POINTS:=[Vector2(339,103),Vector2(411,68),Vector2(225,85)]
const RANGE:=[[1020,1380],[360,540],[840,1140]]
const ENDINGS:=[
	"빈 종각에서 세 번째 종이 울리자, 길 잃은 꿩 가족이 함께 숲으로 돌아갔다.",
	"파도에 비친 두 가닥의 아침빛이 촛대 끝에서 다시 만났다.",
	"물밑에서 번진 종소리에 옛 동무들이 하나둘, 둑 위에 모여들었다."]
const GIFTS:=["꿩 깃 책갈피","새벽빛 책갈피","푸른 종 책갈피"]
var clues:=[0,0,0]
var recent:=0

func tell(key:String)->String:
	for i in 3:
		var n:int=TELLERS[i].find(key)
		if n<0:continue
		if clues[i]&(1<<n):return ""
		recent=i
		clues[i]|=1<<n
		return WHISPERS[i][n]
	return ""

func knows(f,i:int)->bool:
	return clues[i]==3 or (i==2 and clues[i] in [1,2] and (f.dives.masks[4]&4)!=0)

func nearby(f,id:String,p:Vector2)->int:
	var i:=LANDS.find(id)
	if i<0 or not knows(f,i) or p.distance_to(POINTS[i])>37:return -1
	return i

func ready(f,id:String,p:Vector2,i:int)->bool:
	return nearby(f,id,p)==i and f.minute_of_day>=RANGE[i][0] and f.minute_of_day<RANGE[i][1]

func seal(f,id:String,p:Vector2,i:int)->bool:
	if i<0 or i>=3 or not ready(f,id,p,i):return false
	clues[i]=7
	recent=i
	f.train_class("forest" if i==0 else "water",2)
	f.vitals.recover(10,4,8)
	return true

func snapshot()->Dictionary:
	if clues.max()==0:return {}
	return {"clues":clues.duplicate(),"recent":recent}

func restore(d:Variant,_day:int)->bool:
	if not d is Dictionary or d.size()!=2 or not d.get("clues") is Array or d.clues.size()!=3:return false
	if not (d.get("recent") is int or d.get("recent") is float) or not is_finite(d.recent) or d.recent!=floorf(d.recent) or int(d.recent) not in [0,1,2]:return false
	for n in d.clues:
		if not (n is float or n is int) or not is_finite(n) or n!=floorf(n) or int(n) not in [0,1,2,3,7]:return false
	if d.clues[int(d.recent)]==0:return false
	for i in 3:clues[i]=int(d.clues[i])
	recent=int(d.recent)
	return true
