extends RefCounted
## The old daily patch and this seven-day field coexist on the same land.
## Stage, season and yield are locked at planting. Harvest never expires.
const SEASONAL:=["potato","corn","buckwheat","frostleaf"]
const SIZES:=[0,12,24,48]
const ENERGY:=[0,12,9,6]
const NAMES:=["","공동 경작","기계화 농장","기업농"]
const DAYS:=7
# Cooperative machinery is paid only at sowing. A village waterway reduces
# irrigation equipment rental by ten percent per completed level.
const RENT:=[0,0,800,2640]
var crop:=""
var start:=0
var size_tier:=0
var visits:=0
var last:=0
var cycles:=0
var last_cut:=0

func planted()->bool:
	return crop!=""

func ready(farm)->bool:
	return planted() and farm.day>=start+DAYS

func level(farm)->int:
	if farm.day<=2*farm.DAYS_PER_YEAR or cycles==0: return 1
	return mini(farm.coop.stage(5),mini(cycles+1,3))

func info(farm)->Dictionary:
	var tier:=size_tier if planted() else level(farm)
	var id:String=crop if planted() else SEASONAL[farm._season_index()]
	var data:Dictionary=farm.CROPS[id]
	var size:int=SIZES[tier]
	var care:=mini(2,visits+tier-1)
	var yield_count:=int(size*(4+care)/6)
	var rental:int=RENT[tier]*(10-farm.council.levels[0])/10
	var seeds:int=data.seed_price*size
	var fee:int=seeds+rental
	var use:int=farm.life.cost("farm",ENERGY[tier] if not planted() else (6 if ready(farm) else 4),farm.progress)
	var action:="일괄 파종" if not planted() else ("가방에 수확" if ready(farm) else "밭 돌보기")
	var why:=""
	if self!=farm.coop.field or farm.coop.stage(5)<1: why="먼저 이장님의 땅을 인수하세요."
	elif farm.day<=farm.DAYS_PER_YEAR: why="2년 차 봄부터 큰밭을 쓸 수 있어요."
	elif not planted():
		if farm.day+DAYS>farm.MAX_DAY: why="수확할 날이 부족해요."
		elif farm.coins<fee: why="파종비가 %d원 부족해요."%(fee-farm.coins)
	elif not ready(farm):
		if care==2: why="충분히 돌봤어요. 수확할 때 다시 오세요."
		elif farm.day<=last: why="오늘은 일을 마쳤어요. 내일 또 들러 주세요."
	if why=="" and not farm.vitals.can_spend(use): why="기력이 %d 필요해요. 잠시 쉬고 오세요."%use
	return {"tier":tier,"name":NAMES[tier],"size":size,"rent":rental,"seeds":seeds,"id":id,"label":data.label,"cost":fee,"energy":use,"care":care,
		"remaining":maxi(0,start+DAYS-farm.day) if planted() else DAYS,"yield":yield_count,"action":action,"reason":why,
		"delivery":roundi(data.price*yield_count*1.10),"price":data.price,"can_ship":ready(farm) and tier==3}

func act(farm,ship:=false)->String:
	var r:=info(farm)
	if r.reason!="": return r.reason
	if ship and not r.can_ship: return "기업농에서 수확할 때 일괄 납품할 수 있어요."
	var note:=""
	if not planted():
		crop=r.id
		start=farm.day
		last=start
		size_tier=r.tier
		farm.coins-=r.cost
		note="%s %d포기를 심었어요. 총 파종비 %d원"%[r.label,r.size,r.cost]
	elif ready(farm):
		if ship:
			if farm.coins>farm.MAX_COINS-r.delivery: return "소지금 한도를 확인하세요."
			farm.coins+=r.delivery
			note="%s %d개 일괄 납품 · +%d원"%[r.label,r["yield"],r.delivery]
		else:
			if not farm.add_item(crop,r["yield"]): return "가방에 수확할 자리를 마련해 주세요."
			note="%s %d개를 거뒀어요. 내 가게에 진열해 보세요."%[r.label,r["yield"]]
		cycles+=1
		last_cut=farm.day
		crop=""
		start=0
		last=0
		size_tier=0
		visits=0
	else:
		visits+=1
		last=farm.day
		note="이랑을 살폈어요. 예상 수확량이 %d개 늘었어요."%int(r.size/6)
	farm.vitals.spend(r.energy)
	farm.progress.record("farm")
	farm.life.record("farm")
	farm.train_class("farm",2)
	return note

func snapshot()->Dictionary:
	return {"crop":crop,"start":start,"tier":size_tier,"visits":visits,"last":last,"cycles":cycles,"cut":last_cut}

static func _number(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and floorf(v)==v

func restore(raw:Variant,day:int,stage:int)->bool:
	if stage<1 or day<113 or not raw is Dictionary or raw.size()!=7 or not raw.get("crop") is String: return false
	for k in ["start","tier","visits","last","cycles","cut"]:
		if not _number(raw.get(k),0,day): return false
	crop=raw.crop
	start=int(raw.start)
	size_tier=int(raw.tier)
	visits=int(raw.visits)
	last=int(raw.last)
	cycles=int(raw.cycles)
	last_cut=int(raw.cut)
	if (cycles==0)!=(last_cut==0) or (cycles>0 and last_cut<113+cycles*DAYS): return false
	if not planted(): return start==0 and last==0 and visits==0 and size_tier==0
	if start<maxi(113,last_cut) or size_tier<1 or size_tier>stage or size_tier>cycles+1: return false
	if size_tier>1 and start<225: return false
	if crop!=SEASONAL[(int((start-1)/28))%4] or visits>3-size_tier: return false
	return last>=start+visits and last<start+DAYS and (visits==0)==(last==start)
