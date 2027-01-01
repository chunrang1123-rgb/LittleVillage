extends RefCounted
## 시장 동쪽 입구에서 이어지는 구도심 상가와 통학로.
const IDS:=["burger","sport","bakery","cutlet","chicken","middle","high","study","piano"]
const NAMES:=["산들리아","나래킥","별빛바게트","미로돈가스","들깨치킨","솔빛중학교","솔내고등학교","탄탄보습학원","여울피아노"]
const DOORS:=[Vector2(1084,686),Vector2(1226,678),Vector2(1363,692),Vector2(1510,681),Vector2(1656,688),Vector2(2218,1206),Vector2(2465,1196),Vector2(1900,1316),Vector2(2210,1389)]
const LEFT:=[1025,1204,1317,1460,1604,2129,2345,1832,2147]
const WIDTH:=[117,96,112,122,111,194,180,139,122]

static func footprint(i:int)->Rect2:
	return Rect2(LEFT[i]-3,DOORS[i].y-49,WIDTH[i]+6,35)

static func blocked(p:Vector2)->bool:
	if p.y<625 or p.y>1380 or p.x<1015 or p.x>2530:return false
	for i in DOORS.size():
		if footprint(i).has_point(p):
			return true
	return false

static func near(p:Vector2)->int:
	for i in DOORS.size():
		if p.distance_squared_to(DOORS[i])<=784.0 and not blocked(p):
			return i
	return -1

const Facades=preload("res://scripts/shopping_facades.gd")
const Garden=preload("res://scripts/korean_garden.gd")
const SHOP_AREA:=Rect2(876,499,984,260)
const SCHOOL_AREA:=Rect2(1728,872,986,750)
const ANGLES:=[-.038,.055,-.018,.038,-.046,.043,-.052,-.038,.058]

static func draw(c,canvas:Rect2)->void:
	var stores:=SHOP_AREA.intersects(canvas)
	var schools:=SCHOOL_AREA.intersects(canvas)
	if not stores and not schools:return
	var f:=Facades.new()
	f.c=c
	var season:int=c._farm._season_index()
	var map_camera:bool="view" in c and "_zoom" in c and c.has_method("scene_transform")
	if stores:_highstreet(f,season)
	if schools:_campus(f,season)
	for i in [5,6,7,8,0,1,2,3,4]:
		if canvas.intersects(footprint(i).grow(152)):
			# Each plot follows the walking lane rather than a single shared vanishing point.
			if map_camera:
				var k:float=ANGLES[i]
				var z:float=c._zoom
				var pos:Vector2=c.PLAY.position-c.view.position*z
				pos.y-=k*DOORS[i].x*z
				c.draw_set_transform_matrix(Transform2D(Vector2(z,k*z),Vector2(0,z),pos))
			if "avatar" in c and behind(i,c.avatar):
				f.p=Vector2.ZERO
				_cutaway(f,i)
			else:
				f.building(i,NAMES[i],LEFT[i],WIDTH[i],DOORS[i])
	if map_camera:
		c.scene_transform(c.PLAY.position-c.view.position)

static func _path(f:Facades,points:Array,width:int)->void:
	for k in 3:
		for j in range(1,points.size()):
			var p:Vector2=points[j-1]
			var q:Vector2=points[j]
			var color:String=["8c765e","f3d99e","d7b780"][k]
			var thick:=width+4-k*2
			f.l(p.x,p.y,q.x,q.y,color,thick)
			f.dot(q.x,q.y,thick*.5,color)

static func _pave(f:Facades,x:int,y:int,w:int,h:int)->void:
	f.r(x-3,y-3,w+6,h+6,"907967")
	f.r(x-2,y-2,w+4,h+3,"f0d4a1")
	f.r(x,y,w,h,"d3b89a")
	for row in range(0,h,8):
		f.r(x,y+row,w,1,"ba9c84")
		for j in range((row/8%2)*8,w-16,16):
			f.r(x+j,y+row,1,7,"c1a285")
			if posmod(j*13+row*17,9)<3:
				f.r(x+j+1,y+row+1,15,6,"ddc5a2" if j%3 else "cfa488")
	f.r(x,y+h-12,w,5,"a88869")
	f.r(x,y+h-11,w,3,"ffce58")
	for j in range(0,w-4,5):f.r(x+j,y+h-11,1,3,"c79347")

