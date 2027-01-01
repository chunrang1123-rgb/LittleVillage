extends RefCounted
const TrailFood=preload("res://scripts/trail_food.gd")
const Angling=preload("res://scripts/stream_fishing.gd")
const Expedition=preload("res://scripts/expedition.gd")
const Orchard=preload("res://scripts/field_plan.gd")
## One display and one receipt per consignment. Staff share commission on
## completed sales. They are never paid twice, or while the counter is idle.
const PEOPLE := [
	{"name":"은실","specialty":"작물·과일","sheet":"neighbors","frame":7},
	{"name":"다래","specialty":"산물·광물","sheet":"neighbors","frame":15},
	{"name":"동구","specialty":"축산·수산","sheet":"neighbors","frame":4}
]
const NAMES := {"shiitake":"표고버섯","rainroot":"빗물 당근","sunfruit":"햇살 당근","amber_carrot":"황금 당근","frost_carrot":"서리 당근",
	"milk":"우유","egg":"달걀","goat_milk":"산양유","duck_egg":"오리알","wool":"양털","angora_wool":"앙고라털","alpaca_fiber":"알파카털",
	"truffle":"송로버섯","silkie_egg":"오골계 알","pheasant_egg":"꿩 알"}
const FOREST := ["springbell","moonroot","shiitake","rainroot","sunfruit","amber_carrot","frost_carrot"]
const TRACKS:=["mountain","land","water","cave"]
const TITLES:={"mountain":"산","land":"땅","water":"물","cave":"동굴"}
const FOCUS_BONUS:=[0,4,8,12]
const POLICY_BONUS:=10
const RETAIL := [0,145,150,155]
var staff:Array[int]=[]
var basket:Dictionary={}
# A consignment is sold at the quote shown when it was submitted. The market
# uses the saved farm seed + date, so we never have to trust money from disk.
# A missing day denotes a pre-market consignment with the original fixed price.
var _listed_day:=0
const Rates=preload("res://scripts/market_rates.gd")

# Remember the signed terms, never an arbitrary payout. The owner can change
# specialty and the next mayor can set a new direction while receipts wait.
var _terms:={}

static func _slots(tier:int,day:int)->int:
	if tier>=3 and day>=1009:return 6
	if tier>=2 and day>=449:return 4
	return 2

func capacity(farm,planned_stage:=-1)->int:
	# Explicit stages show the final capacity after hiring the whole team.
	if planned_stage>=0:return planned_stage*(2*planned_stage if farm.frontier else 2)
	var slots:=_slots(farm.coop.stage(4),farm.day) if farm.frontier else 2
	return staff.size()*slots

static func frontier_only(id:String)->bool:
	return id in Orchard.SPECIES or id in ["wood","river_shell"] or id in Angling.FISH or id in Expedition.ORE.values() or (id in TrailFood.ITEMS and id not in TrailFood.BASIC and id not in TrailFood.RARE)

func frontier_lot()->bool:
	return _listed_day>0 or not _terms.is_empty()

static func _track(id:String,dept:int)->String:
	if id=="river_shell" or id in Angling.FISH:return "water"
	if id in Expedition.ORE.values() or id in Expedition.CORE_IDS:return "cave"
	if dept==1 and id not in ["rainroot","sunfruit","amber_carrot","frost_carrot"]:return "mountain"
	return "land"

static func _conditions(farm)->Dictionary:
	if not farm.frontier:return {}
	var grade:int=farm.pathways.grade()
	var focus:String=farm.pathways.domain() if grade>0 else ""
	var direction:String=farm.council.direction(farm.day)
	if focus=="" and direction=="":return {}
	return {"focus":focus,"grade":grade if focus!="" else 0,"direction":direction}

static func _bonuses(id:String,dept:int,terms:Dictionary)->Vector2i:
	var track:=_track(id,dept)
	var own:int=FOCUS_BONUS[terms.grade] if track==terms.get("focus","") else 0
	return Vector2i(own,POLICY_BONUS if track==terms.get("direction","") else 0)

