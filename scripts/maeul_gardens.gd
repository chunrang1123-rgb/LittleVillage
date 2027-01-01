extends RefCounted
## Hand-planted street trees and private gardens. Draw these under the house
## layer and actors. None of the ornamental beds claim a harvest or a tile.
const G=preload("res://scripts/korean_garden.gd")
const INK:=Color("503332")
const SNOW:=Color("eef5f5")
const CANE:=Color("bc8652")
# Each record describes one planting group: ground contact, height, species,
# and an optional companion planting (small shrub or perennial).
const COURTS:=[
	# Two approaches to the stone spring, with a gap for the benches and stairs.
	[1354,-473,84,4,1],[1474,-542,79,4,-1],[1618,-513,91,4,0],
	[1663,-404,67,4,-1],[1330,-303,69,3,5],[1549,-362,56,1,3],
	# The old kiln and seamstress's lane.
	[921,-529,70,6,2],[988,-589,58,9,-1],[1088,-573,72,4,0],
	[1030,-349,64,3,-1],[1831,-445,67,9,1],[1870,-574,62,8,6],
	# Windbreak behind the pine nut house, birch at the fisherman's home.
	[2729,-1275,83,2,-1],[2783,-1314,62,2,-1],[2988,-1208,70,11,7],
	[3376,-934,79,7,-1],[3404,-993,73,7,0],[3633,-970,81,5,3],
	[4124,-965,72,6,2],[4369,-925,83,9,4],[4746,-1186,78,1,1],[4970,-1248,73,2,-1],
	# South of the bridge, the basket maker grows willow and a carpenter
	# stacks kindling. A persimmon shades the onggi terrace.
	[4090,748,81,5,3],[4356,702,62,5,7],[4831,629,73,2,4],
	[1939,1441,79,6,6],[790,1503,78,2,1],[1039,1542,75,7,7],
	[4003,1486,69,11,3],[4282,1464,77,6,-1],[4627,1722,80,10,0],[4919,1732,68,2,7],
	# Municipal gates, small courtyards and village storefronts.
	[211,-841,73,3,1],[544,-746,64,9,0],[1420,-839,88,0,1],[1782,-867,86,0,2],
	[2045,-920,78,0,4],[2375,-924,74,0,3],[268,1011,69,6,6],[662,993,75,3,5],
	[1546,929,62,7,3],[2085,778,68,8,1],[2425,665,68,8,1],
	[2769,1514,81,1,4],[3210,1484,77,9,0],
	[440,102,52,4,2],[681,101,55,4,1],[617,-147,73,6,2],[986,-58,60,8,4],[1298,-24,59,9,6],
	[1652,-68,75,3,0],[1920,-121,78,1,4],[778,554,63,6,-1],
	[2409,-57,71,3,6],[2750,-54,73,9,1],[3118,-208,67,8,4],[3425,-243,75,1,0],
	[3340,640,83,6,5],[3644,681,74,3,4],[4544,6,65,2,3],[4806,-140,85,3,6],
	[2655,583,79,4,1],[2970,638,77,1,3],
	# Keep large performance venues visible from the road.
	[5816,-421,79,1,1],[6200,-571,78,7,0],[6537,-546,76,7,3],[7206,-424,71,8,5],
	[5577,438,71,4,6],[6280,490,63,9,3],[6961,588,91,3,4],
	[5641,-1010,80,7,5],[5996,-1055,69,7,7],[6960,-1009,72,8,2]
]
const GINKGO:=[842,917,996,1320,1405,1886,1954,2160,2238,2317,2835,2907,3004,3153,3231,
	4068,4144,4526,4606,4695,5120,5218,5305,6066,6213,6506,6596,7110,7192,7472,7558]
# Short runs of riparian plants leave fishing places and all five spans open.
const BANKS:=[
	[-2141,-1],[-1978,1],[-1764,-1],[-1553,1],[-1371,-1],[-1167,1],[-936,-1],[-838,1],
	[-643,-1],[-449,1],[-257,-1],[-63,-1],[34,1],[351,1],[398,-1],[542,1],[784,-1],
	[1018,1],[1044,-1],[1363,-1],[1508,1],[1703,1],[1938,-1],[2003,1],[2270,-1]]
# Seasonal companion strips are planted horizontally along low fences.
const BORDERS:=[
	[1423,-374,0,5,4],[1545,-323,2,3,7],[1616,-449,1,6,4],[1280,-417,1,4,0],
	[981,-408,2,6,4],[1050,-310,6,4,1],[1821,-519,5,4,1],[1935,-578,6,2,4],
	[1451,-802,0,3,4],[1690,-787,1,5,4],[271,-749,6,5,4],[1034,915,3,4,0],
	[1920,1419,6,4,0],[1969,-830,1,5,7],[2791,-1142,4,6,7],[4155,-833,0,4,2],
	[3322,1426,2,4,6],[2825,1494,3,4,1],[2898,684,4,3,1],[3370,-66,7,6,5],
	[4294,430,6,4,2],[5013,735,1,3,4],[4664,1664,4,0,7],[6446,603,3,6,4],
	[5628,-274,1,5,4],[7065,693,5,6,0],[6210,-487,1,4,5],[6460,-309,0,3,4]]
# [villa ID, east, south, detail]. Tied to the same village anchors as doors.
const DETAILS:=[
	[1,-139,44,0],[4,-69,17,1],[5,128,18,2],[6,85,-5,1],[7,-143,40,0],
	[10,-141,-102,2],[11,151,35,2],[14,157,60,0],[15,80,9,1],[15,140,50,1],
	[18,-147,48,0],[18,-148,92,0],[19,-97,8,1],[19,175,19,0]]
