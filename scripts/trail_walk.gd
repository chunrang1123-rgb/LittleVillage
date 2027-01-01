extends RefCounted
## The village road renderer also paints these world-space dirt and gravel paths.
## Only the last harvest date at each stop is saved. Scenery never consumes RNG.
const Art := preload("res://scripts/minhwa_art.gd")
const Food := preload("res://scripts/trail_food.gd")
const Lake=preload("res://scripts/highland_water.gd")
const Falls=preload("res://scripts/cliff_falls.gd")
const POND:=Vector2(828,713)
const BASIN:=Vector2(1518,905)
const CLIFF:=Rect2(1417,771,202,109)
const LIMITS:={"backmountain":Rect2(24,53,1420,805),"range":Rect2(24,53,1820,936)}
const ROUTES := {
	"backmountain":[
		[36,413,184,553,187,640,174,716,192,779,226,873,226,927,202,970,244,1014,305,1108,318,1196,384,1278,374,1362,410],
		[21,319,286,305,359,230,406,163,397,97,476],
		[23,305,359,404,405,513,391,591,435,664,388,742,421,896,421,972,390,1014,305],
		[17,716,192,698,249,644,301,664,388],
		[19,927,202,1007,145,1093,151,1152,115,1222,158,1290,169],
		[18,1093,151,1117,241,1108,318],
		[17,896,421,968,489,1062,511,1140,481,1196,384],
		[15,1278,374,1344,316,1331,248,1290,169],
		[19,765,585,730,608,666,661,636,731,694,799,742,811],
		[17,888,593,945,606,1003,659,1032,753,971,814,924,822],
		[16,92,631,156,655,232,642,297,677,424,667,519,705,636,731],
		[17,1003,659,1151,643,1269,697,1353,666],
	],
	"range":[
		[34,457,180,612,183,694,230,776,211,845,207,896,267,995,293,1071,249,1115,204,1187,232,1266,212,1330,165,1360,201,1378,246,1455,256,1467,336,1562,336,1612,275,1580,177,1635,124,1710,165],
		[24,323,287,371,351,463,382,517,435,614,445,696,397,773,424,846,396,896,267],
		[20,371,351,281,413,210,404,155,469,96,493],
		[16,696,397,659,336,674,294,694,230],
		[17,995,293,1037,382,1121,414,1214,378,1326,434],
		[21,1214,378,1188,301,1187,232],
		[16,845,207,903,153,992,137,1068,151,1115,204],
		[15,517,435,457,505,377,497,281,413],
		[21,1326,434,1316,556,1382,607,1470,630,1576,630,1635,578,1750,550,1770,454,1700,352,1612,275],
		[18,96,493,167,601,270,636,369,577,518,632,638,608,735,651,844,633,919,668,1027,614,1155,653,1259,633,1316,556],
		[17,369,577,377,497],[17,735,651,725,559,686,509,696,397],
		[21,1027,614,1009,546,1040,469,1037,382],[17,1455,256,1470,151,1443,106],
		[17,1316,556,1457,532,1472,437,1467,336],
		[19,1381,770,1330,807,1348,880,1406,940,1454,967],
		[17,1704,769,1677,821,1684,906,1616,960],
		[17,102,843,189,856,302,899,463,834,551,888,684,854,819,870,933,837,1109,868,1246,850,1335,847],
		[15,1576,630,1600,525,1570,453,1648,377,1700,352],
		[16,1770,454,1810,322,1747,234,1710,165],
	]
}
# x, y, radius of the worn footprint, then grove (0), outcrop (1) or tall tree (2).
# The canopy may extend beyond the solid ground contact and fades above the player.
# Each of these footprints is drawn by the ridge artist as a structure or
# rocky summit, keeping the old edge collisions and planting plots intact.
const BUILT_FOOTPRINTS := {
	"backmountain":[Vector2i(320,602),Vector2i(482,605),Vector2i(519,824),Vector2i(1230,790)],
	"range":[Vector2i(1565,109),Vector2i(1752,118),Vector2i(1812,197)]
}
const ISLANDS := {
	"backmountain":[
		[660,117,43,26,0],[770,125,36,26,0],[909,113,52,29,0],[1089,81,31,12,1],
		[1241,97,55,22,0],[1380,122,47,31,0],[778,309,34,28,1],[705,312,18,10,2],
		[941,304,24,14,2],[1031,226,43,24,0],[1215,264,59,43,0],[1400,300,33,54,1],
		[112,342,58,14,1],[212,350,34,18,0],[390,343,20,11,2],[528,334,46,17,1],
		[908,367,25,14,0],[1077,397,44,24,0],[54,448,22,30,0],[176,497,34,29,0],
		[278,496,42,24,1],[373,472,28,16,2],[497,513,58,36,0],[683,516,56,31,0],
		[754,511,21,15,2],[921,543,46,19,0],[1198,512,33,26,0],[1327,521,67,31,1],
		[86,805,54,25,0],[190,755,38,16,0],[320,602,41,18,0],[339,803,69,25,1],
		[482,605,53,21,0],[519,824,56,22,0],[595,639,32,17,2],[629,797,27,15,0],
		[697,614,18,10,2],[978,715,15,10,1],[1084,806,53,23,0],[1101,600,40,15,0],
		[1230,790,67,22,0],[1335,608,39,22,1],[1404,755,29,20,0],
	],
	"range":[
		[681,120,55,42,1],[802,138,37,18,2],[923,90,54,14,1],[1114,107,48,30,1],
		[1239,135,33,18,2],[1408,152,24,65,1],[621,257,22,19,1],[782,301,46,45,1],
		[964,223,46,27,1],[1081,303,23,12,2],[1301,305,48,47,1],[1401,329,32,43,1],
		[111,360,51,27,0],[240,330,31,15,1],[476,328,23,12,2],[549,354,46,23,1],
		[283,511,44,21,1],[368,427,23,12,2],[626,524,57,23,1],[811,528,55,37,0],
		[946,431,42,41,1],[1101,518,45,30,0],[1216,503,58,36,1],[1395,469,24,45,0],
		[82,616,36,31,0],[193,682,81,28,0],[420,707,77,36,0],[507,563,34,23,1],
		[633,705,51,30,1],[806,704,72,29,0],[920,553,54,53,0],[992,723,76,27,0],
		[1133,593,48,24,1],[1244,718,83,29,0],[1359,674,37,39,0],[1443,713,45,25,1],
		[1565,109,29,32,0],[1664,239,38,41,0],[1752,118,48,31,0],[1812,197,24,34,1],
		[1721,300,40,32,0],[1579,407,21,18,0],[1658,485,38,55,1],[1814,507,20,71,0],
		[1739,640,63,38,0],[1615,705,60,29,0],[1581,563,9,13,2],[1401,404,30,20,0],
		[1332,636,25,18,2],[1361,534,18,11,2],[1443,235,14,11,0],[1622,185,13,14,2],
		[1796,266,15,12,2],[1775,708,45,20,0],[1569,488,12,11,0],
		[75,945,33,16,0],[279,799,51,19,0],[426,959,48,30,1],[571,792,46,18,0],
		[715,952,37,25,0],[803,783,41,17,1],[935,941,52,26,0],[1066,795,57,24,1],
		[1141,939,44,28,0],[1262,786,42,15,0],[1291,951,46,23,1],
		[1382,799,23,12,2],[1387,865,21,17,1],[1640,836,21,16,1],[1652,796,13,9,2],
		[1751,906,45,29,0],[1796,795,19,13,0],
	]
}
const STREAM_CROSSINGS := [226,421]
# Each row has a permanent location, a supply, and opening/closing hours.
# A negative closing hour keeps dry wood and exposed rock available overnight.
const SHRINE := Vector2(1026,281)
const MOSS := Vector2(1774,400)
const CLUE_INDEX := 8
# An old note tied to the pass shrine reveals a small window once per season.
const ROOTS := [
	["old_ginseng","Clear","맑은 아침",6,9,"이슬 맺힌 산삼 잎에 붉은 열매가 반짝였다."],
	["old_ginseng","Rain","비 오는 아침",6,9,"빗물이 씻어 낸 돌 틈에 사람을 닮은 뿌리가 보였다."],
	["old_knotweed","Rain","비 오는 저녁",16,19,"빗소리를 따라 덩굴을 걷자 깊은 뿌리가 드러났다."],
	["snow_ginseng","Snow","눈 오는 아침",6,9,"눈밭에 남은 흰 짐승의 발자국 끝에 설삼이 피었다."],
]
const STOPS := {
	"backmountain":[
		[Vector2(635,215),"basic",6,12],
		[Vector2(516,428),"wood",6,-1],
		[Vector2(1055,143),"shiitake",8,18],
		[Vector2(1020,473),"quartz",17,24],
		[Vector2(125,460),"season",6,21],
		[Vector2(1138,456),"basic",12,19],
	],
	"range":[
		[Vector2(645,160),"copper",6,-1],
		[Vector2(495,474),"season",6,12],
		[Vector2(966,144),"quartz",6,18],
		[Vector2(1266,410),"iron",12,24],
		[Vector2(1593,343),"rare",6,12],
		[Vector2(1657,604),"rare",12,20],
		[Vector2(739,614),"shiitake",8,18],
		[MOSS,"root",6,-1],
	]
}
const GOODS := {
	"springbell":["냉이","crops",4],"honeybean":["풋콩","crops",5],
	"wood":["마른 장작","market_life",4],"shiitake":["표고버섯","market_life",6],
	"copper":["구리 광석","mine_props",0],"iron":["철광석","mine_props",1],"quartz":["석영","mine_props",2]
}
const MINERALS := ["copper","iron","quartz"]
var _days := {}

