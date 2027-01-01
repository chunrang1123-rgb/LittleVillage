extends RefCounted
## Six scores for this winter, six lifetime records. The lantern is earned
## once a season, regardless of how often the player visits either hill.
const DAYS:=112
const COUNT:=6
const TARGET:=60
const RINK:=Vector2(6370,1089)
const SLOPE:=Vector2(387,203)
const TITLES:=["얼음썰매","팽이치기","피겨스케이팅","스키","스노보드","눈썰매"]
var best:=[0,0,0,0,0,0]
var season:=[0,0,0,0,0,0]
var last:=0
var tea:=0
var lanterns:=0

static func winter(day:int)->bool:
	return day>0 and (day-1)%DAYS>=84

static func year(day:int)->int:
	return (day-1)/DAYS+1

func score(day:int,i:int)->int:
	return season[i] if last and year(day)==year(last) else 0

func stamps(day:int)->int:
	if not last or year(day)!=year(last):return 0
	var n:=0
	for mark in season:
		if mark>=TARGET:n+=1
	return n

func finish(f,i:int,points:int)->String:
	if not winter(f.day) or i<0 or i>=COUNT or points<0 or points>100 or f.day<last:return ""
	if year(f.day)!=year(last):season.fill(0)
	var was:=stamps(f.day)
	var record:bool=points>best[i]
	last=f.day
	best[i]=maxi(best[i],points)
	season[i]=maxi(season[i],points)
	var got:=stamps(f.day)
	var line:="개인 최고 기록!" if record else "올겨울 최고 %d점"%season[i]
	if got>was:line+="   ·   새 눈꽃 도장"
	if was<COUNT and got==COUNT:
		lanterns+=1
		line="여섯 송이를 모았어요. 집 처마에 눈꽃등을 걸었어요!"
	# A winter hut serves a single bowl of eomuk broth per day. Practice
	# remains free and cannot be used for unlimited recovery or cash.
	if tea!=f.day and points>=TARGET:
		tea=f.day
		f.vitals.recover(14,4,6)
		line+="    ·    어묵국물 한 컵"
	return line

func snapshot()->Dictionary:
	if last==0:return {}
	return {"best":best.duplicate(),"winter":season.duplicate(),"last":last,"tea":tea,"lanterns":lanterns}

static func _whole(v:Variant,cap:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=0 and v<=cap and floorf(v)==v

func restore(data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()!=5 or not _whole(data.get("last"),day):return false
	var d:=int(data.last)
	if not winter(d) or not _whole(data.get("tea"),d) or not _whole(data.get("lanterns"),year(d)):return false
	var bowl:=int(data.tea)
	if bowl and not winter(bowl):return false
	var runs:=[]
	for k in ["best","winter"]:
		if not data.get(k) is Array or data[k].size()!=COUNT:return false
		var arr:=[]
		for n in data[k]:
			if not _whole(n,100):return false
			arr.append(int(n))
		runs.append(arr)
	for i in COUNT:
		if runs[1][i]>runs[0][i] or (year(d)==1 and runs[1][i]!=runs[0][i]):return false
	if (runs[0].max()>=TARGET)!=(bowl>0):return false
	if (bowl>0 and year(bowl)==year(d))!=(runs[1].max()>=TARGET):return false
	var lit:int=int(runs[1].min()>=TARGET)
	var lights:=int(data.lanterns)
	if lights<lit or lights>year(d)-1+lit or (lights>0 and runs[0].min()<TARGET):return false
	best=runs[0]
	season=runs[1]
	last=d
	tea=bowl
	lanterns=lights
	return true