static func ground(c,view:Rect2)->void:
	var season:int=c._farm._season_index()
	var near:=view.grow(104)
	for item in COURTS:
		var p:=Vector2(item[0],item[1])
		if not near.has_point(p):continue
		if c.streets.margin(p)<27 or c.District.Roadside.cultivated(c.id,p):continue
		G.tree(c,p,item[2],item[3],season)
		if item[4]>=0:G.flowers(c,p+Vector2(14,8),item[4],season)
	if near.position.y<=120 and near.end.y>=97:
		for x in GINKGO:
			if x<near.position.x or x>near.end.x:continue
			var p:=Vector2(x,108+x%9)
			if c.streets.margin(p)<27 or c.District.Roadside.cultivated(c.id,p):continue
			G.tree(c,p,66+x%14,0,season)
			if x%3==0:G.flowers(c,p+Vector2(-17,4),4 if x%2 else 2,season)
	if absf(near.get_center().x-c.District.RIVER_X)<near.size.x*.5+133:
		for item in BANKS:
			var y:int=item[0]
			if y<near.position.y or y>near.end.y+30:continue
			var side:int=item[1]
			var p:=Vector2(roundf(c.District.river(y))+side*86,y)
			if c.streets.margin(p)<28:continue
			G.tree(c,p,84+posmod(y,15),5,season)
			G.flowers(c,p+Vector2(-25*side,9),7,season)
			G.flowers(c,p+Vector2(-21*side,30),3,season)
	for strip in BORDERS:
		var p:=Vector2(strip[0],strip[1])
		if not near.has_point(p):continue
		for j in 3:
			var at:=p+Vector2(26*(j-1),3*int(j==1))
			if c.streets.margin(at)>25:G.flowers(c,at,strip[j+2],season)
	for detail in DETAILS:
		var home:Array=c.District.VILLAS[detail[0]]
		var p:=Vector2(home[1]+detail[1],home[2]+detail[2])
		if not view.grow(56).has_point(p) or c.streets.margin(p)<37:continue
		match detail[3]:
			0:_patch(c,p,season)
			1:_wood(c,p,season)
			2:_rack(c,p,season)

static func _box(c,p:Vector2,x:int,y:int,w:int,h:int,ink:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),ink)

static func _patch(c,p:Vector2,s:int)->void:
	# Tilled ground between weathered sleepers, sprouting then flowering.
	var snow:=s==3
	_box(c,p,-38,-31,76,32,Color("583d32"))
	_box(c,p,-37,-30,74,28,Color("99613a"))
	for j in 3:
		var y:=-26+9*j
		_box(c,p,-35,y,70,6,Color("be8654"))
		_box(c,p,-34,y,68,2,Color("d9a570"))
		if snow:
			_box(c,p,-35,y-2,70,6,SNOW)
			continue
		for i in 6:
			var x:=-29+i*11+j%2
			_box(c,p,x-4,y+2,9,3,Color("744831"))
			_box(c,p,x-2,y-2,5,6,Color("385534"))
			for a in [-1,1]:
				var h:=4 if s==0 else 7
				_box(c,p,x+a*3-2,y+2-h,5,h,Color("3d632d"))
				_box(c,p,x+a*3-1,y+2-h,3,h-1,Color("78a039" if s!=2 else "a8af42"))
				_box(c,p,x+a*3-1,y+2-h,3,2,Color("c6d873"))
			if s==1 and (j+i)%3!=0:
				_box(c,p,x-2,y-6,4,3,Color("fff1f6"))
				_box(c,p,x-1,y-6,1,2,Color("edb244"))
			if s==2:
				_box(c,p,x-3,y+1,5,4,Color("ffd296"))
				_box(c,p,x+1,y+2,4,3,Color("c98e54"))
	_box(c,p,-38,-3,76,2,SNOW if snow else CANE)
	for x in [-38,35]:
		_box(c,p,x,-33,3,34,INK)
		_box(c,p,x,-33,2,33,SNOW if snow else CANE)

static func _wood(c,p:Vector2,s:int)->void:
	c._ellipse_shadow(p,43,9)
	for y in 3:
		for x in (5-y):
			var a:=-16+y*3+x*7
			var b:=-4-y*6
			_box(c,p,a-3,b-5,11,7,INK)
			_box(c,p,a-2,b-5,9,4,Color("845035"))
			c.draw_circle(p+Vector2(a,b),4,INK)
			c.draw_circle(p+Vector2(a,b),3,Color("d29455"))
			_box(c,p,a-2,b-2,4,1,Color("ffdd9a"))
			_box(c,p,a,b-1,2,2,Color("a16439"))
	for x in [-22,18]:
		_box(c,p,x,-22,3,23,INK)
		_box(c,p,x,-21,2,21,CANE)
	_box(c,p,-23,-24,46,4,INK)
	_box(c,p,-22,-24,45,2,SNOW if s==3 else Color("ce8351"))

static func _rack(c,p:Vector2,s:int)->void:
	# Drying rack at the fishing and weaving households.
	c._ellipse_shadow(p,52,8)
	for x in [-23,20]:
		_box(c,p,x,-33,4,34,INK)
		_box(c,p,x+1,-32,2,32,CANE)
	_box(c,p,-25,-31,50,4,INK)
	_box(c,p,-24,-31,48,2,SNOW if s==3 else CANE)
	for j in 8:
		var x:=-18+5*j
		var y:=-12+posmod(7*j+roundi(sin(c._clock*1.5+j*0.17)),5)
		_box(c,p,x,-28,1,6,Color("725444"))
		_box(c,p,x,-24,3,y+24,Color("945433"))
		_box(c,p,x,-23,2,y+22,Color("f2c182"))
		_box(c,p,x-1,y,4,2,Color("79452e"))