static func _highstreet(f:Facades,s:int)->void:
	var c=f.c
	_path(f,[Vector2(917,686),Vector2(982,706),Vector2(1020,705)],27)
	_path(f,[Vector2(1720,706),Vector2(1772,698)],24)
	_path(f,[Vector2(1170,543),Vector2(1170,712)],30)
	_path(f,[Vector2(1594,513),Vector2(1594,707)],25)
	_path(f,[Vector2(953,605),Vector2(1404,609),Vector2(1602,606),Vector2(1776,608)],31)
	_pave(f,1005,628,743,112)
	_path(f,[Vector2(1741,692),Vector2(1772,628)],24)
	# Stepping stones, damp patches and a narrow runnel at the ends of the lane.
	for j in 12:
		var sx:=1171 if j%2 else 1594
		var sy:=552+int(j/2)*13
		f.r(sx-9+j%5,sy,15,6,"ad8761")
		f.r(sx-8+j%5,sy,13,4,"efd6ae")
	for x in [1019,1288,1553,1672]:
		f.panel(x,721,11,6,"63605c")
		for j in 3:f.r(x+1+3*j,722,1,4,"d2c8ad")
	# Painted rail and festival bulbs over the passage leading to the old market.
	_path(f,[Vector2(1772,640),Vector2(1772,552),Vector2(1694,516)],27)
	for x in [1734,1810]:
		f.panel(x-3,577,6,49,"14645c")
		f.panel(x-6,618,12,8,"776f67")
	f.panel(1727,563,91,19,"903e32")
	f.r(1724,559,97,4,"25554d")
	f.r(1728,556,89,3,"5c8685")
	f.label("중앙시장",1730,577,84,12,"ffe2a4")
	for j in 11:
		var y:=583+int(6*sin(j*PI/10))
		f.r(1735+j*7,y,7,1,"493632")
		f.dot(1738+j*7,y+3,2,["f27947","ffce56","7de7cf"][posmod(j+int(c._clock*1.4),3)])
	# A fabric shop's outdoor rack, fruit stall and tiny bowl for alley cats.
	f.panel(1153,648,35,26,"875134")
	for j in 6:
		f.r(1156+j*5,650,4,22-j%3,["bd4946","ffe7ac","264c72","91c19d","f69f56","eee6cb"][j])
		f.r(1156+j*5,651,1,19,"ffdc93")
	f.panel(1151,644,39,5,"a75235")
	_cart(f,1437,684)
	f.r(1299,675,9,3,"704531")
	f.r(1298,674,11,2,"f85d3c")
	f.r(1300,674,7,1,"74c3d1")
	_cat(f)
	# Coils of cloth and enamel tubs flank the covered lane.
	_cart(f,1741,606)
	for x in [1162,1173,1184]:
		f.r(x,675,7,5,"643d2d")
		f.r(x-1,674,9,2,"b66739")
		f.r(x+1,672,5,2,"f2d185")
	for j in 4:
		f.panel(1673+j*12,677,10,6,"8a4d31")
		f.r(1674+j*12,676,8,3,"ffe2a1" if j%2 else "f59750")
	# Half-round awning over a small handcart by the first lamp.
	for x in [991,1001]:
		f.r(x,674,3,9,"644236")
	f.panel(984,672,28,5,"864525")
	f.r(996,644,2,29,"6a3c28")
	for j in 9:
		var half:=9+j
		f.r(997-half,642+j,half*2,1,"b8422d")
		f.r(994-j*.5,642+j,6+j,1,"e8783a")
	f.r(979,651,36,2,"ffe297")
	# The market is pedestrian first. Small planters and an oil-paper parasol.
	for x in [1048,1189,1404,1617,1695]:
		f.panel(x,732,27,6,"92553e")
		for j in 2:Garden.flowers(c,Vector2(x+6+j*13,734),posmod(x+j,7),s)
	_seat(f,1107,733)
	_seat(f,1504,735)
	_lamp(f,1014,664)
	_lamp(f,1588,694)
	Garden.tree(c,Vector2(980,676),73,4,s)
	Garden.tree(c,Vector2(1163,733),45,0,s)
	Garden.tree(c,Vector2(1330,739),46,1,s)
	Garden.tree(c,Vector2(1732,737),48,0,s)
	Garden.tree(c,Vector2(1757,733),41,6,s)

