extends RefCounted
## South-facing mountain home. Boundary art, pathfinding and the gate share a footprint.
const GardenArt=preload("res://scripts/garden_art.gd")
const Upgrades=preload("res://scripts/upgrade_yard.gd")

static func vent(c,id:String)->void:
	Upgrades.vent(c,id)

const Art = preload("res://scripts/minhwa_art.gd")
const YARD := Rect2(168,34,408,315)
# Older scenarios use the original yard. The larger farm stops short of
# the wild western plots and reserves a walkable path along the pond.
const BASE_YARD := Rect2(-170,-69,780,440)
const ORCHARD := [Vector2(164,149),Vector2(239,154)]
const GATE := Vector2(372,371)
const LEGACY_GATE := Vector2(372,349)
const GATE_HALF := 24.0
const FIXTURES := [
	Rect2(208,226,45,17),Rect2(268,194,40,15),
	Rect2(197,305,55,13), Rect2(208,167,20,13), Rect2(527,171,18,14)
]
# Props and their solid footprints are kept away from planting lanes.
const LOT_IDS:=["well","porch","log","shed"]

static func fixture(c,i:int)->Vector2:
	return c._site(LOT_IDS[i])-Vector2(0,4 if i==0 else 0)

const HOME_OBJECTS := [
	[5,230,243,58,55], [4,510,136,52,40], [6,-82,167,67,44],
	[14,531,201,74,46]
]
const HOME_FIXTURES := [
	Rect2(208,226,45,17), Rect2(490,121,40,15), Rect2(-110,154,55,13)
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

static func gate(frontier: bool) -> Vector2:
	return GATE if frontier else LEGACY_GATE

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

static func add_solids(obstacles: Array[Rect2], frontier:=false,world=null) -> void:
	obstacles.append_array(rails(bounds(frontier)))
	if frontier and world!=null:
		for i in HOME_FIXTURES.size():
			var r:Rect2=HOME_FIXTURES[i]
			r.position+=fixture(world,i)-Vector2(HOME_OBJECTS[i][1],HOME_OBJECTS[i][2])
			obstacles.append(r)
		for i in 2:obstacles.append(Rect2(world._site("tree"+str(i))-Vector2(10,13),Vector2(20,13)))
	elif frontier:
		obstacles.append_array(HOME_FIXTURES)
		for tree in ORCHARD: obstacles.append(Rect2(tree-Vector2(10,13),Vector2(20,13)))
	else:
		obstacles.append_array(FIXTURES)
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

# Keep the main yard swept and leave turf in the expansion plots. Overlap
# small, feathered patches of the path texture to soften bends in the trail.
static func _trail(c, points:PackedVector2Array, winter:bool) -> void:
	var tint := Color("#c1c9d0") if winter else Color("#fff4da")
	for i in range(1,points.size()):
		var a := points[i-1]
		var b := points[i]
		var n := ceili(a.distance_to(b)/20.0)
		for j in n:
			var at := a.lerp(b,float(j)/n)
			c._ground_wash(at,Vector2(40,29),1,tint,0.52 if winter else 0.91)

static func _farm_ground(c, winter:bool) -> void:
	var soil := Color("#bec7ce") if winter else Color("#ffefd4")
	var opacity := 0.57 if winter else 0.98
	# The porch, pump and vegetable beds share an open, well-trodden court.
	var home:Vector2=c._site("home")
	for center in [home-Vector2(17,17),home+Vector2(-62,69),c._site("plot0")-Vector2(11,30),Vector2(383,288)]:
		c._ground_wash(center,Vector2(157,103),1,soil,opacity)
	c._ground_wash(Vector2(364,227),Vector2(148,115),5,soil,opacity)
	c._ground_wash(c._site("plot3")-Vector2(14,23),Vector2(111,86),4,soil,opacity)
	c._ground_wash(c._site("porch")+Vector2(13,15),Vector2(77,68),1,soil,opacity)
	c._ground_wash(c._site("well")-Vector2(1,5),Vector2(89,58),5,soil,opacity)
	c._ground_wash(c._site("compost")-Vector2(0,5),Vector2(77,65),4,soil,opacity)
	if c._yard_coop("coop"):
		c._ground_wash(c._site("coop")-Vector2(0,16),Vector2(78,81),1,soil,opacity)
	# The long path skirts the southern edge of the open planting area.
	_trail(c,PackedVector2Array([Vector2(363,302),Vector2(273,316),Vector2(155,337),Vector2(61,339),Vector2(-28,330),Vector2(-85,324),c._site("coop")+Vector2(0,15) if c._yard_coop("coop") else Vector2(-85,301)]),winter)
	_trail(c,PackedVector2Array([Vector2(-40,330),Vector2(-19,281),Vector2(-26,215),Vector2(-52,156),Vector2(-46,105),c._site("compost")+Vector2(9,37),c._site("compost")+Vector2(0,4)]),winter)
	_trail(c,PackedVector2Array([home+Vector2(0,5),Vector2(372,371)]),winter)
	_trail(c,PackedVector2Array([Vector2(294,256),c._site("well")+Vector2(6,20),c._site("tree0")+Vector2(24,16)]),winter)
	if not winter:
		for i in 2:
			c._ground_wash(c._site("tree"+str(i)),Vector2(75,45),7,Color("#c9ddba"),0.84)
	# Small clusters of hollyhocks and daisies beside posts, away from crops.
	for p in [Vector2(-143,78),Vector2(-128,82),Vector2(-152,337),Vector2(129,154),Vector2(425,-41),Vector2(579,179),Vector2(568,321),Vector2(281,353)]:
		_green(c,int(p.x),int(p.y),29,winter)

static func _legacy_ground(c, winter:bool) -> void:
	var soil := Color("#ffeacd") if not winter else Color("#c9ced1")
	var swept := YARD.grow(-3)
	c._surface(1,swept,soil,126.0)
	c._ground_wash(Vector2(366,255),Vector2(188,92),5,Color("#fff8df"),0.91)
	c._ground_wash(Vector2(289,254),Vector2(108,87),5,Color("#ffecd1"),0.67)
	c._ground_wash(Vector2(485,270),Vector2(78,80),4,Color("#b5c981"),0.94)
	for p in [Vector2(209,163),Vector2(267,161),Vector2(487,157),Vector2(533,164),Vector2(218,302),Vector2(523,315)]:
		c._ground_wash(p,Vector2(47,35),0,Color("#cfddac"),0.97)
	if winter:
		c.draw_rect(swept,Color(0.9,0.94,1.0,0.65))
	for p in [Vector2(183,279),Vector2(265,136),Vector2(559,220),Vector2(547,320)]:
		_green(c,int(p.x),int(p.y),27,winter)

static func ground(c) -> void:
	var winter: bool = c.state.season_name()=="Winter"
	var yard := bounds(c.state.frontier)
	var fence_line := rails(yard)
	if c.state.frontier:
		_farm_ground(c,winter)
	else:
		_legacy_ground(c,winter)
	# Stone slabs lead directly to the opening, even after a house upgrade.
	var gap := (yard.end.y-180.0)/3.0
	var tint := Color("#d3e3f0") if winter else Color.WHITE
	if c.state.frontier:GardenArt.ground(c)
	for i in 3:
		if c.state.frontier and (c.state.garden.visible_level(0)>0 or c.state.site_plan.placed.has("home")):break
		var slab := Rect2(GATE.x-19,161+gap*i,38,gap-7)
		Art.sprite(c,"courtyard",15,slab,tint,false,i==1)
	for i in 3:
		fence(c,fence_line[i],winter)
	if c.state.snowman_stage>0:
		Art.sprite(c,"snow_friends",7+c.state.snowman_stage,Rect2(387,219,43,55))

static func queue_entities(items:Array[Dictionary],sparse:=false,world=null) -> void:
	var objects := HOME_OBJECTS if sparse else OBJECTS
	for i in range(objects.size()):
		items.append({"y":fixture(world,i).y if sparse and world!=null else objects[i][2],"yard":i,"player":false})
	if not sparse:
		for i in range(TREES.size()):
			items.append({"y":TREES[i].y,"grove":i,"player":false})
	if sparse:items.append({"y":world._site("bench").y if world!=null else GardenArt.Garden.BENCH.y,"yard":-2,"player":false})
	items.append({"y":gate(sparse).y,"yard":-1,"player":false})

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
	if i==-2:
		GardenArt.bench(c)
		return
	if i<0:
		var fence_line := rails(bounds(c.state.frontier))
		for j in [3,4]:
			fence(c,fence_line[j],winter)
		var entry := gate(c.state.frontier)
		var crossing := Rect2(entry-Vector2(46,51),Vector2(92,58))
		c._shadow(entry,90,9)
		var tint := Color("#dee6ed") if winter else Color.WHITE
		if crossing.has_point(c.player):
			tint.a=0.38
		elif c.state.frontier and not c.state.companion.kind.is_empty() and crossing.has_point(c.pet_at):
			tint.a=0.52
		_pic(c,2,entry+Vector2(0,7),93,56,tint,false)
		if c.state.frontier:GardenArt.gate(c)
		return
	var data: Array = HOME_OBJECTS[i] if c.state.frontier else OBJECTS[i]
	var sprite: int = data[0]
	var p := fixture(c,i) if c.state.frontier else Vector2(data[1],data[2])
	if c.state.frontier and sprite==4 and Upgrades.store(c,p,winter):return
	if sprite==14 and c.state.home_level==3 and not c.state.site_plan.placed.has("shed"): return
	if sprite==14 and season=="Autumn": sprite=7
	if sprite==14 and (winter or c.state.weather_name()=="Rain") and not c.state.site_plan.placed.has("shed"): return
	if sprite==9: sprite+=idx
	c._shadow(p,data[3]*0.8,11)
	var tint := Color("#e2eefa") if winter else Color.WHITE
	if c.player.y<p.y and c.player.distance_to(p-Vector2(0,28))<39: tint.a=0.56
	_pic(c,sprite,p,data[3],data[4],tint)
	if sprite==5:
		if c.state.frontier:Upgrades.tank(c,p,winter)
		_green(c,int(p.x)-30,int(p.y)+6,34,winter)
