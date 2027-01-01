extends RefCounted
## Finish work is paid from the farm's supplies. Furnishings are purchased
## complete. Item indices never change when the player packs up or moves.
const Wings=preload("res://scripts/home_wings.gd")
const WIDTH:=9
const HEIGHT:=4
const LIMIT:=144
const FINISH:=["소박한 구들방","소나무 한실","참나무 별장","산빛 누각"]
const WORKS:=["한지 창호와 소나무 마루","참나무 내장과 넓은 전망창","전면 통창과 석재 바닥"]
const TIERS:=[1,2,4]
const PRICES:=[1800,12600,72000]
const STOCK:=[{"wood":4},{"wood":9,"iron":2},{"wood":16,"iron":4,"quartz":3}]
const MATERIALS:={"wood":"목재","iron":"철","quartz":"석영"}
const COLORS:=["원목","비취","다홍"]
const GROUPS:=["침실","거실","부엌","휴식","소품"]
# Store order is a presentation detail. Persistent rows use the string IDs.
# label, width, depth, installed retail price, minimum finish level
const CATALOG:={
	"bed":["원목 침대",2,2,2700,1],
	"wardrobe":["장롱",2,1,3600,1],
	"vanity":["거울 화장대",2,1,6800,2],
	"blanket":["누비 이부자리",2,2,480,0],
	"bench":["긴 나무 의자",2,1,540,0],
	"chest":["반닫이",1,1,590,0],
	"sofa":["패브릭 소파",3,1,8900,2],
	"armchair":["창가 안락의자",1,1,1900,1],
	"low_table":["나무 소반",2,1,450,0],
	"bookcase":["서가",2,1,3100,1],
	"desk":["서재 책상",2,1,2200,1],
	"tv":["대형 벽면 TV",2,1,17800,3],
	"sink":["원목 개수대",2,1,1600,1],
	"island":["석재 아일랜드",3,1,15900,3],
	"fridge":["양문 냉장고",1,1,9500,2],
	"dining":["가족 식탁",2,2,4300,1],
	"stove":["조리대",2,1,2500,1],
	"cabinet":["찬장",2,1,980,0],
	"bath":["편백 욕조",2,2,12500,2],
	"basin":["돌 세면대",1,1,2100,1],
	"sauna":["개인 사우나",2,2,25600,3],
	"tea":["다기 찻상",2,1,1350,1],
	"screen":["한지 병풍",2,1,3400,1],
	"fireplace":["석재 벽난로",2,1,18500,3],
	"lamp":["한지 등",1,1,330,0],
	"plant":["실내 화분",1,1,210,0],
	"vase":["달항아리",1,1,1500,1],
	"bonsai":["소나무 분재",1,1,4800,2],
	"rug":["직조 깔개",3,2,750,0],
	"gramophone":["축음기",1,1,12500,3]
}
# Fixtures that used to be baked into each room now move with the family.
# A later room's kit isn't accessible until its extension has been built.
const START:=[
	["blanket",0,0,1],["chest",0,7,0],["lamp",0,2,0],
	["low_table",1,3,2],["bench",1,3,0],["cabinet",1,7,0],
	["rug",2,3,1],["plant",2,0,0],["bench",2,6,0],
	["sink",3,1,0],["stove",3,3,0],["cabinet",3,6,0],
	["screen",4,0,0],["blanket",4,6,1],["lamp",4,5,0],
	["tea",5,3,1],["bench",5,6,0],["plant",5,0,0]]
var tier:=0
var finish:=0
var rooms:=1
var items:=_first()
# Both whole-house arrangements share purchases. Each piece has one stable
# index, even when it is on the floor in A and in storage in B.
var alternate:Array=[]
var other_finish:=0
var side:=0

func change_layout()->void:
	if alternate.is_empty():
		alternate=items.duplicate(true)
		other_finish=finish
	var prev:=items
	items=alternate
	alternate=prev
	var style:=finish
	finish=other_finish
	other_finish=style
	side=1-side

func has_in(room:int,kind:String)->bool:
	for item in items:
		if item.room==room and item.kind==kind:return true
	return false


