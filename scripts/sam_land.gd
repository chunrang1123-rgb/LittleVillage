extends RefCounted
## One row per sowing, not per plant. Farm area stays cleared after harvest.
## A forest row owns a permanent map coordinate until its last group is taken.
const Trail = preload("res://scripts/trail_walk.gd")
const Grass = preload("res://scripts/wildgrass.gd")
const MAX_UNITS := 1000
const MAX_SOW := 100
const MAX_FOREST := 10
const MAX_ROWS := 1256
const REACH := 50.0
const SPACING := 60.0
const LEGACY_SITE := Vector2(361,247)
const MOUNTAIN_LIMITS := {"backmountain":Rect2(24,53,1420,525),"range":Rect2(24,53,1820,700)}
const MOUNTAIN_BLOCKERS := {
	"backmountain":[Rect2(49,76,195,89),Rect2(402,77,188,92),Rect2(45,216,145,64),Rect2(462,220,109,59)],
	"range":[Rect2(55,69,207,82),Rect2(377,72,213,75),Rect2(74,215,119,59),Rect2(470,217,126,61)]
}
const MOUNTAIN_PATHS := {
	"backmountain":[Rect2(286,53,69,246),Rect2(188,162,245,42)],
	"range":[Rect2(288,53,67,246),Rect2(189,159,290,41)]
}
const PROTECTED := {
	"backmountain":[Vector2(320,285),Vector2(1362,410),Vector2(347,151),Vector2(219,174),Vector2(286,218)],
	"range":[Vector2(320,285),Vector2(286,151),Vector2(1710,165),Trail.SHRINE]
}
var capacity := 1
var fields: Array[Dictionary] = []
var _covers: Array[Dictionary] = []
var cover_units:int:
	get:
		var total := 0
		for crop in _covers:total += crop.units
		return total

func available() -> int:
	var free_units := capacity
	for row in fields:
		if row.zone == "farm":
			free_units -= row.units
	return free_units

func price(n:int) -> int:
	return n*1800 if n > 0 and n <= MAX_UNITS else 0

# Every cover planting has its own clock. A mature strip can wait through
# winter without losing its effect. Always use the oldest ready strips first.
func cover_price(n:int) -> int:
	return n*40 if n > 0 and n <= MAX_UNITS else 0

func cover_days(f) -> int:
	for crop in _covers:
		if crop.start+28 > f.day:return crop.start+28-f.day
	return 0

func prepared(f) -> int:
	var ready := 0
	for crop in _covers:
		if crop.start+28 > f.day:break
		ready += crop.units
	return ready

func plantable(f) -> int:
	return available()-cover_units+prepared(f)

func cover(f,n:int) -> String:
	if n < 1 or n > available()-cover_units:return "풋거름을 심지 않은 빈 땅을 골라 주세요."
	var cost := cover_price(n)
	if f.coins < cost:return "호밀 종자와 일손에 %d원이 필요해요." % cost
	f.coins -= cost
	if not _covers.is_empty() and _covers[-1].start == f.day:
		_covers[-1].units += n
	else:
		_covers.append({"start":f.day,"units":n})
	return "호밀 %d평 · 28일 뒤부터 심는 인삼은 정성 +1" % (n*100)

func _consume_cover(n:int) -> void:
	while n > 0:
		var take := mini(n,_covers[0].units)
		_covers[0].units -= take
		n -= take
		if _covers[0].units == 0:_covers.pop_front()

func seed_price(zone:String,n:int) -> int:
	if n < 1 or n > (MAX_SOW if zone == "farm" else MAX_FOREST):
		return 0
	return n*310 if zone == "farm" else (n*580 if zone in MOUNTAIN_BLOCKERS else 0)

func sow_energy(zone:String,n:int) -> int:
	return 5+n/2 if zone == "farm" else 5*n

func harvest_energy(zone:String,n:int) -> int:
	return 3+n/3 if zone == "farm" else 3*n

func care_energy(i:int) -> int:
	if i < 0 or i >= fields.size():return 0
	var extra:int = fields[i].units-1
	return 3 + (extra/5 if fields[i].zone == "farm" else extra)

