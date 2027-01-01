extends RefCounted
## A household can sample everything. Training counts actual days of work
## in the chosen specialty, even after the shared career XP cap is reached.
const DOMAINS:=["mountain","land","water","cave"]
const NAMES:=["산","땅","물","동굴"]
const IDS:=["forest","hunt","farm","ranch","water","dive","mine","dungeon"]
const JOBS:=["임업","야생 사냥","농업","축산","낚시","잠수","채광","던전 전투"]
const OPEN:=113
const CHANGE:=28
const STEPS:=[0,14,42]
var focus:=""
var chosen:=0
var last:=0
var visits:=0
var days:=[0,0,0,0,0,0,0,0]

static func domain_of(id:String)->String:
	var i:=IDS.find(id)
	return "" if i<0 else DOMAINS[i/2]

func domain()->String:
	return domain_of(focus)

func sampled(i:int)->bool:
	return i>=0 and i<8 and (visits & (1<<i))!=0

func breadth()->int:
	var count:=0
	for i in 4:
		if sampled(2*i) or sampled(2*i+1):count+=1
	return count

func level(i:int)->int:
	if i<0 or i>=8:return 0
	return 3 if days[i]>=STEPS[2] else (2 if days[i]>=STEPS[1] else 1)

func grade()->int:
	return level(IDS.find(focus))

func rank_for(id:String)->int:
	return grade() if focus==id else 0

func produce(id:String)->int:
	return maxi(0,rank_for(id)-1)

func effort(id:String,cost:int)->int:
	return cost-1 if cost>1 and rank_for(id)>0 else cost

func reason(f,id:String)->String:
	if not f.frontier or not id in IDS:return "마당에서 다시 골라 주세요."
	if f.day<OPEN:return "첫해는 체험 기간이에요. 두 번째 봄부터 주특기를 고를 수 있어요."
	if id==focus:return "이미 이 일을 전문으로 하고 있어요."
	if chosen>0 and f.day<chosen+CHANGE:return "%d일 뒤에 바꿀 수 있어요. 배운 솜씨는 남아요."%(chosen+CHANGE-f.day)
	return ""

func choose(f,id:String)->bool:
	if self!=f.pathways or not reason(f,id).is_empty():return false
	focus=id
	chosen=f.day
	return true

func record(id:String,day:int)->void:
	var i:=IDS.find(id)
	if i<0 or day<1:return
	visits|=1<<i
	if focus!=id or day<chosen or last>=day:return
	last=day
	days[i]=mini(STEPS.back(),days[i]+1)

func empty()->bool:
	return focus=="" and visits==0

func snapshot()->Dictionary:
	return {"focus":focus,"chosen":chosen,"last":last,"visits":visits,"days":days.duplicate()}

func restore(f,data:Variant,day:int)->bool:
	if not data is Dictionary or data.size()!=5 or not data.get("focus") is String:return false
	if data.focus!="" and data.focus not in IDS:return false
	if not f._whole_in_range(data.get("chosen"),0,day) or not f._whole_in_range(data.get("last"),0,day):return false
	if (data.focus=="")!=(data.chosen==0) or (data.chosen>0 and data.chosen<OPEN):return false
	if not f._whole_in_range(data.get("visits"),0,255) or not data.get("days") is Array or data.days.size()!=8:return false
	var total:=0
	var prior:=0
	var next:=[]
	for i in 8:
		var count:Variant=data.days[i]
		if not f._whole_in_range(count,0,STEPS[2]):return false
		if count>0:
			if (int(data.visits)&(1<<i))==0:return false
			if data.focus!=IDS[i]:prior+=1
			total+=int(count)
		next.append(int(count))
	if (total==0)!=(data.last==0) or (total>0 and (data.chosen==0 or data.last<OPEN-1+total)):return false
	if data.chosen>0 and data.chosen<OPEN+prior*CHANGE:return false
	# On the day of a switch the old specialty may already have earned the
	# single daily credit. Only a later credit must belong to the new focus.
	if data.last>data.chosen and data.last>0 and next[IDS.find(data.focus)]==0:return false
	focus=data.focus
	chosen=int(data.chosen)
	last=int(data.last)
	visits=int(data.visits)
	days=next
	return true