static func _seat(f:Facades,x:int,y:int)->void:
	for dx in [0,26]:f.r(x+dx,y-11,3,11,"514442")
	for dy in [5,10,14]:
		f.panel(x-1,y-dy,31,3,"c87543")

static func _lamp(f:Facades,x:int,y:int)->void:
	f.r(x-2,y-40,4,40,"364449")
	f.r(x-4,y-4,8,5,"465657")
	f.panel(x-5,y-47,10,10,"ffdf83")
	f.r(x-7,y-50,14,3,"313841")
	if f.c._farm.minute_of_day>=1100:f.dot(x,y-42,12,Color("ffd75e44"))

static func _cart(f:Facades,x:int,y:int)->void:
	for dx in [-8,8]:
		f.dot(x+dx,y,4,"332834")
		f.r(x+dx-1,y-36,2,32,"875233")
	f.panel(x-11,y-13,23,11,"c8924a")
	for j in 4:
		for k in 2:
			f.dot(x-7+j*5,y-13-k*4,3,"e34323" if j<2 else "ffd659")
			f.r(x-8+j*5,y-15-k*4,2,1,"fffa82")
	f.panel(x-13,y-38,28,7,"276855")
	for j in 5:
		f.r(x-12+5*j,y-38,5,10,"f0d8a9" if j%2 else "297359")

static func _campus(f:Facades,s:int)->void:
	var c=f.c
	_sport(f,s)
	_path(f,[Vector2(2280,1415),Vector2(2311,1492),Vector2(2407,1531),Vector2(2605,1531)],22)
	_path(f,[Vector2(2500,1230),Vector2(2576,1229),Vector2(2677,1145)],22)
	_path(f,[Vector2(1754,1322),Vector2(1879,1322)],18)
	# A low-speed side street with a red school zone and two marked crossings.
	f.r(2022,1000,102,557,"b8a993")
	for y in range(1000,1557,17):f.r(2022,y,102,1,"817a6e")
	f.r(2038,1000,70,557,"f6dec0")
	f.r(2041,1000,64,557,"525965")
	f.r(2041,1183,64,125,"9c5146")
	for x in [2044,2100]:
		f.r(x,997,2,562,"ead395")
	for y in range(1002,1550,25):
		f.r(2072,y,2,18,"ffd04b")
	for y in [1230,1414]:
		f.r(2041,y-19,64,38,"654b50" if y==1230 else "525965")
		for x in range(2045,2104,9):
			f.r(x,y-15,5,29,"fff1d0")
			f.r(x,y+15,5,1,"373842")
		f.r(2043,y+21,60,2,"eee2c9")
		f.r(2043,y-23,60,2,"eee2c9")
	# Bevel each intersection into the pre-existing roadbed.
	for x in range(2022,2125):
		var j:=x-2073
		var top:=961-int(j*.435)
		var bottom:=1584-int(j*.065)
		var inset:=absi(j)
		var tone:="525965" if inset<33 else "efdaba" if inset<36 else "b8a993"
		var recess:=12 if inset>=33 else 0
		f.r(x,top+recess,1,1000-top-recess,tone)
		f.r(x,1557,1,bottom-1557-recess,tone)
	for y in [995,1550]:
		for x in range(2045,2104,9):f.r(x,y-9,5,18,"eee5ca")
	f.dot(2073,1281,15,"fcf5ce")
	f.dot(2073,1281,13,"b42d27")
	f.dot(2073,1281,10,"fcf5ce")
	f.label("30",2060,1285,26,11,"5a3a39")
	_pave(f,2112,1146,441,112)
	_pave(f,1820,1283,215,64)
	_pave(f,2116,1356,195,80)
	_pave(f,2115,1259,196,99)
	_path(f,[Vector2(1922,1328),Vector2(1948,1409),Vector2(2032,1414)],18)
	_path(f,[Vector2(2294,1247),Vector2(2298,1400)],24)
	for x in [2132,2239,2336,2478]:
		for j in 7:
			f.r(x+j*9,1244,3,14,"465f60")
		for dy in [0,7]:
			f.r(x,1246+dy,57,2,"9e714c")
		for dx in [-3,54]:
			f.panel(x+dx,1240,6,18,"ba774a")
			f.r(x+dx-2,1239,10,3,"f4d6a1")
	for tree in [[1803,1295,81,0],[2002,1276,76,4],[2022,1372,57,0],[2145,1252,50,4],[2372,1257,62,0],[2538,1235,70,3],[2135,1416,57,1],[2289,1393,48,0]]:
		Garden.tree(c,Vector2(tree[0],tree[1]),tree[2],tree[3],s)
	for x in [2157,2175,2251,2277,2393,2519]:
		Garden.flowers(c,Vector2(x,1259),x%7,s)
	_lamp(f,2117,1220)
	_lamp(f,2019,1337)
	_seat(f,2421,1254)
	# The restable town bench already sits beside this school's main door.
	_path(f,[Vector2(1948,1409),Vector2(1930,1434)],18)
	# Parked bicycles, including a small pink one by the music school.
	for b in [[2190,1209],[2160,1208],[2340,1200],[2179,1394],[1855,1322]]:
		var x:int=b[0]
		var y:int=b[1]
		for dx in [-9,9]:
			f.dot(x+dx,y-5,6,"353637")
			f.dot(x+dx,y-5,4,"d9d4b0")
			f.l(x+dx,y-5,x+dx*.5,y-13,"884331" if y<1300 else "ce4871",2)
		f.r(x-9,y-6,12,2,"7b5d44")
		f.l(x,y-5,x+6,y-16,"485158",2)
		f.r(x+4,y-17,6,2,"30404b")
		f.r(x-8,y-14,6,2,"2c2725")