static func _first()->Array:
	var result:=[]
	for row in START:
		result.append(_piece(row[0],row[1],row[2],row[3],0,0))
	return result

static func _piece(kind:String,room:int,x:int,y:int,rotation:int,palette:int)->Dictionary:
	return {"kind":kind,"room":room,"x":x,"y":y,"rotation":rotation,"palette":palette}

static func size_of(kind:String,rotation:int)->Vector2i:
	var row:Array=CATALOG[kind]
	return Vector2i(row[1],row[2]) if rotation%2==0 else Vector2i(row[2],row[1])

static func footprint(item:Dictionary)->Rect2i:
	return Rect2i(Vector2i(item.x,item.y),size_of(item.kind,item.rotation))

func enter(f)->void:
	rooms=clampi(Wings.level(f),1,6)

func owned(i:int)->bool:
	return i>=0 and i<items.size() and (i>=START.size() or START[i][1]<rooms)

func count_placed()->int:
	var n:=0
	for i in items.size():
		if owned(i) and items[i].room>=0:n+=1
	return n

func comfort()->int:
	# Initial furniture has no effect on old saves or first-day rest.
	var kinds:={}
	for i in range(START.size(),items.size()):
		if items[i].room>=0:kinds[items[i].kind]=true
	return tier+int(kinds.size()>=3)+int(kinds.size()>=6)

func refinish(style:int)->bool:
	if style<0 or style>tier:return false
	finish=style
	return true

func quote(f,kind:String)->Dictionary:
	var upgrading:=kind=="finish"
	if not upgrading and not CATALOG.has(kind):return {}
	var next:=mini(tier+1,3)
	var label:String=FINISH[next] if upgrading else CATALOG[kind][0]
	var price:int=0
	var needs:Dictionary={}
	var reason:=""
	if upgrading:
		if tier==3:reason="가장 높은 단계까지 고쳤어요."
		else:
			price=PRICES[tier]
			needs=STOCK[tier].duplicate()
			if Wings.level(f)<TIERS[tier]:reason="%s부터 시공할 수 있어요."%Wings.NAMES[TIERS[tier]-1]
	else:
		price=CATALOG[kind][3]
		var required:int=CATALOG[kind][4]
		if tier<required:reason="%s 공사 후 주문할 수 있어요."%FINISH[required]
		elif items.size()>=LIMIT:reason="집과 보관함을 모두 채웠어요."
	if not f.frontier or f.interior!=self:reason="현재 살고 있는 집을 확인해 주세요."
	if reason=="" and f.coins<price:reason="%d원이 더 필요해요."%(price-f.coins)
	for id in needs:
		if reason=="" and f.item_count(id)<needs[id]:reason="%s %d개가 더 필요해요."%[MATERIALS[id],needs[id]-f.item_count(id)]
	return {"kind":kind,"name":label,"price":price,"needs":needs,"reason":reason,"tier":tier}

# Everyone can inspect all three schemes before saving up. Only the next
# unbuilt stage can become a payable order.
func estimate(f,stage:int)->Dictionary:
	if stage<=tier or stage>TIERS.size():return {}
	if stage==tier+1:return quote(f,"finish")
	return {"kind":"finish","name":FINISH[stage],"price":PRICES[stage-1],
		"needs":STOCK[stage-1].duplicate(),"tier":tier,
		"reason":"%s부터 먼저 시공해 주세요."%FINISH[tier+1]}

func buy(f,kind:String)->String:
	var offer:=quote(f,kind)
	if offer.is_empty():return "주문할 품목을 확인해 주세요."
	if offer.reason!="":return offer.reason
	if not f._exchange(offer.needs,{}):return "재료를 다시 확인해 주세요."
	f.coins-=offer.price
	enter(f)
	if kind=="finish":
		tier+=1
		finish=tier
		return "%s 완공  ·  집에서 쉴 때 기력 +%d"%[FINISH[tier],comfort()]
	items.append(_piece(kind,-1,0,0,0,0))
	if not alternate.is_empty():alternate.append(_piece(kind,-1,0,0,0,0))
	return "%s 주문 완료  ·  보관함에서 꺼내 놓으세요."%offer.name