func category(farm,id:String)->int:
	if id in FOREST or id in TrailFood.BASIC or id in TrailFood.RARE: return 1
	if farm.frontier and (id in Angling.FISH or id=="river_shell"):return 2
	if farm.frontier and frontier_only(id) and id not in Orchard.SPECIES:return 1
	if farm.CROPS.has(id) or (farm.frontier and id in Orchard.SPECIES): return 0
	return 2 if NAMES.has(id) else -1

func goods(farm)->Array[Dictionary]:
	var available:Array[Dictionary]=[]
	var terms:=_conditions(farm)
	var prices:Dictionary=farm.sale_prices()
	for k in 3:
		for id in prices:
			if farm.item_count(id)<=0 or category(farm,id)!=k: continue
			var label:String
			if id in Orchard.SPECIES: label=Orchard.NAMES[Orchard.SPECIES.find(id)]
			elif farm.CROPS.has(id): label=farm.CROPS[id].label
			elif id in TrailFood.ITEMS: label=TrailFood.ITEMS[id][0]
			elif id=="wood":label="목재"
			elif id=="river_shell":label="물빛 조가비"
			elif id in Angling.FISH:label=Angling.FISH[id].label
			elif id in Expedition.ORE.values():label=Expedition.LABEL[Expedition.ORE.find_key(id)]
			else: label=NAMES[id]
			var perks:=_bonuses(id,k,terms)
			available.append({"id":id,"label":label,"qty":farm.item_count(id),"base":prices[id],"category":k,"bonus":k in staff,
				"track":_track(id,k),"focus_pct":perks.x,"policy_pct":perks.y})
	return available

func _blocked(farm)->String:
	if farm.coop.shop!=self or farm.coop.stage(4)==0: return "미경의 가게를 먼저 인수하세요."
	if farm.coop._sites.store.timer>=0: return "판매를 마치고 정산한 뒤에 바꿀 수 있어요."
	return ""

func hire(farm,index:int)->String:
	var why:=_blocked(farm)
	if why!="": return why
	if index<0 or index>=PEOPLE.size(): return "지원자를 골라 주세요."
	if index in staff:
		staff.erase(index)
		return PEOPLE[index].name+" · 근무를 마쳤어요."
	if staff.size()>=farm.coop.stage(4): return "가게를 확장하면 한 명 더 고용할 수 있어요."
	staff.append(index)
	return PEOPLE[index].name+" · 함께 일하기로 했어요."

func _value(farm,lots:Dictionary,tier:int,check_bag:bool)->Dictionary:
	var terms:=_conditions(farm) if check_bag else _terms
	var q:={"ok":false,"reason":"","capacity":capacity(farm),"premium":0,"count":0,"base":0,"gross":0,"wages":0,"net":0,"minutes":farm.coop.MINUTES[tier]}
	if staff.is_empty(): q.reason="먼저 알바생을 한 명 이상 채용하세요."
	elif lots.is_empty(): q.reason="가방에서 판매할 품목을 골라 주세요."
	elif lots.size()>q.capacity: q.reason="진열대가 가득 찼어요."
	if q.reason!="": return q
	var prices:Dictionary=farm.sale_prices() if check_bag else farm.base_prices()
	var special:=0
	var extra:=0
	for id in lots:
		if not id is String or category(farm,id)<0 or not prices.has(id):
			q.reason="가게에 진열할 수 없는 품목이에요."
			return q
		var amount:Variant=lots[id]
		if not amount is int or amount<=0 or amount>q.capacity-q.count:
			q.reason="진열할 수량을 확인해 주세요."
			return q
		if check_bag and farm.item_count(id)<amount:
			q.reason="가방에 물건이 부족해요."
			return q
		var unit:int=prices[id]
		if not check_bag and _listed_day>0 and farm.frontier:
			unit=Rates.quote(farm,id,_listed_day,unit).unit
		q.count+=amount
		q.base+=amount*unit
		var dept:=category(farm,id)
		if dept in staff: special+=amount*unit
		var perks:=_bonuses(id,dept,terms)
		extra+=amount*unit*(perks.x+perks.y)
	q.gross=roundi((q.base*RETAIL[tier]+special*10+extra)/100.0)
	q.premium=q.gross-roundi(q.base*RETAIL[tier]/100.0)
	q.wages=roundi(q.base*0.10)
	q.net=q.gross-q.wages
	q.ok=true
	return q