func expand(f,n:int) -> String:
	if n < 1 or n > MAX_UNITS-capacity:
		return "100평씩, 모두 %d평까지 개간할 수 있어요." % (MAX_UNITS*100)
	var cost := price(n)
	if f.coins < cost:return "개간비 %d원이 필요해요." % cost
	f.coins -= cost
	capacity += n
	return "%d평 개간 완료 · 우리 인삼밭 %d평" % [n*100,capacity*100]

# Paths and stops share their coordinates with the world map. Validate the
# same whole-pixel spot that the marker, value estimate and save will use.
static func _terrain(zone:String,p:Vector2) -> String:
	if zone not in MOUNTAIN_BLOCKERS:
		return "산양삼은 뒷산이나 깊은 산에 직접 심어요."
	if not p.is_finite() or not MOUNTAIN_LIMITS[zone].grow(-15.0).has_point(p):
		return "산 안쪽으로 조금 더 걸어가세요."
	if absf(p.x-Trail._stream(p.y,zone=="backmountain")) < 39.0:
		return "물길과 다리에서 더 떨어진 곳을 찾아보세요."
	for rect in MOUNTAIN_BLOCKERS[zone]:
		if rect.grow(12.0).has_point(p):
			return "돌과 나무에서 조금 떨어져 심어요."
	for delta in [Vector2.ZERO,Vector2(10,0),Vector2(-10,0),Vector2(0,8),Vector2(0,-8)]:
		if Trail.blocked(zone,p+delta):
			return "바위와 나무가 없는 자리를 찾아보세요."
	for road in MOUNTAIN_PATHS[zone]:
		if road.grow(4.0).has_point(p):
			return "등산로 옆 풀밭으로 걸어가세요."
	for trail in Trail.ROUTES[zone]:
		for j in range(1,trail.size()-2,2):
			var a := Vector2(trail[j],trail[j+1])
			var b := Vector2(trail[j+2],trail[j+3])
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)) < trail[0]*.5+8:
				return "등산로 옆 풀밭으로 걸어가세요."
	for landmark in PROTECTED[zone]:
		if p.distance_to(landmark) < 27:return "오가는 길목에 자리를 비워 주세요."
	for stop in Trail.STOPS[zone]:
		if p.distance_to(stop[0]) < 26:return "채집터에서 조금 더 옮겨 심어요."
	for patch in Grass.STANDS[zone]:
		if p.distance_to(Vector2(patch[0],patch[1])) < 23:return "들풀을 피해서 심어요."
	return ""

static func _crowded(zone:String,p:Vector2,rows:Array[Dictionary]) -> bool:
	for row in rows:
		if row.zone == zone and p.distance_squared_to(Vector2(row.x,row.y)) < SPACING*SPACING:
			return true
	return false

func clearance(zone:String,p:Vector2) -> String:
	if not p.is_finite():return "산 안쪽으로 더 걸어가세요."
	var why := _terrain(zone,p.round())
	if not why.is_empty():return why
	if _crowded(zone,p.round(),fields):return "다른 산양삼 자리에서 더 떨어져 심어요."
	return ""

# Fictional microclimates. Properties and value depend solely on the saved
# coordinate, so a move, harvest of part of a group or reload keeps its grade.
static func _traits(zone:String,p:Vector2) -> PackedStringArray:
	var traits := PackedStringArray()
	if zone not in MOUNTAIN_BLOCKERS or not p.is_finite():return traits
	p = p.round()
	for grove in Trail.ISLANDS[zone]:
		if grove[4] == 1:continue
		if p.distance_to(Vector2(grove[0],grove[1])) <= maxf(grove[2],grove[3])+65:
			traits.append("숲그늘")
			break
	var across := absf(p.x-Trail._stream(p.y,zone=="backmountain"))
	if across >= 70 and across <= 200:traits.append("물안개")
	if p.y <= 210 or (zone == "range" and p.x > 1150):traits.append("산바람")
	return traits

func premium(zone:String,p:Vector2) -> int:
	return _traits(zone,p).size()*5

func habitat(zone:String,p:Vector2) -> String:
	if zone == "farm":return "해가림 밭"
	var traits := _traits(zone,p)
	return " · ".join(traits) if not traits.is_empty() else "보통 터"

static func _row(zone:String,p:Vector2,n:int,start:int,last:int,care:int,green:=false) -> Dictionary:
	return {"zone":zone,"x":roundi(p.x),"y":roundi(p.y),"units":n,"start":start,"last":last,"care":care,"green":green}

