extends RefCounted
## One outdoor layer, shared by construction, movement, art and the saved game.
## World-space centers align with the larger (48 pixel) farm plot grid.
const Courtyard=preload("res://scripts/courtyard.gd")
const TILE:=24
const ORIGIN:=Vector2(75,450)
const IDS:=["dirt","wood","stone","concrete","cord","rail","mesh","electric","lamp","bench","scarecrow","flowers"]
const LABELS:=["흙길","널빤지 길","돌길","콘크리트 길","나일론 끈","나무 울타리","철망 울타리","전기 울타리","태양광 등","평상","허수아비","들꽃 화단"]
const PRICES:=[0,15,50,130,4,24,85,220,360,240,320,45]
const PERKS:=["길 표시","이동 +10%","이동 +18%","이동 +28%","둘러싸면 방어 30%","둘러싸면 방어 55%","둘러싸면 방어 80%","둘러싸면 방어 100%","밤에 자동 점등","C  앉아서 쉬기","주변 작물 보호","평상 옆에 기력 +2"]
const PATHS:=["dirt","wood","stone","concrete"]
const FENCES:=["cord","rail","mesh","electric"]
const DEFENSE:=[30,55,80,100]
const SPEED:=[1.0,1.10,1.18,1.28]
const LIMITS:=Rect2(-245,-140,1689,765)
const MAX_CELLS:=2304
const DIRECTIONS:=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN,Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]
var _tiles:={}
var _spares:={}
var _enclosures:={}
# Total paid pieces includes those in storage. Picking up an item must always fit.
var _owned:=0

static func snap(p:Vector2)->Vector2:
	return ((p-ORIGIN)/TILE).round()*TILE+ORIGIN

func cells()->Array:
	return _tiles.keys()

func at(pos:Vector2)->String:
	return _tiles.get(snap(pos),"")

func stock(id:String)->int:
	return _spares.get(id,0)

func speed(pos:Vector2)->float:
	var i:=PATHS.find(at(pos))
	return SPEED[i] if i>=0 else 1.0

func near(pos:Vector2,id:String,radius:=42.0)->bool:
	for p in _tiles:
		if _tiles[p]==id and pos.distance_squared_to(p)<=radius*radius:return true
	return false

func overlaps(rect:Rect2,include_paths:=true)->bool:
	var grown:=rect.grow(12)
	for p in _tiles:
		if grown.has_point(p) and p.x>grown.position.x and p.y>grown.position.y and (include_paths or _tiles[p] not in PATHS):return true
	return false

static func _in_bounds(p:Vector2)->bool:
	return p.is_finite() and LIMITS.encloses(Rect2(p-Vector2(12,12),Vector2(24,24)))

func allowed_site(farm,pos:Vector2,id:String)->bool:
	var p:=snap(pos)
	if id not in IDS or not _in_bounds(p):return false
	var shape:=Rect2(p-Vector2(12,12),Vector2(24,24))
	# A road can pass through the opening, never through a permanent rail.
	# The gate and the two road tiles are offset by just three pixels.
	var gate:=absf(p.x-Courtyard.GATE.x)<Courtyard.GATE_HALF and absf(p.y-Courtyard.GATE.y)<20
	if gate and id not in PATHS:return false
	if not gate:
		for rail in Courtyard.rails(Courtyard.BASE_YARD):
			if shape.intersects(rail):return false
	for r in farm.site_plan._sites(farm,"").values():
		if shape.intersects(r):return false
	if shape.intersects(Rect2(646,224,211,175)) or shape.intersects(Rect2(721,118,100,111)):return false
	for tree in farm.fields.wild:
		if shape.intersects(Rect2(tree-Vector2(16,16),Vector2(32,32))):return false
	for marker in [Vector2(900,50),Vector2(32,607),Vector2(1400,350),Vector2(802,100),Vector2(290,470),Vector2(740,580),Vector2(740,620),Vector2(966,170),Vector2(713,562),Vector2(-222,66),Vector2(-215,153),Vector2(-218,245),Vector2(515,-115),Vector2(569,390),Vector2(601,390)]:
		if shape.grow(3).has_point(marker):return false
	return true

func quote(farm,pos:Vector2,id:String)->Dictionary:
	var old:=at(pos)
	var q:={"reason":"","price":0,"stock":stock(id),"upgrade":false}
	if id=="":
		if old=="":q.reason="거둘 시설이 없어요."
	elif id not in IDS:q.reason="시설을 골라 주세요."
	elif old==id:q.reason="이미 놓여 있어요."
	elif not allowed_site(farm,pos,id):q.reason="다른 시설이나 나무가 없는 빈터를 골라 주세요."
	elif q.stock==0:
		q.price=PRICES[IDS.find(id)]
		if ((old in PATHS and id in PATHS) or (old in FENCES and id in FENCES)) and IDS.find(id)>IDS.find(old):
			q.upgrade=true
			q.price-=PRICES[IDS.find(old)]
		if farm.coins<q.price:q.reason="소지금이 부족해요."
		elif id!="dirt" and _owned>=MAX_CELLS and (not q.upgrade or old=="dirt"):
			q.reason="시설 보유 한도예요. 보관 중인 시설을 사용해 주세요."
	return q