func empty() -> bool:
	return _days.is_empty()

func snapshot() -> Dictionary:
	return _days.duplicate(true)

func restore(data: Variant, day: int) -> bool:
	if not data is Dictionary or day < 1 or day > 4_000_000:
		return false
	var loaded := {}
	for id in data:
		if not id is String or not STOPS.has(id) or not data[id] is Array or data[id].size() != STOPS[id].size():
			return false
		var dates: Array[int] = []
		for d in data[id]:
			if not (d is int or d is float) or not is_finite(float(d)) or d < 0 or d > day or floorf(float(d)) != d:
				return false
			dates.append(int(d))
		if dates.max() == 0:
			return false
		if id == "range" and dates[-1] != 0 and posmod(dates[-1]-1,28) != 16:
			return false
		loaded[id] = dates
	_days = loaded
	return true

func near(area) -> int:
	if not STOPS.has(area.id):
		return -1
	if area.id == "range" and area._near(SHRINE):
		return CLUE_INDEX
	for i in STOPS[area.id].size():
		if area._near(STOPS[area.id][i][0]):
			return i
	return -1

func _supply(area, index: int) -> String:
	var good: String = STOPS[area.id][index][1]
	var season: int = area._farm._season_index()
	if good == "basic": return Food.BASIC[season]
	if good == "rare": return Food.RARE[season]
	if good == "root": return ROOTS[season][0]
	return area._farm.hillside_id() if good == "season" else good

