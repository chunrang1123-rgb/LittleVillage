extends RefCounted
## Authoritative coordinates are the ground contacts. Draw positions, visitors,
## interaction reach and map markers all use these same anchors.
const Park=preload("res://scripts/park.gd")
const Motors=preload("res://scripts/street_art.gd")
const Avenue=preload("res://scripts/avenue.gd")
const PUBLIC := [2,0,12,8,3,13]
const OFFICES := ["면사무소","우체국","농협","소방서","경찰서","솔내병원"]
const DINERS := [Vector2(1397,65),Vector2(1770,-21),Vector2(1890,446),Vector2(2365,91),Vector2(2694,-2),Vector2(1504,418)]
const SITES := [Vector2(204,-20),Vector2(469,382),Vector2(-413,109),Vector2(-634,-44),Vector2(-165,61),Vector2(-287,397)]
const Trail=preload("res://scripts/trail_walk.gd")
const Ridge=preload("res://scripts/overlook.gd")
const South=preload("res://scripts/south_fields.gd")
const OLD := Rect2(24,53,592,246)
const TOWN := Rect2(24,-1812,4620,3456)
const HillArt=preload("res://scripts/hill_art.gd")
const HillWalk=preload("res://scripts/hill_walk.gd")
const ESTATE := Rect2(-752,-205,1368,816)
const BRIDGES := [-325,180,705,-1120,1320]
const RIVER_X := 2086
const COUNTER := Vector2(108,7)
const BEDS := [Rect2(-449,300,24,82),Rect2(-477,300,24,82),Rect2(-505,300,24,82),Rect2(-533,300,24,82)]
const VILLAS := [
	[9,194,-366,114,80],[8,564,-198,106,75],[5,864,-376,116,97],
	[7,1181,-414,98,78],[9,1539,-577,128,87],[11,1899,-433,91,68],
	[8,2289,-424,119,85],[9,2635,-561,106,90],
	[6,1237,503,87,79],[7,1504,418,100,80],[11,2287,481,96,76],[10,2680,443,126,116],
	[9,254,632,109,92],[10,720,594,106,89],[8,994,871,92,72],[7,494,916,92,81],
	[9,1408,891,126,96],[8,1842,916,96,72],[8,2245,899,113,86],[9,2591,1026,139,99]
]
# Appearance stays with the lot when a house moves.
const HOME_ART := [1, 3, 3, 6, 1, 1, 6, 1, 5, 7, 4, 4, 7, 2, 3, 2, 5, 4, 0, 3]
const SCHOOLS := ["솔내초등학교", "햇살유치원"]
const SCHOOL_FEET := [Vector2(1408,891), Vector2(1842,916)]
const FARMS := [[8,-570,393,93,77],[10,-461,483,128,105],[9,-103,523,112,94],
	[8,153,457,101,89],[11,-97,306,80,64],[9,459,-70,110,90],[10,-354,-113,100,75]]
static func limits(id:String)->Rect2:
	if id in Trail.LIMITS:return Trail.LIMITS[id]
	return TOWN if id=="village" else ESTATE if id=="westfield" else OLD
static func river(y:float)->float:
	var bend:=(y-180.0)/1.65+180.0
	return RIVER_X+sin(bend*0.0125+0.45)*15.0-sin((bend+36.0)/48.0)*8.0
static func bridge(y:float)->bool:
	for at in BRIDGES:
		if absf(y-at)<=(39.0 if at==180 else 29.0 if at in [-325,705] else 20.0):return true
	return false
static func blocked(id:String,p:Vector2)->bool:
	if id in ["backmountain","range"]: return Trail.blocked(id,p)
	if id!="village" and id!="westfield": return false
	var town:=id=="village"
	if town:
		if p.y < -665 and (HillArt.blocked(p) or HillWalk.blocked(p)):return true
		if Park.blocked(p) or Rect2(331,-201,158,54).has_point(p): return true
		for house in ARTS:
			var size:Vector2=Motors.ARTS_SIZE[ARTS.find(house)]
			if absf(p.x-house.x)<size.x*0.41 and p.y>=house.y-minf(72,size.y*0.57) and p.y<=house.y+3: return true
	if town and absf(p.x-river(p.y))<36 and not bridge(p.y): return true
	if not town and Rect2(SITES[4]+COUNTER-Vector2(31,17),Vector2(62,21)).has_point(p): return true
	var anchors:Array=DINERS if town else SITES
	for i in range(anchors.size()):
		var foot:Vector2=anchors[i]
		if absf(p.x-foot.x)<(54 if town and i==2 else (61 if town else 67)) and p.y>=foot.y-69 and p.y<foot.y+4: return true
	for spec in (VILLAS if town else FARMS):
		if absf(p.x-spec[1])<spec[3]*0.43 and p.y<spec[2]+4 and p.y>spec[2]-spec[4]*0.65: return true
	return false

