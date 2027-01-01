extends RefCounted
## The old daily patch and this seven-day field coexist on the same land.
## Stage, season and yield are locked at planting. Harvest never expires.
const SEASONAL:=["potato","corn","buckwheat","frostleaf"]
const ROTATION:=[
	["potato","onion","carrot"],
	["corn","onion","carrot","potato","honeybean","buckwheat"],
	["buckwheat","ember_pumpkin","carrot"],
	["frostleaf","carrot"]
]
const SIZES:=[0,12,24,48]
const ENERGY:=[0,12,9,6]
const NAMES:=["","공동 경작","기계화 농장","기업농"]
const DAYS:=7
# Each deed unlocks a new field. Growing experience, independent of the
# smaller daily patch, unlocks the full acreage without a second purchase.
const PLOTS:=[0,12,48,120]
const EXPANDED:=[0,24,96,192]
const CUTS:=[0,1,5,12]
const RENT_PER_PLANT:=[0,10,40,55]
const CONTRACT:=[0,0,90,110]
const FIRST_SEASON:=225
# -1 identifies sowings from before the acreage update. Their crops,
# pre-paid costs and delivery rules remain valid through harvest.
var rebate:=-1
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
	return maxi(1,mini(farm.coop.stage(5),mini(cycles+1,3)))

func phased(farm)->bool:
	return rebate>=0 if planted() else farm.frontier and farm.day>=FIRST_SEASON

func area(farm)->int:
	var tier:=size_tier if planted() else level(farm)
	if not phased(farm):return SIZES[tier]
	return EXPANDED[tier] if cycles>=CUTS[tier] else PLOTS[tier]

func _rate(farm)->int:
	if planted() and rebate>=0:return rebate
	var percent:int=10*farm.council.levels[0]
	if phased(farm):
		if farm.pathways.focus=="farm":percent+=5*farm.pathways.grade()
		if farm.council.direction(farm.day)=="land":percent+=10
	return percent

func next_step(farm)->String:
	var tier:=size_tier if planted() else level(farm)
	if not farm.frontier:return "큰밭을 수확하고 땅을 확장하면 한 번에 더 심을 수 있어요."
	if planted() and not phased(farm):return "기존 밭은 수확할 때까지 그대로 자라요."
	if farm.day<FIRST_SEASON:return "3년 차 봄부터 수확 횟수에 따라 면적이 늘어요."
	if planted() and level(farm)>size_tier:return "다음 파종부터 새 농기계를 써요."
	if level(farm)<farm.coop.stage(5):return "큰밭을 한 번 더 거두면 새 농기계를 써요."
	if cycles<CUTS[tier]:return "큰밭 %d회 더 수확하면 %d포기까지 심어요."%[CUTS[tier]-cycles,EXPANDED[tier]]
	if tier<3:return "%d년 차부터 땅을 확장하면 %d~%d포기"%[5 if tier==1 else 10,PLOTS[tier+1],EXPANDED[tier+1]]
	return "모든 이랑을 쓰고 있어요. 자동으로 돌봐요."

func choices(farm)->Array:
	if planted():return [crop]
	var season:int=farm._season_index()
	return ROTATION[season] if phased(farm) else [SEASONAL[season]]

func info(farm,pick:="")->Dictionary:
	var tier:=size_tier if planted() else level(farm)
	var options:=choices(farm)
	var id:String=pick if pick in options else options[0]
	var data:Dictionary=farm.CROPS[id]
	var size:=area(farm)
	var care:=mini(2,visits+tier-1)
	var yield_count:=int(size*(4+care)/6)
	var rate:=_rate(farm)
	var machinery:int=size*RENT_PER_PLANT[tier] if phased(farm) else RENT[tier]
	var rental:int=machinery*(100-rate)/100
	var contract:int=CONTRACT[tier] if phased(farm) or tier==3 else 0
	var seeds:int=data.seed_price*size
	var fee:int=seeds+rental
	var use:int=farm.life.cost("farm",ENERGY[tier] if not planted() else (6 if ready(farm) else 4),farm.progress)
	var action:="일괄 파종" if not planted() else ("가방에 수확" if ready(farm) else "밭 돌보기")
	var why:=""
	if self!=farm.coop.field or farm.coop.stage(5)<1:
		why="3년 차 봄부터 이장님의 땅을 인수하면 큰밭을 쓸 수 있어요." if farm.frontier and farm.day<FIRST_SEASON else "먼저 이장님의 땅을 인수하세요."
	elif pick!="" and pick not in options:why="지금 이 큰밭에서 기를 수 있는 작물을 골라 주세요."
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
		"rate":rate,"contract":contract,"delivery":roundi(data.price*yield_count*contract/100.0),
		"price":data.price,"can_ship":ready(farm) and contract>0}

func act(farm,ship:=false,pick:="")->String:
	var r:=info(farm,pick)
	if r.reason!="": return r.reason
	if ship and not r.can_ship: return "일괄 납품이 가능한 큰밭에서 수확할 때 이용해요."
	var note:=""
	if not planted():
		rebate=r.rate if phased(farm) else -1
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
			if farm.frontier:farm.neighborhood.neighbor(farm.day)
			note="%s %d개 일괄 납품 · +%d원"%[r.label,r["yield"],r.delivery]
		else:
			if not farm.add_item(crop,r["yield"]): return "가방에 수확할 자리를 마련해 주세요."
			note="%s %d개를 거뒀어요. "%[r.label,r["yield"]]+("내 가게에 진열해 보세요." if farm.coop.stage(4)>0 else "마트나 장날 좌판에서 팔 수 있어요.")
		cycles+=1
		last_cut=farm.day
		crop=""
		start=0
		last=0
		size_tier=0
		visits=0
		rebate=-1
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
	var d:={"crop":crop,"start":start,"tier":size_tier,"visits":visits,"last":last,"cycles":cycles,"cut":last_cut}
	if rebate>=0:d["rebate"]=rebate
	return d

static func _number(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and floorf(v)==v

func restore(raw:Variant,day:int,stage:int)->bool:
	if stage<1 or day<113 or not raw is Dictionary or raw.size()!=7+int(raw.has("rebate")) or not raw.get("crop") is String: return false
	if raw.has("rebate") and (not _number(raw.rebate,0,55) or int(raw.rebate)%5!=0):return false
	for k in ["start","tier","visits","last","cycles","cut"]:
		if not _number(raw.get(k),0,day): return false
	rebate=int(raw.get("rebate",-1))
	if rebate>=0 and (raw.start<FIRST_SEASON or raw.crop==""):return false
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
	var season:=(start-1)/28%4
	if visits>3-size_tier:return false
	if rebate>=0:
		if crop not in ROTATION[season]:return false
	elif crop!=SEASONAL[season]:return false
	return last>=start+visits and last<start+DAYS and (visits==0)==(last==start)