func sow(f,zone:String,p:Vector2,n:int) -> String:
	var home := zone == "farm"
	if not home and zone not in MOUNTAIN_BLOCKERS:return "인삼은 농장, 산양삼은 산에서 심어요."
	if n <= 0 or n > (MAX_SOW if home else MAX_FOREST):
		return "한 번에 100~10000평을 심어요." if home else "한 곳에 1~10무리를 심어요."
	if f._season_index() != (0 if home else 2):
		return "밭 인삼은 봄에 심어요. 가을엔 산에서 산양삼을 심어요." if home else "가을에 산양삼 씨앗을 심어요."
	var green := 0
	if home:
		if n > available():return "빈 밭 %d평 · 먼저 개간하거나 면적을 줄이세요." % (available()*100)
		if n > plantable(f):return "호밀이 더 자라야 해요. 오늘은 %d평까지 심을 수 있어요." % (plantable(f)*100)
		green = mini(n,prepared(f))
		p = Vector2.ZERO
	else:
		var why := clearance(zone,p)
		if not why.is_empty():return why
	var rows := 2 if green > 0 and green < n else 1
	if fields.size()+rows > MAX_ROWS:return "다 자란 삼을 거둔 뒤 다시 심어 주세요."
	var cost := seed_price(zone,n)
	if f.coins < cost:return "모종·씨앗 값 %d원이 필요해요." % cost
	var work := sow_energy(zone,n)
	if not f.vitals.spend(work):return "심으려면 기력이 %d 필요해요." % work
	f.coins -= cost
	if green > 0:
		_consume_cover(green)
		fields.append(_row(zone,p,green,f.day,f.day,1,true))
	if n > green:fields.append(_row(zone,p,n-green,f.day,f.day,0))
	if green > 0:return "인삼 %d평 · 호밀을 키운 %d평은 정성 +1" % [100*n,100*green]
	return "인삼 %d평을 심었어요. 4년 뒤부터 거둘 수 있어요." % (100*n) if home else "산양삼 %d무리를 심었어요. 7년 뒤부터 이곳에서 캐세요." % n

func near(i:int,zone:String,p:Vector2) -> bool:
	if i < 0 or i >= fields.size() or fields[i].zone != zone:return false
	if zone == "farm":return true
	return p.is_finite() and p.distance_squared_to(Vector2(fields[i].x,fields[i].y)) <= REACH*REACH

func age(f,i:int) -> int:
	return maxi(0,f.day-fields[i].start) if i >= 0 and i < fields.size() else 0

func _travel_hint(i:int) -> String:
	if i < 0 or i >= fields.size():return "삼밭을 골라 주세요."
	if fields[i].zone == "farm":return "농장으로 돌아가서 인삼밭을 돌보세요."
	var row := fields[i]
	return "%s의 표식 (%d, %d) 가까이 가세요." % ["뒷산" if row.zone=="backmountain" else "깊은 산",row.x,row.y]

func tend(f,i:int,zone:String,p:Vector2) -> String:
	if not near(i,zone,p):return _travel_hint(i)
	var row := fields[i]
	if row.care >= 12:return "열두 철을 정성껏 돌봤어요."
	if (row.last-1)/28 >= (f.day-1)/28:return "이번 철에는 이미 손봤어요."
	var work := care_energy(i)
	if not f.vitals.spend(work):return "돌보려면 기력이 %d 필요해요." % work
	row.care += 1
	row.last = f.day
	f.train_class("farm" if zone == "farm" else "forest",1)
	return ("%s · 정성 보너스 +%.1f%%" % ["해가림 손질" if zone == "farm" else "낙엽 덮기",row.care*2.5])

func quote(f,i:int,n:int) -> int:
	if i < 0 or i >= fields.size() or n < 1 or n > fields[i].units:return 0
	var row := fields[i]
	var k := 0 if row.zone == "farm" else 1
	var days := age(f,i)
	var first:int = f.heirloom.FIRST[k]
	if days < first:return 0
	var t := clampf(float(days-first)/(f.heirloom.PEAK[k]-first),0,1)
	var base := lerpf(f.heirloom.PRICE[k],f.heirloom.FINE[k],t)
	var bonus:float = row.care*2.5+premium(row.zone,Vector2(row.x,row.y))
	# Round once per unit so collecting in pieces can't change the total.
	return n*roundi(base*(1.0+bonus*.01))