static func _cat(f:Facades)->void:
	# Miro's shop cats have their own rhythm. Ears tilt, then the cat laps water.
	var t:float=f.c._clock
	var head:=2 if sin(t*.75)>.3 else 0
	var tip:=roundi(2*sin(t*2.3))
	var fur:="c7713b"
	f.r(1283,682,17,2,Color("65463960"))
	f.r(1282,676,11,6,fur)
	f.r(1282,674,8,2,fur)
	f.r(1283,681,3,2,"ffeed4")
	f.r(1290,680,3,3,"ffeed4")
	f.r(1285,674,2,4,"884832")
	f.r(1289,675,1,3,"884832")
	f.r(1279,676,3,3,fur)
	f.r(1277,670+tip,3,8-tip,fur)
	f.r(1277,670+tip,3,3,"ffeed4")
	f.r(1290,672+head,8,7,fur)
	f.r(1290,669+head,2,4,"7e4634")
	f.r(1296,670+head,2,4,"7e4634")
	f.r(1294,676+head,5,3,"ffeed4")
	f.r(1295,674+head,2,2,"463035")
	f.r(1298,676+head,1,1,"793737")

static func _sport(f:Facades,s:int)->void:
	# Open, unblocked mini football pitch behind the school.
	_path(f,[Vector2(2120,1023),Vector2(2160,1023),Vector2(2190,1007)],18)
	_path(f,[Vector2(2400,998),Vector2(2544,994),Vector2(2569,1198)],16)
	f.panel(2182,951,247,82,"ad6842")
	for j in 3:
		f.c.draw_rect(Rect2(2184+3*j,953+2*j,243-6*j,78-4*j),Color("f0bb89"),false,1)
	for j in 10:
		f.r(2196+22*j,962,22,61,"5e985b" if j%2 else "6b9f54")
	f.c.draw_rect(Rect2(2200,965,212,55),Color("fff2cb"),false,1)
	f.c.draw_arc(Vector2(2306,992),13,0,TAU,24,Color("fff2cb"),1.4)
	f.r(2305,965,2,55,"fff2cb")
	for x in [2200,2411]:
		var side:=1 if x==2200 else -1
		f.c.draw_rect(Rect2(x if side==1 else x-28,974,28,36),Color("fff2cb"),false,1)
		f.r(x-2,975,4,23,"fff3da")
		f.r(x-8 if side==1 else x,975,8,2,"ffeed4")
		f.r(x-8 if side==1 else x,996,8,2,"ffeed4")
		for j in range(978,996,3):f.r(x-8 if side==1 else x,j,8,1,"ede6bb")
	for x in [2186,2210,2390,2416]:
		f.panel(x-2,930,4,22,"4f5f69")
		f.panel(x-6,927,12,6,"f4dec1")
		f.r(x-5,930,10,2,"7d8c8a" if f.c._farm.minute_of_day<1080 else "fff251")
	f.dot(2375,989,4,"343849")
	f.dot(2374,988,3.3,"fff5de")
	f.r(2373,987,2,2,"343849")
	for spec in [[2155,1014,58,3],[2458,971,66,0],[2502,964,69,4],[2561,1098,73,0]]:
		Garden.tree(f.c,Vector2(spec[0],spec[1]),spec[2],spec[3],s)

