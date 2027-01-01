extends RefCounted
## Derive stamps from existing settlements to keep old saves and avoid double
## payment on retry. Only committed harvest challenges need their own day counter.
const COST:=[8,36]
const XP:=[8,30]
const OPEN:=[1,113]
const CHANGE:=28
const RETRAIN:=8
const EFFECTS:=["밭작물·벼 수확량 +1","가축 한 마리당 생산량 +1","벌목할 때 목재 +1","광맥 하나당 광물 +1","야외·던전 공격력 +1","입질 +0.1초 · 잠수 산소 +2초"]
var tracks:=["",""]
var learned:=[0,0]
var retrained:=0
var days:=0
var last:=0

func note(day:int)->void:
	if day>last:
		days+=1
		last=day

func spent()->int:
	return int(learned[0]>0)*COST[0]+int(learned[1]>0)*COST[1]+retrained*RETRAIN

func price(slot:int)->int:
	return RETRAIN if learned[slot]>0 else COST[slot]

func tally(jobs,coop,sports,winter)->Dictionary:
	var work:=0
	for n in jobs.snapshot().visits:work+=int(n)
	for row in coop.snapshot().values():work+=int(row.shifts)
	# Rank-eligible games award XP under a daily cap. Two points are
	# one stamp. Older winter records count once for each distinct event.
	var score:=0
	for i in range(6,14):score+=int(sports.row(i)[2])
	var games:=floori(score/2.0)
	for best in winter.best:games+=int(best>=winter.TARGET)
	return {"work":work,"games":games,"days":days,"left":work+games+days-spent()}

func balance(f)->Dictionary:
	return tally(f.jobs,f.coop,f.sports,f.winter_log)

func reason(f,id:String,slot:int)->String:
	if f==null or f.career.practice!=self or not id in f.career.IDS or slot not in [0,1]:return "다시 수첩을 열어 주세요."
	if slot==1 and learned[0]==0:return "첫째 칸부터 골라 주세요."
	if f.day<OPEN[slot]:return "두 번째 봄부터 열려요."
	if id in tracks:return "이미 전수받은 분야예요."
	var left:int=learned[slot]+CHANGE-f.day
	if learned[slot]>0 and left>0:return "%d일 뒤에 바꿀 수 있어요."%left
	if f.career.xp(id)<XP[slot]:return "분야 숙련 %d부터 가능해요."%XP[slot]
	var missing:int=price(slot)-balance(f).left
	if missing>0:return "도장 %d개가 더 필요해요."%missing
	return ""

func choose(f,id:String,slot:int)->bool:
	if not reason(f,id,slot).is_empty():return false
	if learned[slot]>0:retrained+=1
	tracks[slot]=id
	learned[slot]=f.day
	return true

func empty()->bool:
	return days==0 and learned[0]==0

func snapshot()->Dictionary:
	return {"fields":tracks.duplicate(),"chosen":learned.duplicate(),"changes":retrained,"days":days,"last":last}

static func _number(v:Variant,limit:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=0 and floorf(v)==v and v<=limit

func restore(data:Variant,day:int,records:Dictionary)->bool:
	if not data is Dictionary or data.size()!=5:return false
	for key in ["fields","chosen"]:
		if not data.get(key) is Array or data[key].size()!=2:return false
	for key in ["changes","days","last"]:
		if not _number(data.get(key),day):return false
	if data.days>data.last or (data.days==0)!=(data.last==0):return false
	var capacity:=0
	for slot in 2:
		var id:Variant=data.fields[slot]
		var when:Variant=data.chosen[slot]
		if not id is String or not _number(when,day):return false
		if id=="":
			if when!=0:return false
			continue
		var earliest:=maxi(OPEN[slot],ceili(float(XP[slot])/2.0))
		if when<earliest or not records.has(id) or records[id][0]<XP[slot]:return false
		if slot==1 and data.fields[0] in ["",id]:return false
		capacity+=floori((when-earliest)/float(CHANGE))
	if data.changes>capacity:return false
	if data.chosen[1]>0 and data.chosen[0]>data.chosen[1] and data.changes==0:return false
	tracks=data.fields.duplicate()
	learned=[int(data.chosen[0]),int(data.chosen[1])]
	days=int(data.days)
	last=int(data.last)
	retrained=int(data.changes)
	return true