func collect(f,i:int,zone:String,p:Vector2,n:int) -> String:
	if not near(i,zone,p):return _travel_hint(i)
	var row := fields[i]
	if n < 1 or n > row.units:return "거둘 양을 다시 정하세요."
	var amount := quote(f,i,n)
	if amount <= 0:return "밭 인삼은 4년, 산양삼은 7년 뒤부터 캐요."
	var work := harvest_energy(zone,n)
	if not f.vitals.can_spend(work):return "수확하려면 기력이 %d 필요해요." % work
	var k := 0 if zone == "farm" else 1
	if not f.heirloom.deposit(k,n,amount,age(f,i)):return "곳간을 먼저 비워 주세요."
	f.vitals.spend(work)
	row.units -= n
	if row.units == 0:fields.remove_at(i)
	f.train_class("farm" if k==0 else "forest",4)
	return "%s %d묶음 입고 · 출하가 %d원" % [f.heirloom.NAMES[k],n,amount]

func snapshot() -> Dictionary:
	if capacity == 1 and fields.is_empty() and _covers.is_empty():return {}
	return {"capacity":capacity,"fields":fields.duplicate(true),"covers":_covers.duplicate(true)}

func migrate(old) -> bool:
	fields.clear()
	_covers.clear()
	capacity = 1
	if old.start[0]>0:fields.append(_row("farm",Vector2.ZERO,1,old.start[0],old.last[0],old.care[0]))
	if old.start[1]>0:fields.append(_row("backmountain",LEGACY_SITE,1,old.start[1],old.last[1],old.care[1]))
	return true

static func _int_ok(n:Variant,low:int,high:int) -> bool:
	return (n is int or n is float) and is_finite(n) and n >= low and n <= high and floorf(n) == n

func restore(data:Variant,day:int) -> bool:
	if not data is Dictionary or day < 1 or day > 4000000:return false
	if data.is_empty():
		capacity = 1
		fields.clear()
		_covers.clear()
		return true
	if data.size()!=3 or not _int_ok(data.get("capacity"),1,MAX_UNITS):return false
	if not data.get("fields") is Array or data.fields.size() > MAX_ROWS:return false
	if not data.get("covers") is Array or data.covers.size() > data.capacity:return false
	var loaded:Array[Dictionary] = []
	var cover_rows:Array[Dictionary] = []
	var total := 0
	var prev := 0
	for crop in data.covers:
		if not crop is Dictionary or crop.size()!=2:return false
		if not _int_ok(crop.get("start"),prev+1,day) or not _int_ok(crop.get("units"),1,MAX_UNITS):return false
		prev = int(crop.start)
		total += int(crop.units)
		if total > data.capacity:return false
		cover_rows.append({"start":prev,"units":int(crop.units)})
	for row in data.fields:
		if not row is Dictionary or row.size()!=8 or not row.get("zone") is String:return false
		if not row.get("green") is bool:return false
		var zone:String = row.zone
		var home := zone=="farm"
		if not home and zone not in MOUNTAIN_BLOCKERS:return false
		if not _int_ok(row.get("units"),1,MAX_SOW if home else MAX_FOREST):return false
		if not _int_ok(row.get("start"),1,day) or not _int_ok(row.get("last"),int(row.start),day):return false
		var start := int(row.start)
		var last := int(row.last)
		if (start-1)%112/28 != (0 if home else 2):return false
		if row.green and (not home or start <= 28):return false
		var initial := int(row.green)
		if not _int_ok(row.get("care"),initial,mini(12,initial+(last-1)/28-(start-1)/28)):return false
		if (row.care == initial) != (last == start):return false
		if not _int_ok(row.get("x"),0,2000) or not _int_ok(row.get("y"),0,1000):return false
		var p := Vector2(row.x,row.y)
		if home:
			total += int(row.units)
			if total > data.capacity or p != Vector2.ZERO:return false
		elif not _terrain(zone,p).is_empty() or _crowded(zone,p,loaded):
			return false
		loaded.append(_row(zone,p,int(row.units),start,last,int(row.care),row.green))
	capacity = int(data.capacity)
	fields = loaded
	_covers = cover_rows
	return true
