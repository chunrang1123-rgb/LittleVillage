extends RefCounted
## South-facing mountain home. Boundary art, pathfinding and the gate share a footprint.
const Art = preload("res://scripts/minhwa_art.gd")
const YARD := Rect2(168,119,408,230)
const GATE := Vector2(372,349)
const BARRIERS := [
	Rect2(163,116,418,9), Rect2(163,116,11,237), Rect2(570,116,11,237),
	Rect2(163,343,185,10),Rect2(396,343,185,10),
	Rect2(208,226,45,17),Rect2(268,194,40,15),
	Rect2(197,305,55,13), Rect2(208,167,20,13), Rect2(527,171,18,14)
]
const TREES := [
	Vector2(124,137), Vector2(74,214),Vector2(137,315),Vector2(608,220),
	Vector2(615,332),Vector2(666,141),Vector2(283,93),Vector2(441,81)
]
const OBJECTS := [
	[5,230,243,65,61], [4,288,209,52,40], [6,225,318,67,44],
	[9,218,180,124,116], [9,536,185,120,114],
	[14,480,202,74,46]
]

static func add_solids(obstacles: Array[Rect2]) -> void:
	for b in BARRIERS: obstacles.append(b)
	for p in TREES: obstacles.append(Rect2(p-Vector2(9,8),Vector2(18,13)))

static func _pic(c, i: int, p: Vector2, w: float, h: float, shade := Color.WHITE, fit := true) -> void:
	Art.sprite(c,"courtyard",i,Rect2(p-Vector2(w*0.5,h),Vector2(w,h)),shade,fit)

static func _green(c,x:int,y:int,w:int,winter:bool) -> void:
	if winter:
		c._shadow(Vector2(x,y),w,6,0.12)
		c.draw_set_transform(Vector2(x,y-2),0,Vector2(1,0.21))
		c.draw_circle(Vector2.ZERO,w*0.46,Color("#e7f4fb"))
		c.draw_set_transform(Vector2.ZERO)
	else:
		_pic(c,13,Vector2(x,y),w,w*0.75)

static func ground(c) -> void:
	var winter: bool = c.state.season_name()=="Winter"
	var soil := Color("#ffeacd") if not winter else Color("#c9ced1")
	# A swept earthen yard has grassy margins and pale gravel worn into the centre.
	c._surface(1,Rect2(174,123,396,221),soil,126.0)
	c._ground_wash(Vector2(366,255),Vector2(188,92),5,Color("#fff8df"),0.91)
	c._ground_wash(Vector2(289,254),Vector2(108,87),5,Color("#ffecd1"),0.67)
	c._ground_wash(Vector2(485,270),Vector2(78,80),4,Color("#b5c981"),0.94)
	for p in [Vector2(209,163),Vector2(267,161),Vector2(487,157),Vector2(533,164),Vector2(218,302),Vector2(523,315)]:
		c._ground_wash(p,Vector2(47,35),0,Color("#cfddac"),0.97)
	if winter:
		c.draw_rect(Rect2(174,123,396,221),Color(0.9,0.94,1.0,0.65))
	for i in range(7):
		var y := 217+20*i
		var x := 372+(-3 if i%2==1 else 3)
		c._shadow(Vector2(x,y),28,7,0.12)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-3),Vector2(x-11,y-9),Vector2(x+8,y-10),Vector2(x+15,y-6),Vector2(x+12,y+1),Vector2(x-10,y+2)]),Color("#938576" if not winter else "#758394"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-4),Vector2(x-11,y-10),Vector2(x+8,y-11),Vector2(x+15,y-7),Vector2(x+11,y-2),Vector2(x-10,y)]),Color(["#cebfa5","#d9cbb7","#cabbac"][i%3] if not winter else "#c2cfda"))
		c._r(x-9,y-9,9,1,"#eee5d5")
		c._r(x+4,y-6,4,1,"#b5ac9e")
	for i in range(11):
		var x := 186+i*37
		c._shadow(Vector2(x,125),50,11,0.12)
	for i in range(6):
		_pic(c,0,Vector2(202.0+68*i,128),71,30,Color("#d6e6ef") if winter else Color.WHITE,false)
	for x in [168,576]:
		for i in range(6):
			var y := 153.0+i*38.0
			c._shadow(Vector2(x+2,y),23,11,0.09)
			_pic(c,3,Vector2(x,y),18,44,Color("#dfebfa") if winter else Color.WHITE,false)
		for j in range(5):
			_green(c,x+(-10 if x>370 else 10),144+j*47,23+j%3*4,winter)
	for x in [187,265,310,426,472,554]:
		_green(c,x,143,39,winter)
	_green(c,302,324,42,winter)
	_green(c,550,238,28,winter)
	if c.state.snowman_stage>0:
		Art.sprite(c,"snow_friends",7+c.state.snowman_stage,Rect2(387,219,43,55))

static func queue_entities(items:Array[Dictionary],sparse:=false) -> void:
	for i in range(OBJECTS.size()):
		if sparse and i in [3,4]:continue
		items.append({"y":OBJECTS[i][2],"yard":i,"player":false})
	for i in range(TREES.size()):
		if sparse and not i in [3,7]:continue
		items.append({"y":TREES[i].y,"grove":i,"player":false})
	items.append({"y":GATE.y,"yard":-1,"player":false})

static func prop(c, item:Dictionary) -> void:
	var season: String = c.state.season_name()
	var winter := season=="Winter"
	var idx: int = ["Spring","Summer","Autumn","Winter"].find(season)
	if item.has("grove"):
		var x: int = item.grove
		var p: Vector2 = TREES[x]
		var tree := 8 if x%3!=1 and not winter else 9+idx
		c._shadow(p,90,15)
		var tint := Color("#f7f9f3")
		if c.player.distance_to(p+Vector2(0,-38))<45 and c.player.y<p.y: tint.a = 0.53
		_pic(c,tree,p,112+(x%3)*17,125,tint)
		return
	var i: int = item.yard
	if i<0:
		for side in [-1,1]:
			for j in range(3):
				var x: int = 372+side*(67+j*54)
				c._shadow(Vector2(x,351),58,9,0.16)
				_pic(c,0 if j==2 else 1,Vector2(x,353),59,26 if j==2 else 24,Color("#c9def1") if winter else Color.WHITE,false)
				if winter: c._r(x-28,328,56,3,"#eef6fc")
			_green(c,372+side*136,359,44,winter)
			_green(c,372+side*198,357,32,winter)
		var inside: bool = absf(c.player.x-GATE.x)<49 and c.player.y>GATE.y-61 and c.player.y<GATE.y+7
		c._shadow(GATE,99,9)
		var tint := Color("#dee6ed") if winter else Color.WHITE
		if inside: tint.a=0.38
		_pic(c,2,GATE+Vector2(0,7),112,69,tint,false)
		return
	var data: Array = OBJECTS[i]
	var sprite: int = data[0]
	var p := Vector2(data[1],data[2])
	if sprite==14 and c.state.home_level==3: return
	if sprite==14 and season=="Autumn": sprite=7
	if sprite==14 and (winter or c.state.weather_name()=="Rain"): return
	if sprite==9: sprite+=idx
	c._shadow(p,data[3]*0.8,11)
	var tint := Color("#e2eefa") if winter else Color.WHITE
	if c.player.y<p.y and c.player.distance_to(p-Vector2(0,28))<39: tint.a=0.56
	_pic(c,sprite,p,data[3],data[4],tint)
	if sprite==5: _green(c,200,249,34,winter)
