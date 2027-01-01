extends RefCounted
## Local fictional clearing prices. Inputs are independent of UI, visits, FPS,
## the engine's global RNG and the order in which products are requested.
const BID_MIN:=82
const BID_MAX:=113
const BUYERS := ["반찬집","백반집","여관"]
var _key := ""
var _values := {}

static func group(f,id:String)->int:
	if id in f.CROPS or id in f.SPECIAL_CROPS:return 0
	if id in f.FRUIT_PRICES:return 1
	if id in f.StreamFishing.FISH:return 2
	return -1

static func _roll(seed_value:int,day:int,stream:String,modulus:int)->int:
	# Integer avalanche after the string hash avoids adjacent dates giving
	# near-identical results. Multiplication stays within signed int64.
	var x:=("%s/%d/%d"%[stream,seed_value,day]).hash() & 0x7fffffff
	x=((x ^ (x>>16))*73244475) & 0x7fffffff
	x=((x ^ (x>>16))*73244475) & 0x7fffffff
	return (x ^ (x>>16)) % modulus

static func _supply(seed_value:int,period:int,id:String)->int:
	var n:=_roll(seed_value,period,id,100)
	if n<8:return -54+n
	if n>=92:return 50+(n-92)*3
	return (n-50)*2/3

static func season_effect(f,id:String,day:int)->int:
	# More lots arrive in harvest season. Balance "+3" off season
	# against "-9" in a single harvest season.
	var season:=(day-1)%112/28
	if id in f.FRUIT_PRICES:return -9 if season==(1 if id=="peach" else 2) else 3
	if id in f.CROPS:
		var seasons:Array=f.CROPS[id].seasons
		return 3*seasons.size()-(12 if ["Spring","Summer","Autumn","Winter"][season] in seasons else 0)
	return 0

# The advance bulletin is computed from the same growing year as the price,
# never retroactively from a price change. Result fields stay hidden until
# the order window opens. No player action is required for the news to resolve.
const ANNUAL := ["potato","onion","tomato","cucumber"]
const SEASONAL := [
	["potato","onion","tomato","cucumber","springbell"],
	["peach","corn","pepper","zucchini","honeybean"],
	["apple","pear","buckwheat","ember_pumpkin","pepper"],
	["frostleaf","fish_yellowtail","fish_mountain_trout","fish_carp"]
]
const ROUTINE := ["carrot","lettuce","honeybean","fish_minnow","fish_pale_chub"]
const SPECULATIVE := ["onion","potato","pepper","peach","fish_yellowtail","fish_red_bream","frostleaf"]
const RANGES := [[90,110],[65,145],[25,210]]
const TIERS := ["안정형","일반형","변동형"]
const SOURCES := ["학교 급식","장터 식당","계곡 민박","단풍 장터","눈꽃 축제"]

static func tier(f,id:String)->int:
	if id in ROUTINE:return 0
	if id in SPECULATIVE or id in f.SPECIAL_CROPS:return 2
	if id in f.StreamFishing.FISH and f.StreamFishing.FISH[id].rare:return 2
	return 1

static func _name(f,id:String)->String:
	if id in f.CROPS:return f.CROPS[id].label
	if id in f.StreamFishing.FISH:return f.StreamFishing.FISH[id].label
	return {"peach":"복숭아","apple":"사과","pear":"배"}.get(id,id)

