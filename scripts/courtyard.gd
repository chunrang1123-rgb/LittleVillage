extends RefCounted
## South-facing mountain home. Boundary art, pathfinding and the gate share a footprint.
const Art = preload("res://scripts/minhwa_art.gd")
const YARD := Rect2(168,119,408,230)
# Older scenarios use the original yard. The larger farm stops short of
# the wild western plots and reserves a walkable path along the pond.
const BASE_YARD := Rect2(152,98,456,251)
const GATE := Vector2(372,349)
const GATE_HALF := 24.0
const FIXTURES := [
	Rect2(208,226,45,17),Rect2(268,194,40,15),
	Rect2(197,305,55,13), Rect2(208,167,20,13), Rect2(527,171,18,14)
]
const TREES := [
	Vector2(124,137), Vector2(74,214),Vector2(137,315),Vector2(608,220),
	Vector2(615,332),Vector2(666,141),Vector2(283,93),Vector2(441,81)
]
const OBJECTS := [
	[5,230,243,58,55], [4,288,209,52,40], [6,225,318,67,44],
	[9,218,180,124,116], [9,536,185,120,114],
	[14,480,202,74,46]
]

static func bounds(frontier: bool) -> Rect2:
	return BASE_YARD if frontier else YARD

# The last two sections face the road and sort in front of people in the yard.
static func rails(yard: Rect2) -> Array[Rect2]:
	var left := yard.position.x-5
	var right := yard.end.x+5
	var top := yard.position.y-3
	var bottom := yard.end.y+4
	return [
		Rect2(left,top,right-left,9),
		Rect2(left,top,11,bottom-top), Rect2(right-11,top,11,bottom-top),
		Rect2(left,bottom-10,GATE.x-GATE_HALF-left,10),
		Rect2(GATE.x+GATE_HALF,bottom-10,right-GATE.x-GATE_HALF,10)
	]

static func add_solids(obstacles: Array[Rect2], frontier:=false) -> void:
	obstacles.append_array(rails(bounds(frontier)))
	obstacles.append_array(FIXTURES)
	if not frontier:
		for p in TREES: obstacles.append(Rect2(p-Vector2(9,8),Vector2(18,13)))

# Shorter boards at the chicken run use the same timber and spacing as the
# perimeter. Both orientations follow the actual collision rectangles.
static func fence(c, segment: Rect2, winter: bool) -> void:
	var tall := minf(segment.size.x,segment.size.y)>5
	var height := 22 if tall else 14
	var tint := Color("#dce7f1") if winter else Color.WHITE
	if segment.size.x>segment.size.y:
		var n := maxi(1,roundi(segment.size.x/(62 if tall else 44)))
		var width := segment.size.x/n
		for i in n:
			var foot := Vector2(segment.position.x+width*(i+0.5),segment.end.y)
			c._shadow(foot,width+5,7,0.13)
			if width<30:
				# The short runs beside the coop door need only three pickets.
				var board := Art.world_source_box("courtyard",1)
				board.size.x *= 0.43
				if board.has_area():
					var box := Rect2(foot-Vector2(width*0.5+1,height),Vector2(width+2,height))
					c.draw_texture_rect_region(Art.world_texture("courtyard"),box,board,tint)
			else:
				_pic(c,1,foot,width+2,height,tint,false)
			if winter: c._r(foot.x-width*0.5,foot.y-height+2,width,2,"#eef6fc")
		return
	var x := roundi(segment.get_center().x)
	var top := roundi(segment.position.y)
	var n := maxi(1,roundi(segment.size.y/(26 if tall else 17)))
	c._r(x-4,top,10,segment.size.y,"#49311c32")
	c._r(x-2,top-height+7,4,segment.size.y+height-8,"#643e25")
	c._r(x-1,top-height+7,2,segment.size.y+height-9,"#b37a43")
	c._r(x-1,top-height+7,1,segment.size.y+height-9,"#d89f5d")
	for i in range(n+1):
		var y := roundi(top+segment.size.y*i/n)-1
		var post := 16 if tall else 10
		c._r(x-4,y-height,8,post,"#56381e")
		c._r(x-3,y-height+1,6,post-2,"#915228")
		c._r(x-3,y-height+2,2,post-4,"#be8044")
		c._r(x-3,y-height,6,3,"#f5fcff" if winter else "#dda461")
		c._r(x-1,y-height+6,2,2,"#583725")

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
	var yard := bounds(c.state.frontier)
	var fence_line := rails(yard)
	var swept := yard.grow(-3)
	c._surface(1,swept,soil,126.0)
	c._ground_wash(Vector2(366,255),Vector2(188,92),5,Color("#fff8df"),0.91)
	c._ground_wash(Vector2(289,254),Vector2(108,87),5,Color("#ffecd1"),0.67)
	c._ground_wash(Vector2(485,270),Vector2(78,80),4,Color("#b5c981"),0.94)
	for p in [Vector2(209,163),Vector2(267,161),Vector2(487,157),Vector2(533,164),Vector2(218,302),Vector2(523,315)]:
		c._ground_wash(p,Vector2(47,35),0,Color("#cfddac"),0.97)
	if winter:
		c.draw_rect(swept,Color(0.9,0.94,1.0,0.65))
	for i in range(7):
		var y := 217+20*i
		var x := 372+(-3 if i%2==1 else 3)
		c._shadow(Vector2(x,y),28,7,0.12)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-3),Vector2(x-11,y-9),Vector2(x+8,y-10),Vector2(x+15,y-6),Vector2(x+12,y+1),Vector2(x-10,y+2)]),Color("#938576" if not winter else "#758394"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(x-15,y-4),Vector2(x-11,y-10),Vector2(x+8,y-11),Vector2(x+15,y-7),Vector2(x+11,y-2),Vector2(x-10,y)]),Color(["#cebfa5","#d9cbb7","#cabbac"][i%3] if not winter else "#c2cfda"))
		c._r(x-9,y-9,9,1,"#eee5d5")
		c._r(x+4,y-6,4,1,"#b5ac9e")
	for i in 3:
		fence(c,fence_line[i],winter)
	# Small patches of groundcover leave the routes between work areas open.
	for p in [Vector2(183,279),Vector2(265,136),Vector2(559,220),Vector2(547,320)]:
		_green(c,int(p.x),int(p.y),27,winter)
	if c.state.snowman_stage>0:
		Art.sprite(c,"snow_friends",7+c.state.snowman_stage,Rect2(387,219,43,55))

static func queue_entities(items:Array[Dictionary],sparse:=false) -> void:
	for i in range(OBJECTS.size()):
		if sparse and i in [3,4]:continue
		items.append({"y":OBJECTS[i][2],"yard":i,"player":false})
	if not sparse:
		for i in range(TREES.size()):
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
		var fence_line := rails(bounds(c.state.frontier))
		for j in [3,4]:
			fence(c,fence_line[j],winter)
		var crossing := Rect2(GATE-Vector2(46,51),Vector2(92,58))
		c._shadow(GATE,90,9)
		var tint := Color("#dee6ed") if winter else Color.WHITE
		if crossing.has_point(c.player):
			tint.a=0.38
		elif c.state.frontier and not c.state.companion.kind.is_empty() and crossing.has_point(c.pet_at):
			tint.a=0.52
		_pic(c,2,GATE+Vector2(0,7),93,56,tint,false)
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