func act(farm,pos:Vector2,id:String)->String:
	var q:=quote(farm,pos,id)
	if q.reason!="":return q.reason
	var p:=snap(pos)
	var old:=at(p)
	if old!="" and old!="dirt" and not q.upgrade:_spares[old]=stock(old)+1
	if id!="" and id!="dirt" and q.stock==0 and (not q.upgrade or old=="dirt"):_owned+=1
	if q.stock>0:
		if q.stock==1:_spares.erase(id)
		else:_spares[id]=q.stock-1
	farm.coins-=int(q.price)
	if id=="":_tiles.erase(p)
	else:_tiles[p]=id
	if old in FENCES or id in FENCES:_enclosures.clear()
	return ""

func flower_seat(pos:Vector2)->bool:
	for p in _tiles:
		if _tiles[p]=="bench" and pos.distance_squared_to(p)<=42*42 and near(p,"flowers",36.0):return true
	return false

func plan(f,points:Array,id:String)->Dictionary:
	var price:=0
	var bad:=[]
	var reason:=""
	var todo:=[]
	# Simulate a batch against a separate ledger. Never debit live funds until
	# the entire preview passes, even when upgrading mixed grades of fence.
	var limit:=MAX_CELLS*int(PRICES.max())
	var sim=get_script().new()
	var ledger={"coins":f.coins,"fields":f.fields,"site_plan":f.site_plan,"frontier":f.frontier,"buildings":f.buildings,"_housing":f._housing}
	if points.size()>1:
		sim.restore(snapshot())
		ledger.coins=limit
	for p in points:
		var issue:String
		if points.size()==1:
			var offer:Dictionary=quote(f,p,id)
			issue=offer.reason
			price=offer.price
		else:
			if sim.at(p)==id:continue
			if sim.at(p)!="" and (id in PATHS)!=(sim.at(p) in PATHS):
				issue="다른 시설을 거둔 뒤 연결하세요."
			elif sim.at(p)!="" and sim.at(p) not in FENCES and sim.at(p) not in PATHS:
				issue="기존 시설을 먼저 거둬 주세요."
			elif IDS.find(sim.at(p))>IDS.find(id):
				issue="상급 자재를 만나면 한 칸씩 교체하세요."
			else:issue=sim.act(ledger,p,id)
		if issue!="":
			if reason=="":reason=issue
			bad.append(p)
		else:todo.append(p)
	if points.size()>1:
		price=limit-ledger.coins
		if price>f.coins and reason=="":reason="%d원이 필요해요. 소지금이 부족해요."%price
	if todo.is_empty() and reason=="":reason="이미 설치한 구간이에요."
	return {"points":points,"todo":todo,"bad":bad,"price":price,"reason":reason}

func apply_order(f,points:Array,id:String)->String:
	var old:=snapshot()
	var cash:int=f.coins
	for p in points:
		var issue:=act(f,p,id)
		if issue!="":
			restore(old)
			f.coins=cash
			return issue
	return ""

func defense(pos:Vector2)->int:
	var origin:=snap(pos)
	if _enclosures.has(origin):return _enclosures[origin]
	if at(origin) in FENCES or not _in_bounds(origin):return 0
	var value:=0
	for tier in 4:
		if not _enclosed(origin,tier):break
		value=DEFENSE[tier]
	_enclosures[origin]=value
	return value

func _enclosed(origin:Vector2,tier:int)->bool:
	var bounds:=Rect2(origin,Vector2.ZERO)
	for p in _tiles:
		if FENCES.find(_tiles[p])>=tier:bounds=bounds.expand(p)
	if bounds.size.x<2*TILE or bounds.size.y<2*TILE:return false
	bounds=bounds.grow(-1)
	if not bounds.has_point(origin):return false
	var visited:={}
	visited[origin]=true
	var open:=[origin]
	while not open.is_empty():
		var p:Vector2=open.pop_back()
		for dir in DIRECTIONS:
			var next:Vector2=p+dir*TILE
			if visited.has(next):continue
			if FENCES.find(_tiles.get(next,""))>=tier:continue
			if not bounds.has_point(next):return false
			visited[next]=true
			open.append(next)
	return true

func snapshot()->Dictionary:
	var tiles:=[]
	for p in _tiles:tiles.append([int(p.x),int(p.y),_tiles[p]])
	return {"tiles":tiles,"spares":_spares.duplicate()}

static func _integer(v:Variant)->bool:
	return (v is int or v is float) and is_finite(v) and floorf(v)==v

func restore(data:Variant)->bool:
	if not data is Dictionary:return false
	if not data.is_empty() and (data.size()!=2 or not data.has("tiles") or not data.has("spares")):return false
	var tiles=data.get("tiles",[])
	var spares=data.get("spares",{})
	if not tiles is Array or tiles.size()>MAX_CELLS or not spares is Dictionary:return false
	var fresh:={}
	var reserve:={}
	var total:=0
	for row in tiles:
		if not row is Array or row.size()!=3 or not _integer(row[0]) or not _integer(row[1]):return false
		var p:=Vector2(row[0],row[1])
		if not _in_bounds(p) or p!=snap(p) or fresh.has(p) or not row[2] is String or row[2] not in IDS:return false
		if row[2]!="dirt":total+=1
		fresh[p]=row[2]
	for id in spares:
		var n=spares[id]
		if not id is String or id not in IDS or id=="dirt" or not _integer(n) or n<1 or n>MAX_CELLS:return false
		total+=int(n)
		if total>MAX_CELLS:return false
		reserve[id]=int(n)
	_owned=total
	_tiles=fresh
	_spares=reserve
	_enclosures.clear()
	return true