static func news(f,day:int,annual:bool)->Dictionary:
	var seed_value:int=f.fields.seed
	var year:=(day-1)/112
	var season:=(day-1)%112/28
	var school:String=ANNUAL[(_roll(seed_value,0,"school",ANNUAL.size())+year)%ANNUAL.size()]
	var serial:=year if annual else (day-1)/14
	var onset:=year*112+9 if annual else serial*14+8
	var source:String=SOURCES[0 if annual else season+1]
	var id:=school
	if not annual:
		var pool:Array=SEASONAL[season].duplicate()
		pool.erase(school)
		id=pool[(_roll(seed_value,year,source,pool.size())+serial)%pool.size()]
	var phase:="소문"
	var bonus:=0
	if day>=onset:
		var roll:=_roll(seed_value,serial,"contract"+source,10)
		if roll<6:
			phase="주문 확정"
			bonus=21 if annual else 42
		elif roll<8:
			phase="주문 축소"
			bonus=4 if annual else 8
		else:
			phase="계약 무산"
			bonus=-20 if annual else -39
	var item:=_name(f,id)
	var lead:="올해" if annual else "이번에"
	var text:="%s %s 쪽에서 %s 주문을 늘릴 거래요. %d일 뒤에 정해진대요."%[lead,source,item,onset-day]
	if phase=="주문 확정":text="%s 쪽에서 %s 주문을 늘렸대요. 출하량도 살펴봐요."%[source,item]
	elif phase=="주문 축소":text="%s 쪽에서 %s 주문을 조금만 늘린대요. 소문보다 적네요."%[source,item]
	elif phase=="계약 무산":text="%s 쪽에서 %s 계약을 접었대요. 준비해 둔 물량이 남겠어요."%[source,item]
	return {"id":id,"name":item,"source":source,"onset":onset,"phase":phase,"bonus":bonus,"text":text}

static func quote(f,id:String,day:int,base:int,bulletins:=[])->Dictionary:
	var kind:=group(f,id)
	if kind<0 or day<1:return {"unit":base,"why":"기준 단가","rate":100}
	var seed_value:int=f.fields.seed
	var span:=[4,5,3][kind] as int
	var offset:=day+_roll(seed_value,0,id+"phase",span)
	var period:=offset/span
	var a:=_supply(seed_value,period,id)
	var b:=_supply(seed_value,period+1,id)
	var supply:=roundi(lerpf(a,b,(offset%span)/float(span)))
	var demand:=_roll(seed_value,day/2,"orders%d"%kind,27)-13
	var pulse:=_roll(seed_value,day,id+"day",15)-7
	var seasonal:=season_effect(f,id,day)
	var band:=tier(f,id)
	var limits:Array=RANGES[band]
	var special:=""
	var order:=0
	if bulletins.is_empty():bulletins=[news(f,day,true),news(f,day,false)]
	for note in bulletins:
		if note.id==id and note.bonus!=0:
			order=note.bonus
			special=note.source+" "+note.phase
	var amplitude:float=[0.22,0.78,1.52][band]
	var rate:=clampi(100+roundi((supply+demand+pulse+seasonal+order)*amplitude),limits[0],limits[1])
	var why:="평소와 비슷한 반입량"
	if absi(supply)>=maxi(absi(demand),11):
		if supply>0:why=["출하 지연으로 물량 부족","선별을 통과한 과일 부족","조업 부진으로 위판량 감소"][kind]
		else:why=["한꺼번에 몰린 출하 물량","여러 과수원에서 동시 출하","풍어로 위판장에 물량 집중"][kind]
	elif absi(demand)>=maxi(6,absi(seasonal)):
		why="식당 단체 주문 증가" if demand>0 else "식당 주문이 뜸한 날"
	elif seasonal<=-3:why="제철 수확물 반입 증가"
	elif seasonal>=3:why="제철이 지나 재고 감소"
	elif absi(pulse)>4:why="장터 손님 증가" if pulse>0 else "한산한 장터"
	if special!="":
		why=special+(" · 출하 집중" if supply<-16 else (" · 물량 부족" if supply>16 else ""))
	return {"unit":roundi(base*rate/100.0),"rate":rate,"why":why,"order":order}

func catalog(f)->Dictionary:
	if not f.frontier:return f.base_prices()
	var key:="%d/%d"%[f.fields.seed,f.day]
	if key!=_key:
		_values=f.base_prices()
		var notes:=[news(f,f.day,true),news(f,f.day,false)]
		for id in _values:
			if group(f,id)>=0:_values[id]=quote(f,id,f.day,_values[id],notes).unit
		_key=key
	return _values.duplicate()

static func bids(f,id:String,date:=0)->Array[int]:
	var result:Array[int]=[]
	if not f.frontier or group(f,id)<0:return result
	var day:int=f.day if date==0 else date
	var price:int=quote(f,id,day,f.base_prices()[id]).unit
	for i in BUYERS.size():
		var pct:=BID_MIN+_roll(f.fields.seed,day,id+"bid%d"%i,BID_MAX-BID_MIN+1)
		result.append(roundi(price*pct/100.0))
	return result
