extends RefCounted
## Permanent yard commissions. Decorative surfaces never occupy a planting
## square or alter collision. Hidden furniture retains its level and colour.
const IDS:=["lane","orchard","arbor"]
const TITLES:=["대문과 돌길","과수원 꽃밭","우물 옆 찻마루"]
const STEPS:=[
	["흙길","디딤돌","돌담 꽃길","대문 등불"],
	["빈 터","화분 한 쌍","계절 화단","나비 정원"],
	["빈 터","나무 평상","다과상","기와 정자"]]
const NOTES:=[
	["현관과 대문 사이에 돌을 놓아요.","서쪽 텃밭 길에도 돌과 꽃을 놓아요.","해가 지면 대문 양쪽에 등불을 밝혀요."],
	["과수 아래 작은 옹기 두 개를 놓아요.","계절 꽃과 서쪽 장독대가 생겨요. 장독 옆 E로 장을 돌봐요.","맑은 날에는 꽃을 찾아 나비가 날아와요."],
	["우물 오른쪽 평상 근처에서 C로 10분 쉬어요.","평상에 따뜻한 차와 찻잔을 내놓아요.","기와지붕과 흔들리는 등롱으로 단장해요."]]
const STYLES:=["비취","다홍","남빛"]
const WOOD:=[[1,3,5],[1,4,6],[3,5,8]]
const COST:=[[300,1500,4500],[200,1100,3200],[650,2750,7800]]
const JARS:=Vector2(40,52)
const BENCH:=Vector2(291,216)
var levels:=[0,0,0]
var styles:=[0,0,0]
var shown:=[true,true,true]

func level(id:String)->int:
	var i:=IDS.find(id)
	return int(levels[i]) if i>=0 else 0

func visible_level(i:int)->int:
	return levels[i] if i>=0 and i<3 and shown[i] else 0

func bench_at(p:Vector2)->bool:
	return visible_level(2)>0 and p.distance_squared_to(BENCH)<=34.0*34.0

func jars_at(p:Vector2)->bool:
	return visible_level(1)>=2 and Rect2(JARS-Vector2(72,42),Vector2(144,73)).has_point(p)

func quote(f,id:String)->Dictionary:
	var i:=IDS.find(id)
	if i<0:return {}
	var n:int=levels[i]
	var price:int=COST[i][n] if n<3 else 0
	var wood:int=WOOD[i][n] if n<3 else 0
	var reason:=""
	if not f.frontier or f.garden!=self:reason="현재 농장을 다시 확인해 주세요."
	elif n==3:reason="마지막 단계까지 꾸몄어요."
	elif f.item_count("wood")<wood:reason="목재 %d개 부족  ·  울타리 밖에서 장작나무를 베어 보세요."%(wood-f.item_count("wood"))
	elif f.coins<price:reason="%d원이 더 필요해요."%(price-f.coins)
	return {"id":id,"level":n,"name":STEPS[i][mini(3,n+1)],"price":price,"wood":wood,
		"reason":reason,"description":NOTES[i][mini(n,2)]}

func buy(f,id:String)->String:
	var offer:=quote(f,id)
	if offer.is_empty():return "어디를 꾸밀지 골라 주세요."
	if offer.reason!="":return offer.reason
	if not f._exchange({"wood":offer.wood},{}):return "목재가 부족해요."
	f.coins-=offer.price
	var i:=IDS.find(id)
	levels[i]+=1
	shown[i]=true
	return "%s 완성   ·   %s"%[offer.name,offer.description]

func cycle(id:String,step:=1)->bool:
	if level(id)==0:return false
	var i:=IDS.find(id)
	styles[i]=posmod(styles[i]+step,3)
	return true

func toggle(id:String)->bool:
	if level(id)==0:return false
	var i:=IDS.find(id)
	shown[i]=not shown[i]
	return true

func snapshot()->Dictionary:
	if levels==[0,0,0]:return {}
	return {"levels":levels.duplicate(),"styles":styles.duplicate(),"shown":shown.duplicate()}

static func _valid(v:Variant,limit:int)->bool:
	return (v is int or v is float) and is_finite(v) and v>=0 and v<=limit and int(v)==v

func restore(d:Variant)->bool:
	if not d is Dictionary or d.size()!=3:return false
	for key in ["levels","styles","shown"]:
		if not d.get(key) is Array or d[key].size()!=3:return false
	var next:=[0,0,0]
	var paint:=[0,0,0]
	for i in 3:
		if not _valid(d.levels[i],3) or not _valid(d.styles[i],2) or not d.shown[i] is bool:return false
		if d.levels[i]==0 and (d.styles[i]!=0 or not d.shown[i]):return false
		next[i]=int(d.levels[i])
		paint[i]=int(d.styles[i])
	if next==[0,0,0]:return false
	levels=next
	styles=paint
	shown=d.shown.duplicate()
	return true