static func _label(item: String) -> String:
	return Food.ITEMS[item][0] if Food.ITEMS.has(item) else GOODS[item][0]

static func _clue(farm) -> String:
	var root: Array = ROOTS[farm._season_index()]
	return "동쪽 끝 이끼바위 · 이번 계절 17일 %s %02d~%02d시" % [root[2],root[3],root[4]]

func _closed(area, index: int) -> String:
	var farm = area._farm
	var stop: Array = STOPS[area.id][index]
	if stop[1] == "root":
		if _days.has(area.id) and _days[area.id][index] >= farm.day:
			return "어린 뿌리는 남겨 두었어요. 다음 계절에 다시 오세요."
		var root: Array = ROOTS[farm._season_index()]
		if farm.season_day() != 17 or farm.weather_name() != root[1] or farm.minute_of_day < root[3]*60 or farm.minute_of_day >= root[4]*60:
			return _clue(farm)
		return ""
	if _days.has(area.id) and _days[area.id][index] >= farm.day:
		return "오늘은 이미 챙겼어요. 내일 들러 보세요."
	if stop[3] > 0 and (farm.minute_of_day < stop[2]*60 or farm.minute_of_day >= stop[3]*60):
		return "%02d시부터 %02d시 전까지 찾아보세요." % [stop[2],stop[3]]
	return ""

func hint(area) -> String:
	var index := near(area)
	if index < 0:
		return ""
	if index == CLUE_INDEX:
		return "E  산신당의 낡은 쪽지 읽기"
	var item := _supply(area,index)
	var closed := _closed(area,index)
	if STOPS[area.id][index][1] == "root":
		return closed if not closed.is_empty() else "E  이끼바위 뒤로 비치는 빛을 따라간다 · 기력 %d" % area._farm.forage_cost()
	if not closed.is_empty():
		return "%s · %s" % [_label(item),closed]
	return "E  %s %s · 기력 %d" % [_label(item),"캐기" if item in MINERALS else "채집",area._farm.forage_cost()]

