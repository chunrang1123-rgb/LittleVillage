extends RefCounted
## An entry records a day of work, never experience points or calendar time.
## Up to four work days and two different days of service each week.
const GOAL:=918
const SHARES:=150
const IDS:=["forest","hunt","farm","ranch","water","dive","mine","dungeon"]
const RANKS:=["새로 온 이웃","손발 맞는 이웃","동네 일꾼","마을의 기둥","솔내의 어른"]
const EVENTS:=[
	["못자리 볍씨 나누기","아랫집 장독대에 꽃 심기","논두렁 물꼬 터 주기","비 오기 전 모판 나르기"],
	["밭고랑 그늘막 달기","개울 징검다리 놓기","장마에 무너진 담 고치기","어르신들께 수박 나르기"],
	["고추 말릴 멍석 펴기","밤송이 줍고 마당 쓸기","볏짚 묶어 나르기","들깨 털고 이웃과 나누기"],
	["장작 쪼개 아랫집 가기","눈길에 모래 뿌리기","얼어붙은 수도 녹이기","회관에서 만두 빚기"]]
const GIFTS:=["carrot_seed","feed","rice_ball"]
const NAMES:=["당근 씨앗","사료","주먹밥"]
var work:=0
var help:=0
var last:=0
var actions:=0
var mask:=0
var worked:=0
var shared:=0
var this_work:=0
var this_help:=0
var shift:=0
var parcel:=0
var memory:=0
var feast:=0

static func week(day:int)->int:
	return (day-1)/7 if day>0 else -1

func score()->int:
	return work+help+memory

func rank()->int:
	return 4 if feast else (3 if score()>=460 and help>=64 else (2 if score()>=120 and help>=16 else int(score()>=24 and help>=4)))

func count(day:int,local:bool)->int:
	if week(last)!=week(day):return 0
	return this_help if local else this_work

func _start(day:int)->bool:
	if day<1 or day<last:return false
	if week(last)!=week(day):
		this_work=0
		this_help=0
	if last!=day:
		last=day
		actions=0
		mask=0
	return true

func record(day:int,id:String)->void:
	var i:=IDS.find(id)
	if i<0 or not _start(day) or worked==day or this_work>=4:return
	actions+=1
	mask|=1<<i
	if actions>=3 or (mask & (mask-1))!=0:
		work+=1
		this_work+=1
		worked=day

func neighbor(day:int)->void:
	if not _start(day) or shared==day or this_help>=2:return
	shared=day
	help+=1
	this_help+=1

func task(day:int)->String:
	return EVENTS[((day-1)/28)%4][(week(day)+(day-1)%7)%4]

func conditions(f)->Array:
	var mastered:=false
	for id in f.career.IDS:
		if f.career.xp(id)>=200:mastered=true
	var roots:bool=f.council.wins>0 or f.coop.owned()>0 or f.improvements.home(f)>=4
	return [score()>=GOAL,help>=SHARES,mastered,roots]

func ready(f)->bool:
	return f.frontier and not feast and not conditions(f).has(false)

func reason(f,i:int)->String:
	if not f.frontier or f.neighborhood!=self:return "농장 생활을 시작해 주세요."
	if i==0:
		if shift==f.day:return "오늘 품앗이는 마쳤어요."
		if shared==f.day or count(f.day,true)>=2:return "오늘 몫은 다 했어요. 이웃에게도 차례를 넘겨요."
		if f.minute_of_day<420 or f.minute_of_day>960:return "아침 7시부터 오후 4시까지 출발해요."
		if not f.vitals.can_spend(10):return "기력 10이 필요해요. 쉬었다 올까요?"
	elif i==1:
		if feast:return "잔치 뒤에도 일상은 계속됩니다."
		if not ready(f):return "아래의 네 가지 준비를 마친 뒤 잔치를 열어요."
		if f.minute_of_day<540 or f.minute_of_day>1080:return "아침 9시부터 저녁 6시까지 잔치를 시작해요."
	elif i in [2,3,4]:
		if rank()==0:return "신뢰 24와 이웃 일손 4일을 채워요."
		if week(parcel)==week(f.day):return "이번 주 나눔 꾸러미는 받았어요."
		if count(f.day,true)<1:return "이번 주에 한 번 이웃을 도와주세요."
	else:return "받을 꾸러미를 골라 주세요."
	return ""

func act(f,i:int)->String:
	var why:=reason(f,i)
	if not why.is_empty():return why
	if i==0:
		var label:=task(f.day)
		f.vitals.spend(10)
		shift=f.day
		neighbor(f.day)
		f.train_class(["farm","forest","ranch","forest"][(f.day-1)/28%4])
		f.tick(150.0/f.GAME_MINUTES_PER_SECOND)
		return label+" 완료  ·  이웃 일손 하루  ·  2시간 30분"
	if i==1:
		feast=f.day
		f.tick(180.0/f.GAME_MINUTES_PER_SECOND)
		f.vitals.recover(300,150,160)
		return "솔내 잔칫날  ·  오늘부터 꾸러미를 두 배로 나눠요."
	var qty:=2 if feast else 1
	if not f.add_item(GIFTS[i-2],qty):return "가방에 자리를 비워 주세요."
	parcel=f.day
	return "이웃들이 나눠 준 "+NAMES[i-2]+" %d개"%qty

# A pre-update save has no weekly ledger. Preserve a limited, one-off
# credit for measurable work, never for elapsed days. No invented help days.
func inherit_work(f)->void:
	memory=mini(640,f.career.total()/2+mini(40,f.council.service()))

func snapshot()->Array:
	return [work,help,last,actions,mask,worked,shared,this_work,this_help,shift,parcel,memory,feast]

func restore(f,raw:Variant,day:int)->bool:
	if not raw is Array or raw.size()!=13:return false
	var caps:=[day,day,day,3,255,day,day,4,2,day,day,640,day]
	for i in caps.size():
		if not f._whole_in_range(raw[i],0,caps[i]):return false
	work=int(raw[0])
	help=int(raw[1])
	last=int(raw[2])
	actions=int(raw[3])
	mask=int(raw[4])
	worked=int(raw[5])
	shared=int(raw[6])
	this_work=int(raw[7])
	this_help=int(raw[8])
	shift=int(raw[9])
	parcel=int(raw[10])
	memory=int(raw[11])
	feast=int(raw[12])
	if worked>last or shared>last or shift>shared or (work==0)!=(worked==0) or (help==0)!=(shared==0):return false
	if (actions==0)!=(mask==0) or (last==0 and (actions!=0 or shift!=0)):return false
	if (actions==3 or mask & (mask-1)) and worked!=last:return false
	if worked>0 and worked==last and actions<2:return false
	if parcel>0 and (week(parcel)>week(shared) or rank()==0):return false
	if feast>0 and (score()<GOAL or help<SHARES or (week(feast)+1)*6+memory<GOAL):return false
	for row in [[work,worked,this_work,4],[help,shared,this_help,2]]:
		var same:bool=row[1]>0 and week(row[1])==week(last)
		if same!=(row[2]>0) or row[0]<row[2]:return false
		if row[1]>0 and row[0]>week(row[1])*row[3]+mini(row[3],(row[1]-1)%7+1):return false
		if same and (row[2]>(row[1]-1)%7+1 or row[0]-row[2]>week(last)*row[3]):return false
	return true
