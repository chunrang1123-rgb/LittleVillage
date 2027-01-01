extends RefCounted
## First entries stay in the journal even after the rice harvest. The live net
## is never saved. Only a release at the end of the encounter writes a record.
const NAMES:=["참개구리","미꾸라지","벼메뚜기"]
const DATES:=[[1,56],[9,84],[43,84]]
const WHEN:=["봄 ~ 여름","봄 9일 ~ 가을","여름 15일 ~ 가을"]
const HABITAT:=["못자리 옆 연잎","물꼬 아래 진흙 바닥","논둑의 긴 풀잎"]
const NOTE:=["등줄 세 가닥이 물살을 가른다. 봄이면 이곳에 알을 낳는다.","수염을 흔들며 지나간 자리엔 잔 흙먼지가 피어오른다.","벼 잎에 가만히 앉으면 초록 날개가 감쪽같이 숨는다."]
var first:=[0,0,0]
var last:=[0,0,0]

static func in_season(day:int,i:int)->bool:
	if day<1 or i<0 or i>=3:return false
	var d:=(day-1)%112+1
	return d>=DATES[i][0] and d<=DATES[i][1]

static func resting(f)->bool:
	var d=f.paddy.get("sprayed")
	return d!=null and d>0 and f.day>=d and f.day-d<=2

func total()->int:return 3-first.count(0)

func release(f,i:int)->String:
	if self!=f.paddy.marsh or not in_season(f.day,i) or resting(f):return ""
	if last[i]==f.day:return "오늘은 이미 기록했어요. 편히 쉬게 해 줄까요?"
	var debut:bool=first[i]==0
	last[i]=f.day
	if debut:first[i]=f.day
	var extra:bool=debut and total()==3
	var xp:int=f.train_class("farm" if i==2 else "water",3 if debut else 1)
	var before:int=f.vitals.stamina
	f.vitals.recover(15 if extra else 3,0,0)
	var mark:="세 친구를 만났다!" if extra else "첫 기록" if debut else "다시 만난 날"
	if f.vitals.stamina>before:mark+="  ·  기력 %d 회복"%(f.vitals.stamina-before)
	if xp>0:mark+=("  ·  농업 +%d" if i==2 else "  ·  물생활 +%d")%xp
	return mark

func snapshot()->Dictionary:
	return {} if total()==0 else {"first":first.duplicate(),"last":last.duplicate()}

func restore(d:Variant,day:int)->bool:
	if not d is Dictionary or day<1:return false
	if d.is_empty():
		first=[0,0,0]
		last=[0,0,0]
		return true
	if d.size()!=2:return false
	for id in ["first","last"]:
		if not d.get(id) is Array or d[id].size()!=3:return false
		for i in 3:
			var n:Variant=d[id][i]
			if not (n is int or n is float) or not is_finite(n) or n<0 or n>day or floorf(n)!=n:return false
			if n!=0 and not in_season(int(n),i):return false
	for i in 3:
		if d.first[i]>d.last[i] or (d.first[i]==0)!=(d.last[i]==0):return false
	for i in 3:
		first[i]=int(d.first[i])
		last[i]=int(d.last[i])
	return true