func harvest(area) -> String:
	var index := near(area)
	if index < 0:
		return "조금 더 가까이 다가가세요."
	if index == CLUE_INDEX:
		return _clue(area._farm)
	var closed := _closed(area,index)
	if not closed.is_empty():
		return closed
	var farm = area._farm
	var item := _supply(area,index)
	var cost: int = farm.forage_cost()
	if not farm.vitals.can_spend(cost):
		return "기력이 모자라요. 잠깐 쉬어 갈까요?"
	if not farm.add_item(item,1):
		return "가방에 빈자리가 부족해요."
	farm.vitals.spend(cost)
	if not _days.has(area.id):
		_days[area.id] = []
		_days[area.id].resize(STOPS[area.id].size())
		_days[area.id].fill(0)
	_days[area.id][index] = farm.day
	farm.life.record("explore")
	var gained: int = farm.train_class("mine" if item in MINERALS else "forest",1)
	var result := "%s +1" % _label(item)
	if STOPS[area.id][index][1] == "root":
		return "%s · %s" % [ROOTS[farm._season_index()][5],result]
	if gained > 0:
		result += " · 채광 경험 +1" if item in MINERALS else " · 임업 경험 +1"
	return result

static func _stream(y: float, forest := true) -> float:
	return (828.0 if forest else 1518.0) + 11.0*sin(y*0.021)+3.0*sin(y*0.061)

static func _bridge(y: float, forest := true) -> bool:
	for at in (STREAM_CROSSINGS if forest else [336,630]):
		if absf(y-at) <= 19.0:
			return true
	return false

static func shore(id:String,p:Vector2)->String:
	var forest:=id=="backmountain"
	var center:=POND if forest else BASIN
	if not forest and CLIFF.has_point(p):return ""
	if p.distance_squared_to(center)<38025 and Lake.inside(p-center,forest,34.0):
		return "pond" if forest else "creek"
	return "creek" if absf(p.x-_stream(p.y,forest))<=57 else ""

static func blocked(id: String, p: Vector2) -> bool:
	if not ISLANDS.has(id) or (p.x <= 616 and p.y <= 299):
		return false
	var forest := id == "backmountain"
	if p.y>(578 if forest else 753):
		var delta:=p-(POND if forest else BASIN)
		if not forest and CLIFF.has_point(p):return true
		if absf(delta.x)<160 and Lake.inside(delta,forest):return true
	if absf(p.x-_stream(p.y,forest)) <= 21.0 and not _bridge(p.y,forest):
		return true
	for a in ISLANDS[id]:
		if absf(p.x-a[0]) > a[2] or absf(p.y-a[1]) > a[3]:
			continue
		if Vector2((p.x-a[0])/a[2],(p.y-a[1])/a[3]).length_squared() <= 1.0:
			return true
	return false

