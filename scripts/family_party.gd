extends RefCounted
## One adult child can join the player. A child who has actually fought stays
## unavailable for chores until dawn, even if they leave the party early.
const ADULT:=336
const HIKERS:=[6,2]
const MILESTONES:=[0,4,12,25]
var member:=-1
var used_day:=[0,0]
var _wins:=[0,0]

func adult(f,i:int)->bool:
	return i>=0 and i<f.family.children.size() and f.day-f.family.children[i].born>=ADULT

func busy(f,i:int)->bool:
	return i>=0 and i<2 and (member==i or used_day[i]==f.day)

func xp(i:int)->int:
	return _wins[i] if i>=0 and i<2 else 0

func level(i:int)->int:
	var rank:=1
	while rank<MILESTONES.size() and xp(i)>=MILESTONES[rank]: rank+=1
	return rank

func reason(f,i:int)->String:
	if i==member: return "이미 함께 걷고 있어요." if i!=-1 else "혼자 걷고 있어요."
	if i==-1: return ""
	if not f.frontier: return "가족과 함께 농장을 시작한 뒤에 만나요."
	if not adult(f,i): return "태어난 지 3년이 지나야 함께 사냥할 수 있어요."
	if f.household.busy(f,i): return "오늘은 집안일을 도왔어요. 내일 함께 가요."
	return ""

func choose(f,i:int)->String:
	var no:=reason(f,i)
	if no!="": return no
	member=i
	if i==-1: return "산길을 혼자 걸어요."
	return "%s, 같이 산에 가자! 사냥할 때 서로의 뒤를 지켜요."%f.family.children[i].name

func preview_hit(f)->int:
	if not adult(f,member):return 0
	return 1+level(member)+int(f.family.Dol.picked(f.family,member)=="bow")

func assist(f)->int:
	var hit:=preview_hit(f)
	if hit>0: used_day[member]=f.day
	return hit

func guard(f)->int:
	if not adult(f,member): return 0
	used_day[member]=f.day
	return 2 if level(member)>=3 else 1

func victory(f)->String:
	if not adult(f,member): return ""
	used_day[member]=f.day
	var before:=level(member)
	_wins[member]+=1
	return " · %s 동행 %s"%[f.family.children[member].name,"Lv.%d!"%level(member) if level(member)>before else "+1"]

func snapshot()->Dictionary:
	if member==-1 and used_day==[0,0]: return {}
	return {"member":member,"used_day":used_day.duplicate(),"wins":_wins.duplicate()}

static func _whole(v:Variant,low:int,high:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=low and v<=high and floorf(v)==v

func restore(raw:Variant,day:int,family)->bool:
	if not raw is Dictionary: return false
	if raw.is_empty():
		member=-1
		used_day=[0,0]
		_wins=[0,0]
		return true
	if raw.size()!=3 or not _whole(raw.get("member"),-1,family.children.size()-1): return false
	for key in ["used_day","wins"]:
		if not raw.get(key) is Array or raw[key].size()!=2: return false
	for i in 2:
		if not _whole(raw.used_day[i],0,day) or not _whole(raw.wins[i],0,2147483647): return false
		if raw.wins[i]>0 and raw.used_day[i]==0: return false
		if raw.member!=i and raw.used_day[i]==0: continue
		if i>=family.children.size(): return false
		var first:int=family.children[i].born+ADULT
		if day<first or (raw.used_day[i]!=0 and raw.used_day[i]<first): return false
	if raw.member==-1 and raw.used_day==[0,0]: return false
	member=int(raw.member)
	used_day=[int(raw.used_day[0]),int(raw.used_day[1])]
	_wins=[int(raw.wins[0]),int(raw.wins[1])]
	return true
