extends SceneTree
## End-to-end farm geometry. Probe the same feet and microsteps used when
## walking, running, or riding. No test-only walls are added to the scene.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
const YARD := Rect2(168,34,408,315)
const PREVIOUS_FARM := Rect2(152,98,456,251)
const ENTRY := Vector2(372,242)
const WELL := Vector2(230,242)
const ROAD := Vector2(372,393)
var checks := 0
var failures := 0
var w

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)

func run() -> void:
	w = Scene.instantiate()
	w.options_path = "user://qa_courtyard_options.cfg"
	w.manual_path = "user://qa_courtyard_manual.json"
	w.night_path = "user://qa_courtyard_morning.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	check(w.Courtyard.YARD == YARD, "courtyard outline")
	check(w.START_POSITION == ENTRY and w.player == ENTRY and not w._is_blocked(ENTRY), "start on open ground inside the yard")
	check(YARD.has_point(w.SLEEP) and YARD.has_point(w.HOUSE.get_center()), "house and doorstep inside")
	for p in w.PLOTS:
		check(YARD.has_point(p), "bed belongs to home plot %s" % p)
	for p in [w.COW,w.FEED,w.BARN_STATION,w.SEEDS,w.SELL,w.MINE_GATE,w.COMPOST]+w.FOREST_PLOTS:
		check(not YARD.has_point(p), "service outside walls %s" % p)
	check(not YARD.intersects(w.BARN), "cattle building outside walls")
	check(w._is_blocked(WELL), "well has a solid footprint")
	var toward_well: Vector2 = w._move_with_collision(Vector2(317,WELL.y),Vector2.LEFT*139)
	check(toward_well.x > WELL.x and toward_well.x < 300 and not w._is_blocked(toward_well),"cannot cross the well at riding speed")
	_check_walls()
	_check_passage()
	_check_services()
	_check_reach_across_wall()
	# Use the largest building footprints, not just the first-day layout.
	w.state.home_level = 3
	w.state.add_item("wood",80)
	for id in w.HOUSE_TARGETS:
		if not w.state.housing_built(id): w.state.housing_build(id)
		w.state.housing_upgrade(id)
		check(w.state.housing_level(id)==2, "expanded "+id)
	_check_passage()
	_check_services()
	_check_new_farm()
	w.queue_free()
	await process_frame
	w = null
	Art.clear_cache()
	print("COURTYARD ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func _check_new_farm() -> void:
	w.state = w.GameState.new()
	w.state.start_farm()
	w._refresh_land()
	var yard: Rect2 = w.Courtyard.BASE_YARD
	var ratio := yard.get_area()/PREVIOUS_FARM.get_area()
	check(yard.encloses(PREVIOUS_FARM) and ratio>2.95 and ratio<3.05,"protected area is about three times the previous farm")
	check(yard.grow(-90).encloses(w.HOUSE),"full-size farmhouse has an open buffer to the fence")
	check(w.Courtyard.gate(true)==Vector2(w.SLEEP.x,yard.end.y),"front gate lines up with the doorstep")
	check(w.PLOTS.size()==4 and w.state.fields.trees.size()==2,"starter vegetable patch and two fruit trees")
	check(yard.encloses(w._housing_body("coop")) and yard.encloses(w._housing_yard("coop")),"small coop and its run are inside")
	# Approach either edge of the south opening at walking or riding speed.
	var door: Vector2 = w.GameState.FarmBuildings.COURT
	var gate: Vector2 = w.Courtyard.gate(true)
	check(door.distance_to(Vector2(yard.position.x,yard.end.y))<125,"coop occupies the southwest corner")
	var compost: Vector2 = w._ranch_marker(10)
	check(yard.has_point(compost) and compost.distance_to(yard.position)<130,"compost occupies the northwest corner")
	var at := Vector2(gate.x,333)
	for waypoint in [Vector2(-21,333),Vector2(-21,70),Vector2(compost.x,70),compost]:
		at = w._move_with_collision(at,waypoint-at)
		check(at.distance_to(waypoint)<0.01,"walk from gate to compost via %s"%waypoint)
	check(w._target_at(at)==10,"compost usable from the northwestern work area")
	for y in [327,333,340]:
		var corner := Vector2(door.x,y)
		var start := Vector2(gate.x,y)
		var turn: Vector2 = w._move_with_collision(start,corner-start)
		check(turn.distance_to(corner)<0.01,"open lane between the pen and courtyard %d"%y)
		var end: Vector2 = w._move_with_collision(turn,door-corner)
		check(end.is_equal_approx(door) and w._target_at(end)==12,"enter chicken run %d"%y)
		var back: Vector2 = w._move_with_collision(end,corner-door)
		check(w._move_with_collision(back,start-corner).distance_to(start)<0.01,"leave chicken run %d"%y)
	var marks: Array[Dictionary] = []
	w.Courtyard.queue_entities(marks,true)
	check(marks.any(func(item): return item.yard==-1 and item.y==gate.y),"south gate queued at actual crossing")
	check(marks.all(func(item): return not item.has("grove")),"no decorative grove around home")
	for p in w.GameState.FieldPlan.GREEN:
		check(not yard.grow(75).has_point(p),"no outer trees crowd the home")
	for i in w.PLOTS.size():
		var p: Vector2 = w.PLOTS[i]
		check(yard.has_point(p) and not w._is_blocked(p) and w._target_at(p)==i,"reachable starter bed %d"%i)
	for i in w.state.fields.trees.size():
		var p: Vector2 = w.state.fields.trees[i].at
		var approach := p+Vector2(0,15)
		check(yard.grow(-50).has_point(p) and w._is_blocked(p),"protected fruit tree with solid trunk %d"%i)
		check(not w._is_blocked(approach) and w._target_at(approach)==41+i,"fruit harvest from open ground %d"%i)
	var walk := Vector2(632,392)
	check(w._move_with_collision(walk,Vector2.UP*196).is_equal_approx(walk+Vector2.UP*196),"passage between fence and pond")
	check(w._target_at(Vector2(230,257))==39,"draw water inside the yard")
	check(w._target_at(w.SEEDS)!=4 and w._target_at(w.SELL)!=5,"village trade only")
	# New spawn points usually sit beyond arm's reach. Put one piece of
	# firewood just outside to make this a real line-of-reach check.
	var timber := Vector2(yard.position.x-18,190)
	var target:int = 51+w.state.fields.wild.size()
	w.state.fields.wild.append(timber)
	var inside := timber+Vector2(32,0)
	var outside := timber+Vector2(-32,0)
	check(inside.distance_to(timber)<w.REACH and not w._is_blocked(inside) and not w._is_blocked(outside),"both sides of test tree accessible")
	check(w._target_at(inside)!=target and w._target_at(outside)==target,"must leave the yard before cutting wood")
	w.state.fields.wild.pop_back()
	_check_walls(yard)
	_check_passage()
	# Verify the north stone after it becomes interactive.
	w.state.day = 113
	_check_reach_across_wall(yard)

func _check_passage() -> void:
	var gate: Vector2 = w.Courtyard.gate(w.state.frontier)
	var outside: Vector2 = w._move_with_collision(ENTRY,ROAD-ENTRY)
	var inside: Vector2 = w._move_with_collision(outside,ENTRY-ROAD)
	check(outside.is_equal_approx(ROAD) and inside.is_equal_approx(ENTRY),"straight path to the road and back through the gate")
	for dx in [-14,14]:
		var start := gate + Vector2(dx,-28)
		var end: Vector2 = w._move_with_collision(start,Vector2.DOWN*66)
		check(end.is_equal_approx(start + Vector2.DOWN*66),"walkable gate lane %d" % dx)
	w.player = w._move_with_collision(inside,w.SLEEP-inside)
	check(w.player.is_equal_approx(w.SLEEP) and w._target()==19, "walk to the kitchen")
	w._open_book(8)
	check(w.book.visible and w.book._kitchen_allowed and w.book._page==8,"kitchen usable on doorstep")
	w._close_book()
	w.player = ROAD
	w._open_book(8)
	check(not w.book._kitchen_allowed, "cooking unavailable outside")
	w._close_book()

func _check_walls(yard:=YARD) -> void:
	# Each sample starts inside the yard, then tries to pass through an edge
	# with a displacement much larger than a single wall or a pair of feet.
	for normal in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var checked := 0
		var leaks: Array[Vector2] = []
		var horizontal: bool = normal.y != 0.0
		var span := int(yard.size.x if horizontal else yard.size.y)
		for k in range(2,span-1,3):
			var edge := yard.position + (Vector2(k,0) if horizontal else Vector2(0,k))
			if normal==Vector2.RIGHT: edge.x=yard.end.x
			if normal==Vector2.DOWN:
				edge.y=yard.end.y
				if absf(edge.x-w.Courtyard.gate(w.state.frontier).x) < 24: continue
			var start: Vector2 = edge - normal*27
			if w._is_blocked(start): continue
			checked += 1
			var end: Vector2 = w._move_with_collision(start,normal*68)
			if not yard.has_point(end): leaks.append(edge)
		check(checked>8, "enough open approaches to wall %s" % normal)
		check(leaks.is_empty(),"wall %s blocks crossing, gaps %s" % [normal,leaks.slice(0,3)])

func _check_services() -> void:
	for i in range(w.TARGET_POINTS.size()):
		var p: Vector2 = w.TARGET_POINTS[i]
		# Older animal IDs deliberately share the main building entrance.
		var expected: int = w.TARGET_POINTS.find(p)
		check(not w._is_blocked(p) and w._target_at(p)==expected,"usable target %d at %s" % [i,p])
	for id in w.EXITS:
		check(not w._is_blocked(w.EXITS[id]),"region gate "+id)
	check(w._targets_accessible(),"all unique stations reachable from inside the yard")

func _through_gate(a: Vector2, b: Vector2) -> bool:
	if a.y==b.y: return false
	var gate: Vector2 = w.Courtyard.gate(w.state.frontier)
	var q := (gate.y-a.y)/(b.y-a.y)
	return q>=0.0 and q<=1.0 and absf(lerpf(a.x,b.x,q)-gate.x)<24.0

func _check_reach_across_wall(yard:=YARD) -> void:
	# For every station near a courtyard wall, exhaust the integer positions
	# on the opposite side within the interaction radius. A clear line through
	# the gate is allowed. A reachable ordinary work action through a fence is not.
	var r := int(ceil(w.REACH))
	for i in range(w.TARGET_POINTS.size()):
		var p: Vector2 = w._ranch_marker(i)
		if not yard.grow(r).has_point(p) or yard.grow(-r).has_point(p): continue
		if w._target_at(p)!=i: continue
		var leak := Vector2.INF
		for x in range(int(p.x)-r,int(p.x)+r+1):
			for y in range(int(p.y)-r,int(p.y)+r+1):
				var at := Vector2(x,y)
				if at.distance_to(p)>=w.REACH or yard.has_point(p)==yard.has_point(at): continue
				if _through_gate(at,p) or w._is_blocked(at) or w._target_at(at)!=i: continue
				leak = at
				break
			if leak.is_finite(): break
		check(not leak.is_finite(),"no reach across courtyard wall to station %d at %s from %s" % [i,p,leak])