func paint(area, view: Rect2) -> void:
	if not ROUTES.has(area.id):
		return
	var forest: bool = area.id == "backmountain"
	var season: String = area._farm.season_name()
	var snow := season == "Winter"
	var road_color := Color("#f6dfb9") if forest else Color("#dac9ad")
	if snow:
		road_color = Color("#d1cbbe")
	area.scenery._current = view.grow(10)
	# Exposed rock slowly gives way to the deep pine forest beyond the pass.
	if not forest and view.end.x > 1115:
		for i in 6:
			var shade := Color(area._season_tint(4), [0.17,0.21,0.23,0.28,0.35,0.59][i])
			var patch := Rect2(1115+i*62,45,795-i*62,960).intersection(view)
			if patch.has_area():
				Art.tile(area,4,patch,shade,133)
				if snow: area.draw_rect(patch,Color("#ecf6f51e"))
	# Dirt blends into the gravel ascent, then narrows into little side trails.
	for branch in ROUTES[area.id]:
		area.scenery._ribbon(area,branch,branch[0]+13,0 if forest else 5,Color("#ffdfa551"))
		area.scenery._ribbon(area,branch,branch[0]+6,1,Color(road_color,0.43))
		area.scenery._ribbon(area,branch,branch[0],1 if forest else 5,Color(road_color,0.9))
	# Continue both paths through the former southern boundary. Existing
	# planting coordinates keep their terrain rules north of that boundary.
	for line in ([[16,746,420,746,478,811,531,765,585],[15,886,423,867,495,873,562,888,593]] if forest else [[17,1470,630,1420,663,1381,723,1381,770],[15,1638,580,1673,659,1705,706,1704,769]]):
		area.scenery._ribbon(area,line,line[0]+6,1,Color(road_color,0.43))
		area.scenery._ribbon(area,line,line[0],1 if forest else 5,Color(road_color,0.9))
	if forest:
		# Pilgrims leave the foragers' path after the lone pine. Thin footpaths
		# are visual only so established woodland gardens remain valid.
		for path in [[19,304,355,337,408,326,485,363,528,404,584,404,665,439,736,485,766,519,796],[14,1269,697,1316,743,1309,801,1254,830,1193,823]]:
			area.scenery._ribbon(area,path,path[0]+9,4,Color("#f9dcac62"))
			area.scenery._ribbon(area,path,path[0],1,Color("#f9deb5db") if not snow else Color("#d6dcdddd"))
	_ground_cover(area,view,forest,snow)
	_waterway(area,view,forest)
	area.riverbed.riffles(area,self,forest,snow)
	var pool:=POND if forest else BASIN
	if view.grow(197).has_point(pool):
		var minute:int=area._farm.minute_of_day
		Lake.paint(area,pool,area._clock,forest,season,minute>=1140 or minute<120)
		if not forest: Falls.paint(area,BASIN-Vector2(0,22),area._clock,snow)
	if not forest:
		_pass_steps(area,view)
	var fringe := view.grow(110)
	for i in ISLANDS[area.id].size():
		var island: Array = ISLANDS[area.id][i]
		if Vector2i(island[0],island[1]) in BUILT_FOOTPRINTS[area.id]: continue
		if fringe.has_point(Vector2(island[0],island[1])):
			_island(area,island,i,season)
	_landmarks(area,view,forest)
	for i in STOPS[area.id].size():
		var at: Vector2 = STOPS[area.id][i][0]
		if view.grow(36).has_point(at):
			_draw_good(area,i,at)

func _ground_cover(c, view: Rect2, forest: bool, snow: bool) -> void:
	# Irregular low flowers or scree soften the path edges without blocking movement.
	var bounds := view.grow(13)
	for n in (358 if forest else 548):
		var p := Vector2(37+posmod(109*n*n+179*n,1398 if forest else 1798),78+posmod(5*n*n+79*n,772 if forest else 895))
		if not bounds.has_point(p) or (p.x < 635 and p.y < 318):
			continue
		var size := 8+posmod(n*19,13)
		if n%7 == 0 and not snow:
			c._object(12 if forest else 13,p,Vector2(size+8,size))
		elif n%3 == 0:
			c._object(13 if forest else 7,p,Vector2(size+4,size))
		else:
			c.draw_rect(Rect2(p,Vector2(5,2)),Color("#51391f55"))
			c.draw_rect(Rect2(p-Vector2(2,2),Vector2(3,2)),Color("#fcf2d888"))
			c.draw_rect(Rect2(p+Vector2(6,3),Vector2(2,1)),Color("#36241d55"))

func _waterway(c, view: Rect2, forest: bool) -> void:
	var bank := 828 if forest else 1518
	if view.end.x < bank-76 or view.position.x > bank+76:
		return
	var center := [42]
	for y in range(43,884 if forest else 1010,9):
		center.append_array([_stream(y,forest),y])
	c.scenery._ribbon(c,center,59,5,Color("#d9d5ac"))
	c.scenery._ribbon(c,center,47,3,Color("#a3ece6"))
	c.scenery._ribbon(c,center,33,3,Color("#77c6e5"))
	for n in (57 if forest else 66):
		var y := 66+n*14
		if not _bridge(y,forest) and view.grow(16).has_point(Vector2(bank,y)):
			var sign_x := 1 if n%2 == 0 else -1
			c._object(7 if n%3 else 13,Vector2(_stream(y,forest)+sign_x*(23+n%7),y),Vector2(12+n%15,10+n%8))
	for n in 56:
		var y := 50+fposmod(n*33.2+c._clock*18.0,810.0 if forest else 935.0)
		if not _bridge(y,forest):
			var at := Vector2(_stream(y,forest)+16*sin(n*7.3),y)
			c.draw_line(at,at+Vector2(3,5+n%4),Color(0.84,1,1,0.35+sin(n+c._clock*3)*0.26),1.1)
	for y in (STREAM_CROSSINGS if forest else [336,630]):
		var x := roundi(_stream(y,forest))-46
		c._r(Rect2(x,y-21,92,46),"#46351ed5")
		for i in 13:
			c._r(Rect2(x+i*7,y-21,6,42),"#ca8d51" if i%2==0 else "#dead73")
			c._r(Rect2(x+i*7+1,y-18+i%4,1,22+i*3%11),"#926036")
		for edge in [-20,21]:
			for dx in [0,30,60,88]:
				c._r(Rect2(x+dx-2,y+edge-12,6,14),"#5d3d29")
				c._r(Rect2(x+dx-3,y+edge-13,8,3),"#e4c17b")
			for off in [-8,-4]:
				c.draw_line(Vector2(x-4,y+edge+off),Vector2(x+92,y+edge+off),Color("#926039"),2.5)
				c.draw_line(Vector2(x-4,y+edge+off-1),Vector2(x+92,y+edge+off-1),Color("#f1cc87"),1.0)

