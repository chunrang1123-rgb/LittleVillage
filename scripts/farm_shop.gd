extends RefCounted
const TrailFood=preload("res://scripts/trail_food.gd")
const Orchard=preload("res://scripts/field_plan.gd")
## One display and one receipt per consignment. Staff share commission on
## completed sales. They are never paid twice, or while the counter is idle.
const PEOPLE := [
	{"name":"은실","specialty":"작물·과일","sheet":"neighbors","frame":7},
	{"name":"다래","specialty":"채집·특수","sheet":"neighbors","frame":15},
	{"name":"동구","specialty":"축산물","sheet":"neighbors","frame":4}
]
const NAMES := {"shiitake":"표고버섯","rainroot":"빗물 당근","sunfruit":"햇살 당근","amber_carrot":"황금 당근","frost_carrot":"서리 당근",
	"milk":"우유","egg":"달걀","goat_milk":"산양유","duck_egg":"오리알","wool":"양털","angora_wool":"앙고라털","alpaca_fiber":"알파카털",
	"truffle":"송로버섯","silkie_egg":"오골계 알","pheasant_egg":"꿩 알"}
const FOREST := ["springbell","moonroot","shiitake","rainroot","sunfruit","amber_carrot","frost_carrot"]
const RETAIL := [0,145,150,155]
var staff:Array[int]=[]
var basket:Dictionary={}
# A consignment is sold at the quote shown when it was submitted. The market
# uses the saved farm seed + date, so we never have to trust money from disk.
# A missing day denotes a pre-market consignment with the original fixed price.
var _listed_day:=0
const Rates=preload("res://scripts/market_rates.gd")

func category(farm,id:String)->int:
	if id in FOREST or id in TrailFood.BASIC or id in TrailFood.RARE: return 1
	if farm.CROPS.has(id) or (farm.frontier and id in Orchard.SPECIES): return 0
	return 2 if NAMES.has(id) else -1

func goods(farm)->Array[Dictionary]:
	var available:Array[Dictionary]=[]
	var prices:Dictionary=farm.sale_prices()
	for k in 3:
		for id in prices:
			if farm.item_count(id)<=0 or category(farm,id)!=k: continue
			var label:String
			if id in Orchard.SPECIES: label=Orchard.NAMES[Orchard.SPECIES.find(id)]
			elif farm.CROPS.has(id): label=farm.CROPS[id].label
			elif id in TrailFood.ITEMS: label=TrailFood.ITEMS[id][0]
			else: label=NAMES[id]
			available.append({"id":id,"label":label,"qty":farm.item_count(id),"base":prices[id],"category":k,"bonus":k in staff})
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
	var q:={"ok":false,"reason":"","capacity":2*staff.size(),"count":0,"base":0,"gross":0,"wages":0,"net":0,"minutes":farm.coop.MINUTES[tier]}
	if staff.is_empty(): q.reason="먼저 알바생을 한 명 이상 채용하세요."
	elif lots.is_empty(): q.reason="가방에서 판매할 품목을 골라 주세요."
	elif lots.size()>q.capacity: q.reason="진열대가 가득 찼어요."
	if q.reason!="": return q
	var prices:Dictionary=farm.sale_prices() if check_bag else farm.base_prices()
	var special:=0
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
		if category(farm,id) in staff: special+=amount*unit
	q.gross=roundi((q.base*RETAIL[tier]+special*10)/100.0)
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
	farm.coop._sites.store.timer=float(q.minutes)
	farm.coop._sites.store.season=farm._season_index()
	return q

func receipt(farm)->Dictionary:
	return _value(farm,basket,farm.coop.stage(4),false)

func clear_basket()->void:
	basket.clear()
	_listed_day=0

func snapshot()->Dictionary:
	var result:={"staff":staff.duplicate(),"basket":basket.duplicate()}
	if _listed_day>0:result["listed_day"]=_listed_day
	return result

func restore(data:Variant,tier:int,timed:bool,items:Dictionary,day:int,season:int,last_shift:int)->bool:
	if not data is Dictionary or not data.get("staff") is Array or not data.get("basket") is Dictionary: return false
	if data.size()!=(3 if data.has("listed_day") else 2):return false
	if data.has("listed_day"):
		if not timed or not _whole(data.listed_day,maxi(1,last_shift),day):return false
		_listed_day=int(data.listed_day)
		if ((_listed_day-1)%112)/28!=season:return false
	if tier<=0 or data.staff.size()>tier or data.staff.is_empty(): return false
	if timed==data.basket.is_empty() or data.basket.size()>2*tier: return false
	for raw in data.staff:
		if not _whole(raw,0,2) or int(raw) in staff: return false
		staff.append(int(raw))
	var room:=2*staff.size()
	for id in data.basket:
		if not id is String or not (items.has(id) or NAMES.has(id) or id in Orchard.SPECIES or id in TrailFood.BASIC or id in TrailFood.RARE): return false
		if not _whole(data.basket[id],1,room): return false
		basket[id]=int(data.basket[id])
		room-=basket[id]
	return true

static func _whole(v:Variant,lo:int,hi:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and floorf(v)==v