static func _fits(list:Array,index:int,candidate:Dictionary)->bool:
	var box:=footprint(candidate)
	if not Rect2i(0,0,WIDTH,HEIGHT).encloses(box):return false
	for i in list.size():
		if index==i or list[i].room!=candidate.room:continue
		if (list[i].kind=="rug")!=(candidate.kind=="rug"):continue
		if box.intersects(footprint(list[i])):return false
	return true

func fits(index:int,room:int,x:int,y:int,rotation:int,palette:int)->bool:
	if not owned(index) or room<0 or room>=rooms or rotation<0 or rotation>3 or palette<0 or palette>2:return false
	if x<0 or y<0 or x>=WIDTH or y>=HEIGHT:return false
	return _fits(items,index,_piece(items[index].kind,room,x,y,rotation,palette))

func put(index:int,room:int,x:int,y:int,rotation:=0,palette:=0)->bool:
	if not fits(index,room,x,y,rotation,palette):return false
	items[index]=_piece(items[index].kind,room,x,y,rotation,palette)
	return true

func store(index:int)->bool:
	if not owned(index) or items[index].room<0:return false
	var current:Dictionary=items[index]
	items[index]=_piece(current.kind,-1,0,0,current.rotation,current.palette)
	return true

func snapshot()->Dictionary:
	if tier==0 and items==_first() and alternate.is_empty():return {}
	var result:={"tier":tier,"finish":finish,"items":items.duplicate(true)}
	if not alternate.is_empty():
		result["layout"]={"side":side,"finish":other_finish,"items":alternate.duplicate(true)}
	return result

static func _whole(v:Variant,m:int,n:int)->bool:
	return (v is int or v is float) and is_finite(v) and floor(v)==v and v>=m and v<=n

func restore(data:Variant,home_tier:int)->bool:
	if home_tier<1 or home_tier>6 or not data is Dictionary:return false
	if data.size()!=(4 if data.has("layout") else 3):return false
	if not _whole(data.get("tier"),0,3) or not data.get("items") is Array:return false
	var level:=int(data.tier)
	if not _whole(data.get("finish"),0,level):return false
	if level>0 and home_tier<TIERS[level-1]:return false
	if data.items.size()<START.size() or data.items.size()>LIMIT:return false
	var rows:=_validated(data.items,level,home_tier)
	if rows.is_empty():return false
	var second:Array=[]
	var other:=0
	var selected:=0
	if data.has("layout"):
		var spare:Variant=data.layout
		if not spare is Dictionary or spare.size()!=3 or not spare.get("items") is Array:return false
		if not _whole(spare.get("side"),0,1) or not _whole(spare.get("finish"),0,level):return false
		if spare.items.size()!=rows.size():return false
		second=_validated(spare.items,level,home_tier)
		if second.is_empty():return false
		for i in rows.size():
			if rows[i].kind!=second[i].kind:return false
		other=int(spare.finish)
		selected=int(spare.side)
	tier=level
	finish=int(data.finish)
	rooms=home_tier
	items=rows
	alternate=second
	other_finish=other
	side=selected
	return true

static func _validated(source:Array,level:int,home_tier:int)->Array:
	var rows:=[]
	var base:=_first()
	for i in source.size():
		var v:Variant=source[i]
		if not v is Dictionary or v.size()!=6 or not v.get("kind") is String or not CATALOG.has(v.kind):return []
		if not _whole(v.get("room"),-1,5) or not _whole(v.get("rotation"),0,3) or not _whole(v.get("palette"),0,2):return []
		if not _whole(v.get("x"),0,WIDTH-1) or not _whole(v.get("y"),0,HEIGHT-1):return []
		var item:=_piece(v.kind,int(v.room),int(v.x),int(v.y),int(v.rotation),int(v.palette))
		if i<START.size():
			if item.kind!=base[i].kind:return []
			if base[i].room>=home_tier:
				if item!=base[i]:return []
				rows.append(item)
				continue
		elif CATALOG[item.kind][4]>level:return []
		if item.room>=home_tier:return []
		if item.room==-1:
			if item.x!=0 or item.y!=0:return []
		elif not _fits(rows,-1,item):return []
		rows.append(item)
	return rows