func _pass_steps(c, view: Rect2) -> void:
	for p in [Vector2(717,228),Vector2(889,305),Vector2(1100,228),Vector2(1307,201),Vector2(173,455)]:
		if not view.grow(42).has_point(p):
			continue
		Art.sprite(c,"mine_props",13,Rect2(p-Vector2(21,30),Vector2(42,34)),Color("#f6e2bd"))
	for p in [Vector2(621,159),Vector2(864,192),Vector2(1095,178),Vector2(1674,153),Vector2(1741,159)]:
		if not view.grow(33).has_point(p):
			continue
		c._ellipse_shadow(p,17,6)
		c.draw_circle(p-Vector2(0,15),17+sin(c._clock*2.8+p.x),Color("#ffb0412c"))
		Art.sprite(c,"mine_props",11,Rect2(p-Vector2(10,28),Vector2(20,28)))

func _island(c, island: Array, seed: int, season: String) -> void:
	var root := Vector2(island[0],island[1])
	var rx: float = island[2]
	var ry: float = island[3]
	c._ellipse_shadow(root,rx*2.35,ry*1.86)
	if island[4] == 2:
		_tree(c,root+Vector2(0,3),84+seed%20,season,seed,false)
		c._object(12 if season == "Spring" else 13,root+Vector2(-22,5),Vector2(31,20))
		return
	var stone: bool = island[4] == 1
	# Two arcs overlap at the ridge. Lower sprites are painted over higher ones.
	for row in 2:
		var count := maxi(2,ceili(rx/(17 if stone else 15)))+row
		for j in count:
			var code := 17*seed + j*5 + row*23
			var side := (float(j)/(count-1)-0.5)*1.65
			var p := root+Vector2(rx*side,ry*(0.62-0.41*absf(side) if row else -0.23)+sin(code)*4)
			var h := 43.0 + code%26 + (14 if row==0 else 0)
			if stone:
				var size := Vector2(h*1.05,h*0.86)
				var color := Color("#f9e4c9") if code%2 else Color("#cfd5ce")
				if season == "Winter":
					color = Color("#c7e1f9")
				if _overlaps(c.avatar,p,size):
					color.a = 0.56
				Art.sprite(c,"world_objects",7,Rect2(p-Vector2(size.x*0.5,size.y),size),color,true,code%2==0)
			else:
				_tree(c,p,h,season,code,code%3 != 0)
	for j in 3:
		var p := root+Vector2(rx*(j-1)*0.71,ry*0.8+sin(seed+j)*3)
		c._object(12 if seed%3 == j and season != "Winter" else 13,p,Vector2(25+j*3,19+j*2))

func _overlaps(avatar: Vector2, p: Vector2, extent: Vector2) -> bool:
	return avatar.y < p.y+4 and avatar.y > p.y-extent.y-6 and absf(avatar.x-p.x) < extent.x*0.49

func _tree(c, p: Vector2, h: float, season: String, seed: int, pine: bool) -> void:
	var layer := 8 if pine else int({"Spring":9,"Summer":10,"Autumn":11,"Winter":12}[season])
	var span := Vector2(h*1.22,h)
	var tint := Color("#e5eed8") if seed%2 else Color.WHITE
	if season == "Winter" and pine:
		tint = Color("#cddbe6")
	if _overlaps(c.avatar,p,span):
		tint.a = 0.45
	Art.sprite(c,"courtyard",layer,Rect2(p-Vector2(span.x*0.5,h),span),tint,true,seed%3 == 0)