static func behind(i:int,p:Vector2)->bool:
	var entry:Vector2=DOORS[i]
	return p.x>=LEFT[i]-18 and p.x<=LEFT[i]+WIDTH[i]+18 and p.y<entry.y-48 and p.y>entry.y-Facades.HEIGHT[i]-57

static func _cutaway(f:Facades,i:int)->void:
	# Keep the rear alley and the actual footprint legible from the hidden side.
	var x:int=LEFT[i]
	var y:=int(DOORS[i].y)-17
	var w:int=WIDTH[i]
	var door:=int(DOORS[i].x)
	f.panel(x,y-31,w,31,"836957")
	f.r(x+3,y-28,w-6,24,"b89576")
	for j in range(6,w-5,9):f.r(x+j,y-28,1,23,"a17a56")
	f.panel(x-2,y-33,w+4,5,"dbb991")
	f.r(x+3,y-27,w-6,7,"897469")
	f.panel(x,y-17,w,16,Facades.FASCIA[i])
	f.label(NAMES[i],x,y-5,w,11,"fff3c9")
	f.r(door-12,y,24,3,"f3dbaa")

static func _glow(c,p:Vector2,radius:float,a:float)->void:
	for k in 5:
		c.draw_circle(p,radius*(1.0-k*.18),Color(1,.63,.21,a*(.04+k*.019)))

static func lights(c,canvas:Rect2,darkness:float)->void:
	if darkness<=.025:return
	if not SHOP_AREA.intersects(canvas) and not SCHOOL_AREA.intersects(canvas):return
	var f:=Facades.new()
	f.c=c
	var flicker:float=.96+.04*sin(c._clock*2.5)
	var strength:float=darkness*flicker
	for post in [Vector2(1014,622),Vector2(1588,652),Vector2(2117,1178),Vector2(2019,1295)]:
		_glow(c,post,37,strength)
		_glow(c,post+Vector2(0,43),36,strength*.61)
		f.r(post.x-4,post.y-4,8,8,Color(1,.96,.55,darkness))
	for i in DOORS.size():
		var door:Vector2=DOORS[i]
		if not canvas.grow(150).has_point(door) or behind(i,c.avatar):continue
		if not Facades.SideStreet.open(c._farm,i):continue
		_glow(c,door-Vector2(0,11),43,strength*(.46 if c.avatar.distance_squared_to(door)<576 else 1.0))
		var k:float=ANGLES[i]
		var z:float=c._zoom
		var pos:Vector2=c.PLAY.position-c.view.position*z
		pos.y-=k*door.x*z
		c.draw_set_transform_matrix(Transform2D(Vector2(z,k*z),Vector2(0,z),pos))
		var x:int=LEFT[i]
		var w:int=WIDTH[i]
		var y:=int(door.y)-17
		f.r(door.x-9,y-24,18,18,Color(1,.78,.32,strength*.28))
		if i not in [5,6]:
			var tint:=Color(1,.87,.44,strength*.68)
			f.r(x,y-55,w,2,tint)
			f.r(x,y-36,w,1,tint)
			f.r(x+4,y-25,w-8,13,Color(1,.62,.22,strength*.12))
			f.label(NAMES[i],x+24,y-39,w-29,14 if i==7 else 13,"fff8d4")
			_glow(c,Vector2(x+13,y-45),23,strength*.86)
			for j in range(6,w-6,8):
				f.dot(x+j,y-35,1.25,tint)
		c.scene_transform(c.PLAY.position-c.view.position)