const Landmarks=preload("res://scripts/landmarks.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const Food=preload("res://scripts/eateries.gd")
const Air=preload("res://scripts/town_atmosphere.gd")
const ShopView=preload("res://scripts/shop_view.gd")
const GAS:=Vector2(410,-130)
const STOPS:=[Vector2(704,225),Vector2(1020,390),Vector2(1409,987),Vector2(2472,137),Vector2(3460,229)]
const STOP_NAMES:=["마트거리","중앙시장","학교","동쪽 다리","문화거리"]
const PUMP:=Rect2(321,-246,178,96)
const ARTS:=[Vector2(3060,-128),Vector2(3438,-208),Vector2(3823,-130),Vector2(3080,369),Vector2(3465,344),Vector2(3840,396),Vector2(3150,-463),Vector2(3660,-463)]
const VENUES:=["솔내 문화센터","달마루 공연장","별빛 영화관","구름 노래방","반딧불 오락실","느티 작은도서관","솔내 실내체육관","한판 당구장"]
const TOWN_ROADS:=[
	[58,16,180,262,180,530,180,730,180,1006,180,1238,180,1416,180,1630,180,1824,180,1982,180,2189,180,2374,180,2558,180,2765,180,2917,180,3150,180,3460,180,3750,180,4100,180,4660,180],
	[44,398,180,398,36,410,-76,410,-108],
	[22,212,180,212,115,225,88,290,88,305,115,346,180],
	[31,2917,180,2975,38,3004,-85,3060,-115,3216,-47,3438,-180,3674,-72,3823,-112,3928,64,3956,180],
	[26,3150,190,3216,-47],
	[25,3460,180,3438,-180],
	[22,3750,180,3674,-72],
	[31,2917,180,2982,349,3080,393,3250,414,3465,375,3665,429,3840,418,3945,425,3956,180],
	[25,3150,190,3250,414],
	[25,3460,180,3540,240,3560,393,3450,620],
	[25,3750,180,3665,429],
	[21,2842,721,3020,497,3250,414],
	[20,3075,-340,3150,-444,3310,-416,3515,-410,3660,-444,3828,-319],
	[21,2842,-274,3075,-340,3422,-366,3828,-319,3950,-280,3931,-109,3928,64],
	[36,158,180,182,80,186,-28,237,-98,347,-294,630,-297,854,-289,1080,-264,1270,-308,1590,-345,1816,-312,1997,-325,2197,-325,2422,-287,2677,-363,2842,-274],
	[17,596,130,670,76,669,-91,632,-297,555,-383,498,-440],
	[31,1088,180,1110,-114,1080,-264,1132,-295],
	[27,1413,177,1434,10,1533,-114,1520,-345],
	[26,1610,201,1722,48,1838,3,1952,-114,1992,-318],
	[35,2374,180,2268,100,2265,3,2310,-143,2422,-287],
	[27,2558,206,2656,114,2726,-10,2677,-363],
	[21,238,147,269,76,259,18],
	[22,605,157,613,51],
	[23,942,183,944,76,962,3],
	[38,510,180,525,362,462,503,437,675,320,738,190,685,70,718,1,718],
	[35,525,362,638,365,818,332,901,345,1013,352,1136,289,1246,180],
	[28,437,675,661,675,926,683,1146,588,1357,540,1581,573,1693,489,1862,513],
	[22,1146,588,984,469,1013,352],
	[21,496,919,498,792,438,675],
	[35,926,683,936,817,936,899,1072,951,1261,939,1408,939,1616,946,1600,835,1650,725,1882,685,1978,705,2197,705,2506,639,2704,748,2842,721],
	[32,1246,180,1349,292,1358,428,1357,540,1478,719,1650,725],
	[30,1608,201,1706,325,1669,419,1693,489,1650,725,1770,871],
	[35,2374,180,2501,329,2477,508,2506,639,2394,791,2336,949],
	[18,2477,508,2730,560,2765,675],
	[17,1349,292,1528,248,1608,201],
	[17,344,-294,240,-327,194,-371],
	[19,893,-322,862,-381],
	[18,1354,540,1254,530,1237,498],
	[19,638,362,534,348],
	[18,1880,517,1842,682],
	[22,661,617,686,560],
	[25,1616,946,1840,954,1976,944],
	[20,926,683,1146,588,1357,540],
	[18,101,173,86,12,94,-142,150,-267],
	[17,320,738,251,682,254,649],
	[17,661,675,722,613],
	[18,1650,725,1536,530,1499,413],
	[18,1862,513,1890,437],
	[19,1406,939,1408,886],
	[17,1840,954,1842,913],
	[18,2374,162,2362,84],
	[32,24,-960,248,-928,480,-950,696,-1010,975,-1140,1240,-1155,1470,-1250,1657,-1194,1810,-1140,1960,-1120,2188,-1120,2410,-978,2580,-920,2820,-952,3030,-1050,3350,-1240,3670,-1260,3880,-1215,4050,-1130],
	[27,480,-978,480,-950,596,-748,622,-548,632,-297],
	[23,1470,-1278,1470,-1250,1372,-1020,1431,-750,1360,-547,1410,-341,1520,-345],
	[29,2580,-948,2580,-920,2470,-759,2522,-553,2422,-287],
	[25,3670,-1288,3670,-1260,3560,-1024,3450,-888,3450,-612,3515,-410],
	[17,975,-1140,1025,-1310,1060,-1450],
	[18,3030,-1050,3080,-1270,3180,-1450],
	[16,153,208,158,166],
	[16,958,460,983,443,1013,352],
	[18,1610,756,1650,725],
	[21,498,-432,417,-416,357,-389,311,-366,208,-320,109,-255],
	[18,715,626,719,673,800,716,806,838,883,973,993,1027,1102,1084,1249,1069,1388,1003,1408,938],
	[17,973,1020,1009,1154,955,1347,891,1477,704,1526,451,1471,245,1545,165,1398,257,1253,469,1179,500,932],
	[23,970,1290,1201,1346,1430,1300,1654,1370,1810,1287,1976,1320,2230,1320,2456,1403,2676,1361,2874,1253,3010,1190,3223,1143,3454,1266,3719,1210,3960,1250,4290,1150,4525,970],
	[17,1616,946,1660,1035,1790,1125,1810,1287,1815,1533],
	[15,2336,949,2270,1176,2230,1320,2345,1565],
	[19,2842,721,2859,1055,2874,1253,2920,1573],
	[23,3956,180,4186,256,4300,443,4331,641,4525,970,4480,1399,4312,1498,4061,1512,3959,1250,4012,923,3980,782],
	[21,4041,-1130,4278,-985,4249,-602,4155,-237,4246,-100,4300,180],
	[17,3880,-1215,4010,-1430,4190,-1510,4455,-1348,4278,-985],
	[19,112,570,167,506,363,486,462,503],
	[17,1132,-295,1181,-356,1181,-395]
]
const FIELD_ROADS:=[
	[41,-775,180,-676,168,-556,194,-401,173,-248,191,-139,171,-20,188,85,169,188,184,313,164,427,178,539,159,634,183],
	[31,315,618,337,505,312,425,322,319,313,164,309,53,268,-19,294,-116],
	[24,552,-51,457,-55,339,-5,236,7,115,-6,49,56,-100,87,-165,79,-222,110,-250,191],
	[27,-164,177,-162,103,-165,79,-143,-46,-220,-94,-354,-89,-483,-38,-569,-8,-633,-31],
	[22,-414,171,-417,128,-467,65,-483,-38],
	[27,-644,180,-621,95,-633,-29],
	[26,34,185,9,298,58,361,155,397,248,384,312,425,421,420,514,390,612,440],
	[26,-173,174,-211,275,-183,385,-210,425,-302,420,-354,441,-435,523,-530,472,-608,418,-639,337,-645,175],
	[21,-183,384,-76,343,10,298],[23,-180,422,-105,552,43,508,177,493,327,502],
	[18,-531,471,-561,402], [20,-311,417,-402,335,-408,175]
]
const TOWN_TREES:=[
	[206,-147,57],[437,0,75],[715,-49,77],[1238,-143,52],[1322,-195,71],[1573,48,64],[1677,-214,58],[1893,-114,57],[2469,-130,72],[2616,-216,54],
	[194,366,52],[94,555,70],[349,459,66],[578,536,84],[877,518,75],[1069,560,57],
	[1194,340,57],[1336,474,57],[1605,327,69],[1901,291,60],[2285,338,70],[2598,342,64],[2853,479,66],
	[685,842,79],[782,812,52],[1149,954,81],[1600,894,81],[1922,852,56],[2270,626,70],[2528,906,79],[2809,548,64],
	[398,-464,50],[704,-434,57],[1008,-368,70],[1434,-424,63],[1774,-442,75],[2530,-394,61],[2941,81,76],[3102,40,65],[3381,-25,68],[3600,-34,62],[3790,54,74],[3950,-240,71],[3160,-274,65],[3685,-299,74],[3315,317,76],[3660,275,69],[3946,425,72],[3014,494,68],[3380,484,65],[3822,502,64]
]
const COUNTRY_TREES:=[
	[-722,-2,82],[-714,93,94],[-706,327,88],[-587,109,82],[-507,30,86],[-494,76,59],[-340,84,63],[-312,49,72],[-389,-43,84],[-262,-77,77],[-73,-45,98],[29,42,64],[340,-100,85],[566,-18,70],
	[-572,289,80],[-536,333,61],[-476,275,86],[-297,296,66],[-158,338,71],[-34,432,80],[119,350,63],[213,475,91],[404,497,70],[574,384,63]
]
var _strokes:={}
var _surfaces:={}
var _current:=Rect2()
var _season:=""
var _minute:=0
var _distance:=0.0

static func public_foot(i:int)->Vector2:
	var villa:Array=VILLAS[PUBLIC[i]]
	return Vector2(villa[1],villa[2])

static func entrance(point:Vector2)->Vector2:
	return point+Vector2(0,19)
static func camera(id:String,avatar:Vector2)->Vector2:
	var world:=limits(id)
	if world==OLD: return Vector2.ZERO
	var corner:=(avatar-Vector2(320,218)).clamp(world.position-OLD.position,world.end-OLD.end)
	return corner.round()

func _ribbon(c, pts:Array,width:float,terrain:int,shade:Color) -> void:
	# Each narrow ribbon samples a repeating patch in fixed world coordinates.
	# Cached vertices keep a long street inexpensive when the player turns around.
	if not _surfaces.has(terrain):
		var img:=Art.texture("terrain").get_image()
		if img.is_compressed(): img.decompress()
		var sample:=img.get_region(Rect2i(Art.source_box("terrain",terrain).grow(-2)))
		sample.resize(120,120,Image.INTERPOLATE_LANCZOS)
		_surfaces[terrain]=ImageTexture.create_from_image(sample)
	var key:=[pts,width]
	if not _strokes.has(key):
		var centers:=PackedVector2Array()
		for i in range(1,pts.size()-2,2):
			var a:=Vector2(pts[i],pts[i+1])
			var b:=Vector2(pts[i+2],pts[i+3])
			var k:=maxi(2,ceili(a.distance_to(b)/15.0))
			for j in range(k):
				centers.append(a.lerp(b,float(j)/k))
		centers.append(Vector2(pts[-2],pts[-1]))
		var shape:=PackedVector2Array()
		var last_a:=Vector2.ZERO
		var last_b:=Vector2.ZERO
		var pieces:=[]
		for j in centers.size():
			var p:Vector2=centers[j]
			var normal:Vector2=centers[maxi(0,j-1)].direction_to(centers[mini(j+1,centers.size()-1)]).orthogonal()
			var rad:=width*0.5+sin(j*0.71)*1.8+cos(j*2.6)
			var l:=p+normal*rad
			var r:=p-normal*rad
			if j>0:
				shape=PackedVector2Array([last_a,l,r,last_b])
				if not Geometry2D.triangulate_polygon(shape).is_empty():
					var uv:=PackedVector2Array()
					for v in shape: uv.append(v/118.0)
					pieces.append([shape,uv,Rect2(last_a,Vector2.ZERO).expand(last_b).expand(l).expand(r)])
			last_a=l
			last_b=r
		_strokes[key]=pieces
	var colors:=PackedColorArray([shade])
	for piece in _strokes[key]:
		if _current.intersects(piece[2]):
			c.draw_polygon(piece[0],colors,piece[1],_surfaces[terrain])

func _tree(c,p:Vector2,h:float,n:int) -> void:
	if not _current.grow(74).has_point(p): return
	var kind:int=8 if n%4==0 else {"Spring":9 if n%3==1 else 10,"Summer":10,"Winter":12,"Autumn":11}[_season]
	var alpha:=0.36 if c.avatar.y<=p.y and c.avatar.y>=p.y-h and absf(c.avatar.x-p.x)<h*0.51 else 1.0
	c._ellipse_shadow(p,h*0.71,10.0)
	Art.sprite(c,"courtyard",kind,Rect2(p.x-h*0.62,p.y-h,h*1.24,h),Color(1,1,1,alpha),true,n%2==1)

func _river(c) -> void:
	if _current.end.x<RIVER_X-82 or _current.position.x>RIVER_X+82: return
	var strip:=[70]
	for y in range(int(TOWN.position.y)-9,int(TOWN.end.y)+18,9): strip.append_array([river(y),y])
	_ribbon(c,strip,80,5,Color("#c4ccad"))
	_ribbon(c,strip,66,3,Color("#8eddea"))
	for j in range(195):
		var y:=fposmod(31.6*j+c._clock*10,TOWN.size.y)+TOWN.position.y
		var p:=Vector2(river(y)+24*sin(5.1*j),y)
		if _current.has_point(p):
			c.draw_line(p,p+Vector2(4+j%9,0),Color(0.86,1,1,0.32+sin(j+c._clock*2.5)*0.18),1.2)
	for j in range(ceili(TOWN.size.y/23.0)):
		var y:=j*23+TOWN.position.y
		if not bridge(y) and _current.grow(22).has_point(Vector2(RIVER_X,y)):
			c._object(13,Vector2(river(y)+(-38 if j%2 else 38),y),Vector2(17+j%10,18))
	for y in BRIDGES:
		if y in [180,705,-325]:continue
		var x:=roundi(river(float(y)))-51
		c.draw_rect(Rect2(x,y-21,102,44),Color("#614633"))
		for j in range(15):
			c.draw_rect(Rect2(x+j*7,y-21,6,42),Color("#ca9158" if j%2==0 else "#d7a769"))
			c.draw_rect(Rect2(x+j*7+2,y-16,1,23+j%9),Color("#b07a45"))
		for dy in [-21,21]:
			c.draw_rect(Rect2(x-4,y+dy-6,110,5),Color("#64402c"))
			c.draw_rect(Rect2(x-4,y+dy-7,110,2),Color("#f0b567"))
			for k in [0,34,68,102]:
				c.draw_rect(Rect2(x+k-3,y+dy-10,6,14),Color("#604333"))
				c.draw_rect(Rect2(x+k-3,y+dy-11,6,3),Color("#dfa365"))

func _draw_building(c,p:Vector2,sheet:String,n:int,w:float,h:float,lit:bool=true) -> void:
	if not _current.intersects(Rect2(p-Vector2(w*0.5,h),Vector2(w,h+12))): return
	c._ellipse_shadow(p,w+6,19)
	var tint:=Color.WHITE if lit else Color("#aaa7a4")
	if c.avatar.y<p.y-28 and absf(c.avatar.x-p.x)<w*0.5 and c.avatar.y>p.y-h-16:
		tint.a=0.49
	Art.sprite(c,sheet,n,Rect2(p-Vector2(w/2,h),Vector2(w,h)),tint)
	if _season=="Winter":
		for j in range(4):
			c.draw_rect(Rect2(p.x-0.35*w+j*w*0.19,p.y-1,10+j*2,2),Color("#f4f7ee"))

# Display the actual consignment outside the shop. The frontage stays in
# place after the sale, so changing the roster never puts a fence underfoot.
func _counter(c,feet:Vector2,row:Dictionary)->void:
	var p:=feet+COUNTER
	c._ellipse_shadow(p,75,12)
	for side in [-1,1]:
		c._box(Rect2(p+Vector2(side*29-2,-55),Vector2(4,55)),"#ac7543","#613b25")
	c._box(Rect2(p+Vector2(-31,-28),Vector2(62,24)),"#754123","#533426")
	for i in 3:
		c._r(Rect2(p+Vector2(-30,-25+8*i),Vector2(60,2)),"#cc8f52")
	c._box(Rect2(p+Vector2(-34,-15),Vector2(68,13)),"#82472f","#5c3e28")
	c._r(Rect2(p+Vector2(-32,-14),Vector2(64,2)),"#ffcf8b")
	for i in 7:
		var x:=i*10-35
		c._r(Rect2(p+Vector2(x,-54),Vector2(10,11)),"#d4613a" if i%2==0 else "#fff4d4")
		c._r(Rect2(p+Vector2(x,-43),Vector2(10,4)),"#ad412e" if i%2==0 else "#efc581")
		c._r(Rect2(p+Vector2(x+1,-39),Vector2(8,1)),"#793d29")
	c._r(Rect2(p+Vector2(-35,-55),Vector2(70,2)),"#6f3b26")
	var shop=c._farm.coop.shop
	if row.processing and not shop.basket.is_empty():
		var ids:Array=shop.basket.keys()
		var n:int=ids.size()
		for i in n:
			var x:=p.x+(i%3-mini(n-1,2)*0.5)*19
			var y:=p.y-7-(14 if n>3 and i<3 else 0)
			ShopView.goods_icon(c,ids[i],Rect2(x-9,y-16,18,16))
		c._r(Rect2(p+Vector2(-29,-7),Vector2(58,3)),"#e29e58")
	elif row.ready:
		c._box(Rect2(p+Vector2(-27,-28),Vector2(54,18)),"#205441","#f7d588")
		c._t("판매 완료",p+Vector2(-27,-15),54,10,Color("#fff4d2"),HORIZONTAL_ALIGNMENT_CENTER)
		var r:=2.0+sin(c._clock*4.0)
		for direction in [Vector2.RIGHT,Vector2.DOWN]:
			var center:=p+Vector2(31,-29)
			c.draw_line(center-direction*r,center+direction*r,Color("#ffec90"),1.5)
	elif row.stage>0 and shop.staff.is_empty():
		c._box(Rect2(p+Vector2(-23,-29),Vector2(46,18)),"#fff0c8","#6e3c26")
		c._t("구인",p+Vector2(-23,-16),46,11,Color("#894022"),HORIZONTAL_ALIGNMENT_CENTER)
	else:
		Art.sprite(c,"market_life",3 if row.processing or row.stage==0 else 1,Rect2(p+Vector2(-18,-30),Vector2(36,22)))

# Keep these beds walkable like the other fields. The label belongs to
# the office. The plot itself shows planting, ripeness and mechanisation.
func _beds(c)->void:
	if not _current.intersects(Rect2(-560,250,148,146)): return
	var field=c._farm.coop.field
	var planted:bool=field.planted()
	var ripe:bool=planted and field.ready(c._farm)
	var size:int=field.size_tier if planted else field.level(c._farm)
	var art:int=ShopView.Book.CROP_ART.find(field.crop) if ripe else (15 if c._farm.day-field.start>=4 else 14)
	for i in [0,1,2,4][size]:
		var b:Rect2=BEDS[i]
		c._box(b.grow(2),"#a37847","#655032")
		Art.tile(c,2,b,Color("#fff2cc"),90.0)
		for col in 2:
			var x:=b.position.x+6+col*12
			c._r(Rect2(x-5,b.position.y+1,10,b.size.y-2),"#60382088")
			c._r(Rect2(x-5,b.position.y+1,2,b.size.y-2),"#e8b774")
			if not planted: continue
			for n in 6:
				var y:=b.position.y+12+n*13
				var span:=17 if ripe else 12
				Art.sprite(c,"crops",art,Rect2(x-span*0.5,y-span,span,span))
				if ripe and n==1 and col==0:
					c.draw_circle(Vector2(x+7,y-15),1.5+sin(c._clock*4+i),Color("#fff6a5"))
		if size>=2:
			c._r(Rect2(b.position+Vector2(-2,-2),Vector2(b.size.x+5,3)),"#477375")
			Art.sprite(c,"market_life",14,Rect2(b.position+Vector2(1,-14),Vector2(22,18)))
	if size>=2:
		Art.sprite(c,"market_life",12,Rect2(-474,254,46,32))
	if size>=3:
		Art.sprite(c,"market_life",15,Rect2(-537,253,61,35))

func _dress(c,town:bool,rows:Array) -> void:
	for a in (VILLAS if town else FARMS):
		var p:=Vector2(a[1],a[2])
		if not _current.grow(170).has_point(p):continue
		var office:=PUBLIC.find(VILLAS.find(a)) if town else -1
		if office>=0:
			if office==0: _draw_building(c,p,"high",5,165,131)
			elif office==5: _draw_building(c,p,"high",4,134,147)
			else: _draw_building(c,p,"civic",office,[150,99,151,162,122,135][office],[120,73,105,106,100,145][office])
			continue
		var idx:int=a[0]
		var lot:int=VILLAS.find(a) if town else FARMS.find(a)
		if town and lot==9: continue
		if town and p in SCHOOL_FEET:
			var school:=SCHOOL_FEET.find(p)
			var width:float=138 if school==0 else 115
			var height:float=95 if school==0 else 65
			_draw_building(c,p,"yeon_school",school,width,height,_minute>=420 and _minute<1110)
			for side in [-1,1]:
				var bed:=p+Vector2(side*width*0.43,6)
				c.draw_rect(Rect2(bed-Vector2(10,3),Vector2(20,6)),Color("#784c39"))
				c.draw_rect(Rect2(bed-Vector2(11,4),Vector2(22,2)),Color("#c98750"))
				if _season=="Winter":
					c.draw_rect(Rect2(bed-Vector2(10,6),Vector2(20,3)),Color("#eef7fb"))
				else:
					for dx in [-7,-2,3,8]:
						var bloom:=bed+Vector2(dx,-9+sin(dx))
						c.draw_line(bloom,bloom+Vector2(1,5),Color("#4a6d39"),2)
						c.draw_rect(Rect2(bloom-Vector2(2,2),Vector2(4,4)),Color("#ffce60") if dx<0 else Color("#fa927e"))
			continue
		if lot%4==1: _draw_building(c,p,"dining_street",idx,a[3],a[4])
		else: _draw_building(c,p,"hillside",HOME_ART[lot] if town else posmod(lot*5+int(p.y/12)+1,8),a[3],a[4])
		if idx in [8,9]:
			if not town:
				var side:int=(1 if int(p.x)%2==0 else -1)
				c._object(15,p+Vector2(side*float(a[3])*0.49,7),Vector2(28,25))
				Art.sprite(c,"courtyard",1,Rect2(p.x-side*74-23,p.y-16,46,21))
				if _season!="Winter":
					c._object(12,p+Vector2(-side*51,10),Vector2(32,20))
			if _minute>=360 and _minute<=1180:
				Air._smoke(c,p-Vector2(23,a[4]-8),c._clock,0.65,c._farm.weather_name()=="Wind")
	for i in range(DINERS.size() if town else SITES.size()):
		var p:Vector2=DINERS[i] if town else SITES[i]
		if not _current.grow(145 if not town and i==4 else 125).has_point(p): continue
		if town:
			var live:=Food.is_open(i,c._farm)
			var h:int=[108,92,71,121,123,100][i]
			_draw_building(c,p,"cafe" if i==5 else "dining_street",0 if i==5 else i,[151,112,92,162,146,127][i],h,live)
			if live:
				Air._smoke(c,p+Vector2(31,-h+10),c._clock,0.88,c._farm.weather_name()=="Wind",true)
			if i in [0,1,3,4]: c._object(12,p+Vector2(63,1),Vector2(20,20))
		else:
			var stage:int=rows[i].stage
			_draw_building(c,p,"trade_sites",i if stage<2 else i+6,133+stage*6,102+stage*6)
			if i==4: _counter(c,p,rows[i])
			elif i!=5 and rows[i].processing:
				Air._smoke(c,p-Vector2(27,96),c._clock,1.0,false)
			if stage>0:
				Art.sprite(c,"courtyard",6,Rect2(p.x+50,p.y-22,35,26))
				c.draw_line(p+Vector2(-57,-4),p+Vector2(-57,-45),Color("#5a3c26"),2)
				c.draw_rect(Rect2(p+Vector2(-56,-45),Vector2(22,14)),Color("#cb592e"))
				c._t(str(stage),p+Vector2(-56,-34),22,11,Color("#fff0ae"),HORIZONTAL_ALIGNMENT_CENTER)
			if stage==3:
				Art.sprite(c,"courtyard",6,Rect2(p.x-76,p.y-22,34,22))
				c.draw_circle(p+Vector2(-56,-40),2,Color("#ffe39b"))
			if i==1:
				for j in range(3):
					Art.sprite(c,"animals",0,Rect2(369+56*j,455+sin(j*6.9)*20,42,38))
			if i==3:
				for j in range(4):
					c._object(7,Vector2(-716+52*j,104+j%2*19),Vector2(43,41))

func landscape(c,view:Rect2,rows:Array) -> void:
	var town:bool=c.id=="village"
	_current=view.grow(12)
	_season=c._farm.season_name()
	_minute=c._farm.minute_of_day
	var is_snow:=_season=="Winter"
	var grass:Color={"Spring":Color("#e4f1c7"),"Summer":Color("#b4ddb6"),"Autumn":Color("#ffda92"),"Winter":Color("#c6d1d8")}[_season]
	Art.tile(c,0,_current,grass,138.0)
	if is_snow: c.draw_rect(_current,Color("#e3ecedd0"))
	if town and view.position.y < -540:HillWalk.terrain(c)
	if town:Ridge.ground(c,view)
	if town and view.end.y>1000:South.draw(c,view)
	var roads:Array=TOWN_ROADS if town else FIELD_ROADS
	for index in roads.size():
		if town and index in c.streets.WIDTH:continue
		var road:Array=roads[index]
		_ribbon(c,road,road[0]+10,1,Color(0.93,0.91,0.82,0.38))
		_ribbon(c,road,road[0],1,Color("#fce4bf" if not is_snow else "#cbc6bd"))
	var bounds:=limits(c.id)
	for j in range(1550 if town else 630):
		var p:=Vector2(fposmod(43.27*j*j+417*j,bounds.size.x)+bounds.position.x,fposmod(87.49*j+2.517*j*j,bounds.size.y if town else 810.0)+bounds.position.y)
		if not _current.grow(12).has_point(p) or (town and c.Precinct.contains(p)): continue
		if j%4==0:
			c.draw_rect(Rect2(p,Vector2(4,1)),Color("#48352346"))
		elif j%5==0: c._object(13,p,Vector2(12,10))
		elif not is_snow and j%3==0: c._object(12,p,Vector2(13+j%9,12+j%5))
	if town:
		c.Alley.soil(c,view)
		c.precinct_ground()
		if view.position.y < -540:HillWalk.details(c)
		_river(c)
		if view.position.y < -615:HillArt.draw(c)
		c.streets.draw(c,view)
		Ridge.trees(c,view)
		c._farm.wildgrass.draw(c,view)
		c.Alley.ground(c,view)
		c.Square.ground(c,view)
		Avenue.draw(c,self,view)
		c.park.draw(c,view)
		Motors.frontage(c,self,view)
	# Local patios, small vegetable patches, weaving and firewood by the walls.
	for spec in ([[114,497,4,55],[566,726,15,46],[410,543,14,50],[872,647,6,38],
		[730,-313,5,32],[158,573,13,28],[2606,751,1,57],
		[2488,104,4,27],[1318,327,13,26],[1174,533,13,31],
		[1528,79,14,39],[2598,616,6,32],[1741,388,13,25],[1077,791,0,77],
		[886,800,14,49],[1832,596,2,43],[2402,596,1,57],[2294,800,0,69]] if town else
		[[76,-16,0,64],[286,-45,1,53],[531,386,1,70],[373,395,1,62],[194,408,14,62],
		[-321,109,6,50],[-486,109,6,42],[-290,8,0,57],[-222,317,1,55],[-394,452,1,45],
		[111,78,1,57],[514,442,1,64],[385,453,1,64],[-295,-67,14,42],[-210,70,6,45]]):
		var p:=Vector2(spec[0],spec[1])
		if town and (c.streets.margin(p)<27 or c.Precinct.contains(p)):continue
		if _current.grow(65).has_point(p):
			Art.sprite(c,"courtyard",spec[2],Rect2(p.x-spec[3]*0.5,p.y-spec[3]*0.75,spec[3],spec[3]*0.75))
	if not town:
		c._farm.wildgrass.draw(c,view)
		for b in [Rect2(41,-120,71,71),Rect2(351,-148,45,63),Rect2(-400,288,139,40),Rect2(-92,17,103,32),Rect2(-128,360,105,45)]:
			if not b.intersects(_current): continue
			Art.tile(c,2,b,Color("#fff3cd"),98.0)
			for x in range(int(b.position.x)+8,int(b.end.x),17):
				for y in range(int(b.position.y)+12,int(b.end.y),14):
					if not is_snow: Art.sprite(c,"crops",14 if _season=="Spring" else 6,Rect2(x-8,y-12,16,16))

	var trees:Array=TOWN_TREES if town else COUNTRY_TREES
	for i in range(trees.size()):
		var a:Array=trees[i]
		if town and (c.streets.margin(Vector2(a[0],a[1]))<17 or c.Precinct.contains(Vector2(a[0],a[1]))):continue
		_tree(c,Vector2(a[0],a[1]),a[2],i)
	for j in range(ceili(TOWN.size.x/31.0)+1 if town else 48):
		var p:=Vector2(bounds.position.x+j*31,bounds.position.y+33+sin(j*4.1)*8)
		if not town or absf(p.x-river(p.y))>45: _tree(c,p,59+j%4*8,j)
		p.y=bounds.end.y-3+sin(j*3.4)*10
		if (town and absf(p.x-river(p.y))>46) or (not town and absf(p.x-320)>47): _tree(c,p,58+j%5*4,j)
	if not town and rows[5].stage>0 and c._farm.day>c._farm.DAYS_PER_YEAR: _beds(c)
	_dress(c,town,rows)
	if town:
		Landmarks.draw(c,view,_season,_minute)
		for line in [[1246,-119,1558,-165],[1560,-165,1885,-183],[2242,-76,2480,-109],[2546,-160,2832,-196],[1725,291,1965,259]]:
			var prev:=Vector2(line[0],line[1])
			for j in range(1,13):
				var u:=j/12.0
				var p:=Vector2(lerpf(line[0],line[2],u),lerpf(line[1],line[3],u)+14*sin(PI*u))
				c.draw_line(prev,p,Color("#453c32"),1)
				c.draw_circle(p+Vector2(0,3),2.1,Color("#ffe198" if _minute>1000 else "#fff4ca"))
				prev=p

func lights(c,dark:float,rows:Array) -> void:
	var town:bool=c.id=="village"
	if town:
		if c.view.position.y < -615:HillArt.lights(c,dark)
		for i in SCHOOLS.size():
			var school:Vector2=SCHOOL_FEET[i]
			c._tag(school-Vector2(0,95 if i==0 else 65),SCHOOLS[i],78 if i==0 else 64,c._near(entrance(school)))
		for idx in PUBLIC.size():
			var feet:=public_foot(idx)
			if not _current.grow(108).has_point(feet): continue
			var near:bool=c._near(entrance(feet))
			var building:Array=VILLAS[PUBLIC[idx]]
			if dark>0.12 and idx>=3:
				Air._lantern(c,feet+Vector2(-25,-21),dark,c._clock)
				Air._lantern(c,feet+Vector2(25,-21),dark,c._clock)
			c._tag(feet-Vector2(0,building[4]*0.75),OFFICES[idx],48,near)
	for i in range(DINERS.size() if town else SITES.size()):
		var p:Vector2=DINERS[i] if town else SITES[i]
		if not _current.grow(95).has_point(p): continue
		var label:String=Food.PLACES[i].title if town else (rows[i].title if rows[i].stage==0 else rows[i].description)
		var lit:bool=Food.is_open(i,c._farm) if town else rows[i].stage>0
		if lit and dark>0.12:
			Air._lantern(c,p+Vector2(-40,-40),dark,c._clock)
			Air._lantern(c,p+Vector2(40,-40),dark,c._clock)
			for r in [29,22,13]: c.draw_circle(p+Vector2(0,-20),r,Color(1,0.65,0.19,dark*0.105))
		var near:bool=c._near(entrance(p))
		var y:=p.y-65 if not town or i!=2 else p.y-48
		if town and not lit: label+=" · 닫힘"
		if not town and rows[i].stage>0:
			if i==4:
				if rows[i].ready: label+=" · 정산"
				elif rows[i].processing: label+=" · 판매 중"
				elif c._farm.coop.shop.staff.is_empty(): label+=" · 구인"
				else: label+=" · %d명"%c._farm.coop.shop.staff.size()
			elif i==5:
				if c._farm.coop.field.ready(c._farm): label+=" · 수확"
				elif c._farm.coop.field.planted(): label+=" · 자라는 중"
			elif rows[i].ready: label+=" · 판매"
		c._tag(Vector2(p.x,y),label,48,near)