func quote(farm,lots:Dictionary)->Dictionary:
	var q:=_value(farm,lots,farm.coop.stage(4),true)
	var why:=_blocked(farm)
	if why!="": q.reason=why
	elif farm.day==farm.MAX_DAY and farm._active_offset()+q.minutes>=farm.ACTIVE_MINUTES: q.reason="마지막 날에 마칠 수 없는 판매예요."
	elif farm.coins>farm.MAX_COINS-q.net: q.reason="소지금 한도를 확인해 주세요."
	q.ok=q.reason==""
	return q

func list_goods(farm,lots:Dictionary)->Dictionary:
	var q:=quote(farm,lots)
	if not q.ok: return q
	if not farm._exchange(lots,{}):
		q.ok=false
		q.reason="가방 수량을 다시 확인해 주세요."
		return q
	basket=lots.duplicate()
	_listed_day=farm.day if farm.frontier else 0
	_terms=_conditions(farm)
	farm.coop._sites.store.timer=float(q.minutes)
	farm.coop._sites.store.season=farm._season_index()
	return q

func receipt(farm)->Dictionary:
	return _value(farm,basket,farm.coop.stage(4),false)

func clear_basket()->void:
	basket.clear()
	_terms={}
	_listed_day=0

func snapshot()->Dictionary:
	var result:={"staff":staff.duplicate(),"basket":basket.duplicate()}
	if _listed_day>0:result["listed_day"]=_listed_day
	if not _terms.is_empty():result["terms"]=_terms.duplicate()
	return result

func restore(data:Variant,tier:int,timed:bool,items:Dictionary,day:int,season:int,last_shift:int)->bool:
	if not data is Dictionary or not data.get("staff") is Array or not data.get("basket") is Dictionary: return false
	if data.size()!=2+int(data.has("listed_day"))+int(data.has("terms")):return false
	if data.has("listed_day"):
		if not timed or not _whole(data.listed_day,maxi(1,last_shift),day):return false
		_listed_day=int(data.listed_day)
		if ((_listed_day-1)%112)/28!=season:return false
	if data.has("terms"):
		var terms:Variant=data.terms
		if _listed_day<113 or not terms is Dictionary or terms.size()!=3:return false
		if not terms.get("focus") is String or not terms.get("direction") is String:return false
		if terms.focus!="" and terms.focus not in TRACKS:return false
		if terms.direction!="" and terms.direction not in TRACKS:return false
		if not _whole(terms.get("grade"),0,3) or (terms.focus=="")!=(terms.grade==0):return false
		if terms.focus=="" and terms.direction=="":return false
		_terms={"focus":terms.focus,"grade":int(terms.grade),"direction":terms.direction}
	if tier<=0 or data.staff.size()>tier or data.staff.is_empty(): return false
	var room:int=_slots(tier,_listed_day)*data.staff.size()
	if timed==data.basket.is_empty() or data.basket.size()>room: return false
	for raw in data.staff:
		if not _whole(raw,0,2) or int(raw) in staff: return false
		staff.append(int(raw))
	for id in data.basket:
		if not id is String or not (items.has(id) or NAMES.has(id) or id in Orchard.SPECIES or id in TrailFood.BASIC or id in TrailFood.RARE or (_listed_day>0 and frontier_only(id))): return false
		if not _whole(data.basket[id],1,room): return false
		basket[id]=int(data.basket[id])
		room-=basket[id]
	return true

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and floorf(v)==v
