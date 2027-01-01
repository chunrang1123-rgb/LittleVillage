extends RefCounted
## Encoded IDs are stable across the indoor and outdoor games. Ranks,
## equipment and the opponent are derived from the results, never separate flags.
const GAMES:=["탁구","배드민턴","볼링","당구","오목","자유투","철봉","하늘 자전거"]
const GEAR:=["탁구채","배드민턴 라켓","볼링공","당구 큐","바둑돌","농구공","철봉 장갑","페달"]
const PERKS:=["라켓 범위 +20%","타격 범위 +20%","투구 위치 안내","반사 경로 연장","추천 수 표시","골인 판정 +25%","손 실수 1회 보호","적정 속도 폭 확대"]
const ZONES:=["튜토리얼존","초보존","고수존","아마존","프로존"]
const LEVEL_XP:=[0,1,12,32,64]
const LEVEL_WINS:=[0,0,2,7,16]
const CUP:=["동네 대회","체육관 대회","전국 대회"]
const QUALIFY:=[1,3,4]
const ROUNDS:=[2,2,3]
const STAGE:=["8강","준결승","결승"]
const DAILY:=4
const OPPONENTS:=[
	["선배 유라","약수터 진호","동네 주장 미진","강원 대표 인수","실업팀 해나"],
	["코치 하린","산골 새내기 석진","복식 달인 나리","영서 대표 건우","국가 대표 다영"],
	["관장 명호","동네 친구 한별","클럽장 선희","도 대표 현빈","챔피언 다솜"]]
# A row stores matches, wins, XP, cups, current round, day, credited matches today.
var records:={}

func row(i:int)->Array:
	return records.get(str(i),[0,0,0,0,0,0,0])

static func _rank(a:Array)->int:
	var n:=4
	while n>0 and (a[2]<LEVEL_XP[n] or a[1]<LEVEL_WINS[n]):n-=1
	return n

func rank(i:int)->int:
	return _rank(row(i))

func eligible(i:int)->bool:
	var cup:int=row(i)[3]
	return cup<3 and rank(i)>=QUALIFY[cup]

func title(i:int)->String:
	var a:=row(i)
	if a[3]==3:return "전국 우승"
	return CUP[a[3]]+" "+STAGE[3-ROUNDS[a[3]]+a[4]]

func golden(i:int)->bool:
	return row(i)[3]==3

func left(i:int,day:int)->int:
	var a:=row(i)
	return DAILY-a[6] if a[5]==day else DAILY

func opponent(i:int,level:int,cup:bool)->String:
	var a:=row(i)
	return OPPONENTS[(i-6+(a[4] if cup else int(a[0]/2)))%3][level]

func finish(i:int,day:int,level:int,cup:bool,win:bool)->String:
	if i<6 or i>13 or day<1 or level<0 or level>rank(i):return ""
	var a:=row(i)
	if day<a[5] or a[0]>=1000000000:return ""
	if cup and (not eligible(i) or level!=QUALIFY[a[3]]):return ""
	if day!=a[5]:
		a[5]=day
		a[6]=0
	var previous:=_rank(a)
	var gain:=0
	a[0]+=1
	if win and (level==previous or cup):a[1]+=1
	if a[6]<DAILY and (level==previous or cup):
		gain=2 if win else 1
		a[6]+=1
		a[2]+=gain
	var stamp:="승리" if win else "패배"
	if cup:
		if win:
			a[4]+=1
			if a[4]==ROUNDS[a[3]]:
				stamp=CUP[a[3]]+" 우승!"
				a[3]+=1
				a[4]=0
				if a[3]==3:stamp+="  황금 "+GEAR[i-6]+" 장착"
			else:stamp="다음 경기   "+STAGE[3-ROUNDS[a[3]]+a[4]]
		else:
			a[4]=0
			stamp="패배   ·   첫 경기부터 재도전"
	records[str(i)]=a
	if gain>0:stamp+="   +%d점"%gain
	elif not cup:stamp+="   ·   연습 경기"
	if _rank(a)>previous:stamp+="   "+ZONES[_rank(a)]+" 진입"
	return stamp

func snapshot()->Dictionary:
	return records.duplicate(true)

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()>8:return false
	var fresh:={}
	for k in data:
		if not k is String or k not in ["6","7","8","9","10","11","12","13"]:return false
		if not data[k] is Array or data[k].size()!=7:return false
		var a:=[]
		for v in data[k]:
			if not (v is int or v is float) or not is_finite(v) or v<0 or v>2000000000 or floorf(v)!=v:return false
			a.append(int(v))
		if a[0]<1 or a[0]>1000000000 or a[1]>a[0] or a[2]>a[0]+a[1] or a[2]<1:return false
		if a[5]<1 or a[5]>day or a[6]>DAILY or a[6]>a[0] or a[6]>a[2] or a[2]>2*(DAILY*(a[5]-1)+a[6]):return false
		if a[3]>3 or (a[3]==3 and a[4]!=0) or (a[3]<3 and a[4]>=ROUNDS[a[3]]):return false
		var latest:int=a[3] if a[4]>0 else a[3]-1
		if latest>=0 and (_rank(a)<QUALIFY[latest] or a[1]<LEVEL_WINS[QUALIFY[latest]]+(a[4] if a[4]>0 else ROUNDS[latest])):return false
		fresh[k]=a
	records=fresh
	return true