func _landmarks(c, view: Rect2, forest: bool) -> void:
	# One ribboned stone shrine at a fork and stacked cairns on the pass.
	var at := Vector2(1141,318) if forest else SHRINE
	if view.grow(68).has_point(at):
		if not forest and view.has_point(at-Vector2(0,59)):
			c._tag(at-Vector2(0,59),"산신당 쪽지",61,c._near(at))
		c._ellipse_shadow(at,46,12)
		c._object(9,at,Vector2(47,52))
		for side in [-1,1]:
			c._object(13,at+Vector2(21*side,3),Vector2(23,16))
			c._r(Rect2(at.x+23*side,at.y-52,2,49),"#6e4328")
			var wind := sin(c._clock*3.0+at.x)
			var q := at+Vector2(23*side+1,-48)
			for j in 6:
				c.draw_line(q+Vector2(2*j*side,j*wind),q+Vector2(2*j*side,j*wind+6),Color("#f4cf72" if side==1 else "#db6348"),2.2)
	var places := [Vector2(695,227),Vector2(1299,390)] if forest else [Vector2(869,251),Vector2(1222,226),Vector2(1453,308),Vector2(1564,307)]
	for p in places:
		if view.grow(36).has_point(p):
			c._r(Rect2(p.x-2,p.y-32,4,32),"#593c21")
			c._r(Rect2(p.x-12,p.y-31,25,11),"#734325")
			c._r(Rect2(p.x-12,p.y-32,25,10),"#bd8149")
			c._r(Rect2(p.x-9,p.y-28,15,2),"#fff0b3")
			c.draw_polyline(PackedVector2Array([p+Vector2(3,-31),p+Vector2(8,-27),p+Vector2(3,-24)]),Color("#fff0b3"),1.7)

func _draw_good(c,index: int,p: Vector2) -> void:
	var item := _supply(c,index)
	var local := Food.ITEMS.has(item)
	var arts: Array = [] if local else GOODS[item]
	var active := _closed(c,index).is_empty()
	c._ellipse_shadow(p,36,11)
	if p == MOSS:
		c._object(7,p,Vector2(44,32),Color("#94c580"))
		c._object(13,p+Vector2(-16,1),Vector2(24,16))
		if active:
			for k in 7:
				var age := fposmod(c._clock*0.56 + k/7.0,1.0)
				var point := p + Vector2(16*sin(age*3+k*2.5),-10-36*age)
				c.draw_circle(point,4,Color(0.95,0.83,0.43,sin(age*PI)*0.4))
				c.draw_circle(point,1.5,Color(1,1,0.85,sin(age*PI)))
			Art.sprite(c,"wildfoods",Food.frame(item),Rect2(p.x-12,p.y-37,24,24))
		if c._near(p) and c.view.has_point(p-Vector2(0,45)):
			c._tag(p-Vector2(0,45),"이끼바위",52,true)
		return
	if item in MINERALS:
		Art.sprite(c,"mine_props",14,Rect2(p.x-21,p.y-13,44,17))
	elif item == "shiitake":
		Art.sprite(c,"market_life",5,Rect2(p.x-20,p.y-13,40,16))
	else:
		c._object(14 if item == "wood" else 13,p,Vector2(22,17))
	if active:
		if local:
			Art.sprite(c,"wildfoods",Food.frame(item),Rect2(p.x-15,p.y-28,30,28))
		else:
			Art.sprite(c,arts[1],arts[2],Rect2(p.x-15,p.y-28,30,28))
		var pulse := sin(c._clock*3.1+index)
		var q := p+Vector2(13,-22+pulse*2)
		c.draw_circle(q,5.5+pulse,Color("#fff8ad59"))
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			c.draw_line(q-axis*(3+pulse),q+axis*(3+pulse),Color("#fff2ac"),1.7)
	if c._near(p):
		var label := p-Vector2(0,33)
		if absf(c.avatar.x-label.x) < 40 and c.avatar.y < p.y+11:
			label.x += 43 if c.avatar.x < p.x else -43
		if c.view.has_point(label):
			c._tag(label,_label(item),49,true)
