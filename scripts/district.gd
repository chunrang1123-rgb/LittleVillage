extends RefCounted
const Roadside=preload("res://scripts/roadside_farms.gd")
## Authoritative coordinates are the ground contacts. Draw positions, visitors,
## interaction reach and map markers all use these same anchors.
const House=preload("res://scripts/hanok_facades.gd")
const Garden=preload("res://scripts/korean_garden.gd")
const MaeulGardens=preload("res://scripts/maeul_gardens.gd")
const Park=preload("res://scripts/park.gd")
const Motors=preload("res://scripts/street_art.gd")
const Avenue=preload("res://scripts/avenue.gd")
const PUBLIC := [2,0,12,8,3,13]
const OFFICES := ["면사무소","우체국","농협","소방서","경찰서","솔내병원"]
const DINERS := [Vector2(2584,-33),Vector2(3274,-192),Vector2(3496,672),Vector2(4375,15),Vector2(4984,-157),Vector2(2782,620)]
const SITES := [Vector2(204,-20),Vector2(469,382),Vector2(-413,109),Vector2(-634,-44),Vector2(-165,61),Vector2(-287,397)]
const Trail=preload("res://scripts/trail_walk.gd")
const Ridge=preload("res://scripts/overlook.gd")
const South=preload("res://scripts/south_fields.gd")
const OLD := Rect2(24,53,592,246)
const TOWN := Rect2(24,-3282,8568,5716)
const HillArt=preload("res://scripts/hill_art.gd")
const HillWalk=preload("res://scripts/hill_walk.gd")
const ESTATE := Rect2(-752,-205,1368,816)
const BRIDGES := [-754,180,1151,-2590,2110]
const RIVER_X := 3859
const COUNTER := Vector2(108,7)
const BEDS := [Rect2(-449,300,24,82),Rect2(-477,300,24,82),Rect2(-505,300,24,82),Rect2(-533,300,24,82)]
const VILLAS := [
	[9,359,-830,114,80],[8,1043,-519,106,75],[5,1598,-849,116,97],
	[7,2185,-919,98,78],[9,2847,-1220,128,87],[11,3513,-954,91,68],
	[8,4235,-937,119,85],[9,4875,-1191,106,90],
	[6,2288,778,87,79],[7,2782,620,100,80],[11,4231,737,96,76],[10,4958,667,126,116],
	[9,470,1016,109,92],[10,1332,946,106,89],[8,1839,1458,92,72],[7,914,1542,92,81],
	[9,2605,1495,126,96],[8,3408,1542,96,72],[8,4153,1510,113,86],[9,4793,1745,139,99]
]
# Appearance stays with the lot when a house moves.
const HOME_ART := [1, 3, 3, 6, 1, 1, 6, 1, 5, 7, 4, 4, 7, 2, 3, 2, 5, 4, 0, 3]
const SCHOOLS := ["솔내초등학교", "햇살유치원"]
const SCHOOL_FEET := [Vector2(2605,1495), Vector2(3408,1542)]
const FARMS := [[8,-570,393,93,77],[10,-461,483,128,105],[9,-103,523,112,94],
	[8,153,457,101,89],[11,-97,306,80,64],[9,459,-70,110,90],[10,-354,-113,100,75]]
static func limits(id:String)->Rect2:
	if id in Trail.LIMITS:return Trail.LIMITS[id]
	return TOWN if id=="village" else ESTATE if id=="westfield" else OLD
static func river(y:float)->float:
	var bend:=(y-180.0)/3.0525+180.0
	return RIVER_X+sin(bend*0.0125+0.45)*15.0-sin((bend+36.0)/48.0)*8.0
static func bridge(y:float)->bool:
	for at in BRIDGES:
		if absf(y-at)<=(39.0 if at==180 else 29.0 if at in [-754,1151] else 20.0):return true
	return false
static func blocked(id:String,p:Vector2)->bool:
	if id in ["backmountain","range"]: return Trail.blocked(id,p)
	if id!="village" and id!="westfield": return false
	var town:=id=="village"
	if town:
		if p.y < -1415 and (HillArt.blocked(p) or HillWalk.blocked(p)):return true
		if Park.blocked(p) or Rect2(679,-479,158,54).has_point(p): return true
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
const GAS:=Vector2(758,-408)
const STOPS:=[Vector2(1302,225),Vector2(1887,530),Vector2(2607,1621),Vector2(4573,137),Vector2(6401,229)]
const STOP_NAMES:=["마트거리","중앙시장","학교","동쪽 다리","문화거리"]
const PUMP:=Rect2(669,-524,178,96)
const ARTS:=[Vector2(5661,-390),Vector2(6360,-538),Vector2(7073,-394),Vector2(5698,530),Vector2(6410,483),Vector2(7104,580),Vector2(5828,-1010),Vector2(6771,-1010)]
const VENUES:=["솔내 문화센터","달마루 공연장","별빛 영화관","구름 노래방","반딧불 오락실","느티 작은도서관","솔내 실내체육관","한판 당구장"]
const TOWN_ROADS:=[
	[58,30,180,485,180,980,180,1350,180,1861,180,2290,180,2620,180,3016,180,3374,180,3667,180,4050,180,4392,180,4732,180,5115,180,5396,180,5828,180,6401,180,6938,180,7585,180,8621,180],
	[44,736,180,736,-86,758,-294,758,-399],
	[32,315,10,736,10],
	[31,5396,180,5504,-83,5557,-310,5661,-366,5950,-240,6360,-486,6797,-286,7073,-360,7267,-35,7319,180],
	[26,5828,198,5950,-240],
	[25,6401,180,6360,-486],
	[22,6938,180,6797,-286],
	[31,5396,180,5517,493,5698,574,6012,613,6410,541,6780,641,7104,620,7298,633,7319,180],
	[25,5828,198,6012,613],
	[25,6401,180,6549,291,6586,574,6382,994],
	[25,6938,180,6780,641],
	[21,5258,1181,5587,766,6012,613],
	[20,5689,-782,5828,-974,6124,-923,6503,-912,6771,-974,7082,-743],
	[21,5258,-660,5689,-782,6331,-830,7082,-743,7308,-671,7272,-355,7267,-35],
	[36,315,180,315,-193,438,-334,642,-697,1166,-702,1580,-688,1998,-641,2350,-723,2942,-791,3360,-730,3694,-754,4064,-754,4481,-684,4952,-825,5258,-660],
	[17,1103,88,1240,-12,1238,-321,1169,-702,1027,-862,921,-967],
	[31,2013,180,2054,-364,1998,-641,2094,-699],
	[27,2614,174,2653,-134,2836,-364,2812,-791],
	[26,2978,219,3186,-64,3400,-147,3611,-364,3685,-741],
	[35,4392,180,4196,32,4190,-147,4274,-418,4481,-684],
	[27,4732,228,4914,58,5043,-172,4952,-825],
	[21,503,180,503,-36,492,-82],
	[22,1119,137,1134,-59],
	[23,1743,186,1746,-12,1780,-147],
	[38,944,180,971,517,855,778,808,1096,592,1212,352,1114,130,1175,2,1175],
	[35,971,517,1180,522,1513,461,1667,485,1874,498,2102,382,2305,180],
	[28,808,1096,1223,1096,1713,1111,2120,935,2510,846,2925,907,3132,752,3445,796],
	[22,2120,935,1820,715,1874,498],
	[21,918,1547,921,1312,810,1096],
	[35,1713,1111,1732,1358,1732,1510,1983,1606,2333,1584,2605,1584,2990,1597,2960,1392,3052,1188,3482,1114,3659,1151,4064,1151,4636,1029,5002,1231,5258,1181],
	[32,2305,180,2496,387,2512,639,2510,846,2734,1177,3052,1188],
	[30,2975,219,3156,448,3088,622,3132,752,3052,1188,3274,1458],
	[35,4392,180,4627,456,4582,787,4636,1029,4429,1310,4322,1603],
	[18,4582,787,5050,883,5115,1096],
	[17,2496,387,2827,306,2975,219],
	[17,636,-697,444,-758,359,-839],
	[19,1652,-749,1595,-858],
	[18,2505,846,2320,828,2288,768],
	[19,1180,517,988,491],
	[18,3478,803,3408,1109],
	[22,1223,988,1269,883],
	[25,2990,1597,3404,1612,3656,1593],
	[20,1713,1111,2120,935,2510,846],
	[18,154,167,154,-410,278,-647],
	[17,592,1212,464,1109,470,1048],
	[17,1223,1096,1336,981],
	[18,3052,1188,2842,828,2773,611],
	[18,3445,796,3496,655],
	[19,2601,1584,2605,1486],
	[17,3404,1612,3408,1536],
	[18,4392,147,4370,2],
	[32,44,-2430,459,-2398,888,-2420,1288,-2480,1804,-2610,2294,-2625,2720,-2720,3065,-2664,3348,-2610,3626,-2590,4048,-2590,4458,-2448,4773,-2390,5217,-2422,5606,-2520,6198,-2710,6790,-2730,7178,-2685,7492,-2600],
	[27,888,-2448,888,-2420,1103,-2218,1033,-1891,1192,-1615,1151,-1167,1169,-702],
	[23,2720,-2748,2720,-2720,2538,-2490,2647,-2220,2758,-1940,2577,-1671,2516,-1165,2608,-784,2812,-791],
	[29,4773,-2418,4773,-2390,4570,-2229,4438,-1971,4603,-1608,4666,-1176,4481,-684],
	[25,6790,-2758,6790,-2730,6586,-2494,6382,-2358,6225,-1979,6331,-1641,6382,-1285,6503,-912],
	[17,1804,-2610,1896,-2780,1961,-2920],
	[18,5606,-2520,5698,-2740,5883,-2920],
	[16,154,117,244,117],
	[16,1772,698,1819,667,1874,498],
	[18,2978,1246,3052,1188],
	[21,921,-952,771,-923,660,-873,575,-830,385,-745,202,-625],
	[18,1323,1005,1330,1092,1480,1172,1491,1397,1634,1647,1837,1747,2039,1852,2311,1825,2568,1703,2605,1582],
	[17,1800,1734,1867,1944,1767,2137,1648,2267,1302,2316,834,2261,453,2335,305,2188,475,2043,868,1969,925,1571],
	[23,1794,2080,2222,2136,2646,2090,3060,2160,3348,2077,3656,2110,4126,2110,4544,2193,4951,2151,5317,2043,5568,1980,5963,1933,6390,2056,6880,2000,7326,2040,7936,1940,8371,1642],
	[17,2990,1597,3071,1762,3312,1915,3348,2077,3358,2323],
	[15,4322,1603,4200,1966,4126,2110,4338,2355],
	[19,5258,1181,5289,1799,5317,2043,5402,2363],
	[23,7319,180,7744,321,7955,667,8012,1033,8371,1642,8288,2189,7977,2288,7513,2302,7324,2040,7422,1555,7363,1294],
	[21,7476,-2600,7914,-2455,7861,-1267,7687,-591,7855,-338,7955,180],
	[17,7178,-2685,7418,-2900,7752,-2980,8242,-2818,7914,-2455],
	[19,207,902,309,783,672,746,855,778],
	[17,2094,-699,2185,-812,2185,-884],
	[15,1033,-1891,1389,-1757,1608,-1808,1943,-1658,2244,-1759,2577,-1671],
	[16,4603,-1608,4867,-1795,5228,-1870,5510,-1788,5994,-1864,6225,-1979],
	# The south bank is a consolidated block. Keep headlands straight for the
	# tiller. The track by the coop runs north through the pedestrian crossing.
	[13,30,233,914,233],
	[19,30,374,932,374],
	[18,30,502,938,502],
	[19,338,233,338,502,289,554,289,660],
	[18,612,233,612,502],
	[14,503,214,503,233],[15,362,148,362,106,410,93],[15,154,214,154,233],[19,362,214,362,226,338,243],
	[16,154,-211,293,-211],[14,154,-72,290,-72]
]
# Every through road serves an entrance or a field headland. Gentle bends
# start beyond the four central, fenced production plots.
const FIELD_ROADS:=[
	[34,-780,180,634,180],
	[26,320,625,320,24,295,-18,295,-116],
	[20,576,-51,457,-51,338,16,218,16,66,16,41,45,41,300],
	[18,41,300,320,300,615,300],
	[15,320,54,592,54],[15,592,54,592,180],
	[18,41,300,50,382,152,396,320,396,430,414,548,394,615,420],
	[19,-173,180,-173,90,-143,-46,-220,-94,-354,-89,-483,-38,-569,-8,-633,-31],
	[19,-634,180,-634,-31],
	[19,-413,180,-413,128,-467,65,-483,-38],
	[19,41,93,-169,93,-237,109,-251,143,-251,180],
	[19,-641,180,-641,333,-608,418,-530,472,-435,523,-354,441,-302,420,-210,425,-183,385,-200,300,-200,180],
	[16,-642,296,-200,296,41,300],
	[19,-413,180,-413,296,-408,335,-311,417],
	[18,-183,384,-76,343,41,300],
	[23,-180,422,-105,552,43,508,177,493,320,502],
	[18,-531,471,-561,402]
]
const TOWN_TREES:=[
	[381,-425,57],[808,-153,75],[1290,-250,77],[2290,-418,52],[2446,-514,71],[2910,-64,64],[3102,-549,58],[3502,-364,57],[4568,-394,72],[4840,-553,54],
	[337,590,52],[174,874,70],[646,696,66],[1069,839,84],[1622,805,75],[1978,883,57],
	[2209,476,57],[2472,724,57],[2969,452,69],[3517,385,60],[4227,472,70],[4806,480,64],[5278,733,66],
	[1267,1405,79],[1447,1349,52],[2126,1612,81],[2960,1501,81],[3556,1423,56],[4200,1005,70],[4677,1523,79],[5197,861,64],
	[736,-1011,50],[1302,-956,57],[1865,-834,70],[2653,-937,63],[3282,-971,75],[4680,-882,61],[5441,-3,76],[5739,-79,65],[6255,-199,68],[6660,-216,62],[7012,-53,74],[7308,-597,71],[5846,-660,65],[6817,-706,74],[6133,433,76],[6771,356,69],[7300,633,72],[5576,761,68],[6253,742,65],[7071,776,64]
]
const COUNTRY_TREES:=[
	[-722,-2,82],[-714,93,94],[-706,327,88],[-587,109,82],[-507,30,86],[-494,76,59],[-340,84,63],[-312,49,72],[-389,-43,84],[-262,-77,77],[-73,-45,98],[29,42,64],[340,-100,85],[566,-18,70],
	[-726,426,80],[-677,395,61],[-705,475,72],[-681,458,58],[-158,338,71],[-34,432,80],[119,350,63],[213,475,91],[404,497,70],[574,384,63]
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
	if c.id=="village":
			if c.streets.margin(p)<17:return
			var k:int=[2,3,6,9,1,4,0,8,3,2,7,9][posmod(n,12)]
			if p.y< -1430:k=[2,10,11,7][posmod(n,4)]
			Garden.tree(c,p,h,k,c._farm._season_index())
			return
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
		if y in [180,1151,-754]:continue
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
	if not _current.intersects(Rect2(-560,209,148,187)): return
	var field=c._farm.coop.field
	var planted:bool=field.planted()
	var ripe:bool=planted and field.ready(c._farm)
	var size:int=field.size_tier if planted else field.level(c._farm)
	var art:int=ShopView.Book.CROP_ART.find(field.crop) if ripe else (15 if c._farm.day-field.start>=4 else 14)
	var volume:int=field.area(c._farm)
	var strips:=mini(4,volume/12)
	for i in strips:
		var b:Rect2=BEDS[i]
		c._box(b.grow(2),"#a37847","#655032")
		Art.tile(c,2,b,Color("#fff2cc"),90.0)
		for col in 2:
			var x:=b.position.x+6+col*12
			c._r(Rect2(x-5,b.position.y+1,10,b.size.y-2),"#60382088")
			c._r(Rect2(x-5,b.position.y+1,2,b.size.y-2),"#e8b774")
			if not planted: continue
			var count:=6 if volume<=48 else (8 if volume<=96 else 10)
			for n in count:
				var y:=b.position.y+12+n*75.0/count
				var span:=(17 if ripe else 12) if count==6 else (13 if ripe else 10)
				var slot:=Rect2(x-span*0.5,y-span,span,span)
				if ripe and field.crop=="onion":ShopView.Book.Onion.icon(c,"onion",slot)
				else:Art.sprite(c,"crops",art,slot)
				if ripe and n==1 and col==0:
					c.draw_circle(Vector2(x+7,y-15),1.5+sin(c._clock*4+i),Color("#fff6a5"))
		if size>=2:
			c._r(Rect2(b.position+Vector2(-2,-2),Vector2(b.size.x+5,3)),"#477375")
			Art.sprite(c,"market_life",14,Rect2(b.position+Vector2(1,-14),Vector2(22,18)))
	if volume>=96:
		# Main water line and paired sprinkler heads across the long rows.
		c._r(Rect2(-532,384,108,3),"#477375")
		for j in strips:
			var nozzle:Vector2=BEDS[j].end-Vector2(12,-3)
			c.draw_circle(nozzle,3,Color("#244d49"))
			if planted and not ripe:
				for k in 5:
					var t:=fposmod(c._clock*0.85+k*0.33+j*0.13,1.0)
					c.draw_circle(nozzle+Vector2((k-2)*6*t,-71*t),1.2,Color("#a9e9fa",1.0-t))
	if size>=2:
		Art.sprite(c,"market_life",12,Rect2(-477,209,46,32))
	if size>=3:
		Art.sprite(c,"market_life",15,Rect2(-498,238,61,35))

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
		if town:
			House.draw(c,lot,p,a[3],a[4],c._farm._season_index(),_minute)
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
					c._object(7,Vector2(-716+52*j,85+j%2*9),Vector2(40,39))

func landscape(c,view:Rect2,rows:Array) -> void:
	var town:bool=c.id=="village"
	_current=view.grow(12)
	_season=c._farm.season_name()
	_minute=c._farm.minute_of_day
	var is_snow:=_season=="Winter"
	var grass:Color={"Spring":Color("#e4f1c7"),"Summer":Color("#b4ddb6"),"Autumn":Color("#ffda92"),"Winter":Color("#c6d1d8")}[_season]
	Art.tile(c,0,_current,grass,138.0)
	if is_snow: c.draw_rect(_current,Color("#e3ecedd0"))
	if town and view.position.y < -1290:HillWalk.terrain(c)
	if town:Ridge.ground(c,view)
	if town and view.end.y>1790:South.draw(c,view)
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
	Roadside.draw(c,view)
	if town:
		c.Alley.soil(c,view)
		c.precinct_ground()
		if view.position.y < -1290:HillWalk.details(c)
		_river(c)
		if view.position.y < -1365:HillArt.draw(c)
		c.streets.draw(c,view)
		Ridge.trees(c,view)
		c._farm.wildgrass.draw(c,view)
		c.Alley.ground(c,view)
		MaeulGardens.ground(c,view)
		c.Square.ground(c,view)
		Avenue.draw(c,self,view)
		c.park.draw(c,view)
		Motors.frontage(c,self,view)
	# Local patios, small vegetable patches, weaving and firewood by the walls.
	for spec in ([[211,766,4,55],[1047,1190,15,46],[758,852,14,50],[1613,1044,6,38],
		[1350,-732,5,32],[292,907,13,28],[4821,1236,1,57],
		[4603,39,4,27],[2438,452,13,26],[2172,833,13,31],
		[2827,-7,14,39],[4806,987,6,32],[3221,565,13,25],[1992,1310,0,77],
		[1639,1327,14,49],[3389,950,2,43],[4444,950,1,57],[4244,1327,0,69]] if town else
		[[76,-16,0,64],[286,-45,1,53],[531,386,1,70],[373,395,1,62],[194,408,14,62],
		[-321,109,6,50],[-486,109,6,42],[-290,8,0,57],[-222,317,1,55],[-394,452,1,45],
		[111,78,1,57],[514,442,1,64],[385,453,1,64],[-295,-67,14,42],[-210,70,6,45]]):
		var p:=Vector2(spec[0],spec[1])
		if town and (c.streets.margin(p)<27 or c.Precinct.contains(p)):continue
		if Roadside.cultivated(c.id,p):continue
		if _current.grow(65).has_point(p):
			Art.sprite(c,"courtyard",spec[2],Rect2(p.x-spec[3]*0.5,p.y-spec[3]*0.75,spec[3],spec[3]*0.75))
	if not town:
		c._farm.wildgrass.draw(c,view)
		for b in [Rect2(41,-120,71,50),Rect2(351,-148,45,63),Rect2(-392,305,36,62),Rect2(-92,17,103,32),Rect2(-128,360,105,45)]:
			if not b.intersects(_current): continue
			Art.tile(c,2,b,Color("#fff3cd"),98.0)
			for x in range(int(b.position.x)+8,int(b.end.x),17):
				for y in range(int(b.position.y)+12,int(b.end.y),14):
					if not is_snow: Art.sprite(c,"crops",14 if _season=="Spring" else 6,Rect2(x-8,y-12,16,16))

	var trees:Array=TOWN_TREES if town else COUNTRY_TREES
	for i in range(trees.size()):
		var a:Array=trees[i]
		if town and (c.streets.margin(Vector2(a[0],a[1]))<17 or c.Precinct.contains(Vector2(a[0],a[1]))):continue
		if Roadside.cultivated(c.id,Vector2(a[0],a[1])):continue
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
		for line in [[2305,-373,2882,-458],[2886,-458,3487,-492],[4148,-294,4588,-355],[4710,-449,5239,-516],[3191,385,3635,326]]:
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
		if c.view.position.y < -1365:HillArt.lights(c,dark)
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
