extends SceneTree

const Region = preload("res://scripts/region_map.gd")
const Farm = preload("res://scripts/game_state.gd")
var area := Region.new()
var state := Farm.new()
var errors: Array[String] = []
var leaves: Array[String] = []
var mines := 0
var requested: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		errors.append(label)

func reached(point: Vector2) -> bool:
	# Same walkable domain via 6-pixel breadth-first search from the entrance.
	var start := Vector2i(area.avatar.round())
	var todo: Array[Vector2i] = [start]
	var seen := {start:true}
	var cursor := 0
	while cursor < todo.size():
		var there: Vector2i = todo[cursor]
		cursor += 1
		if Vector2(there).distance_to(point) <= Region.REACH:
			return true
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
			var p: Vector2i = there + direction*6
			if not seen.has(p) and not area.blocked(Vector2(p)):
				seen[p] = true
				todo.append(p)
	return false

func key(code: int, pressed := true) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	area._input(event)

func _run() -> void:
	root.add_child(area)
	area.returned.connect(func(source: String): leaves.append(source))
	area.mining_requested.connect(func(): mines += 1)
	area.fishing_requested.connect(func(location: String): requested.append(location))
	check(not area.open_region(state,"invalid"),"invalid region rejected")
	for id in Region.IDS:
		check(area.open_region(state,id),"open "+id)
		check(area.visible and not area.blocked(area.avatar),"safe entrance "+id)
		if Region.NPC.has(id):
			check(reached(Region.NPC[id][1]),"reachable NPC "+id)
		for exit in Region.GATES[id]:
			check(reached(exit[1]),"reachable "+id+" → "+exit[0])
			if exit[0]!="farm":
				var back := false
				for candidate in Region.GATES[exit[0]]:
					if candidate[0]==id: back = true
				check(back,"bidirectional "+id+" → "+exit[0])
		if Region.FISHING.has(id):
			check(reached(Region.FISHING[id]),"reachable fishing "+id)
		if id=="range":
			check(reached(Region.MINE),"reachable mine")
		if id=="village":
			for shop in Region.SHOPS:
				check(reached(shop[1]),"reachable shop "+shop[0])
		await process_frame
		area.close_region()
	check(leaves.is_empty(),"silent close")
	area.open_region(state,"village")
	area.avatar = Region.GATES.village[1][1]
	area.interact()
	check(area.id=="coast" and not area.blocked(area.avatar),"eastward coast transition")
	area.avatar = Vector2(45,180)
	area.interact()
	check(area.id=="village" and not area.blocked(area.avatar),"return village transition")
	area.avatar = Region.SHOPS[0][1]
	var before := state.snapshot()
	check(not area.purchase("seeds") and before == state.snapshot(),"no purchase before open")
	area.interact()
	var count := state.seeds
	var cash := state.coins
	check(area.purchase("seeds") and state.seeds==count+1 and state.coins==cash-100,"actual seed purchase")
	check(not area.purchase("feed"),"shop product restriction")
	var initial_crop := area._shop_seed
	area._cycle_seed(1)
	check(area._shop_seed!=initial_crop and state.CROPS[area._shop_seed].source=="shop", "seed variety choice")
	# Restore the original choice without affecting committed resources.
	area._cycle_seed(-1)
	check(area._shop_seed==initial_crop,"seed cycling reversible")
	area._shop = ""
	area.avatar = Region.SHOPS[1][1]
	area.interact()
	cash = state.coins
	var feed := state.item_count("feed")
	check(area.purchase("feed") and state.coins==cash-170 and state.item_count("feed")==feed+1,"actual feed purchase")
	area._shop=""
	area.avatar=Region.SHOPS[3][1]
	area.interact()
	check(area._shop.is_empty(),"closed day-one market")
	state.day = 5
	area.interact()
	check(area._shop=="market" and area.market_day(),"day-five market")
	state.coins=400
	count=state.item_count("rice_ball")
	check(area.purchase("food") and state.coins==300 and state.item_count("rice_ball")==count+1,"market food purchase")
	area.avatar=Vector2(80,180)
	before=state.snapshot()
	check(not area.purchase("food") and state.snapshot()==before,"remote purchase rejected")
	area._shop=""
	area.avatar=Vector2(45,180)
	area.interact()
	check(not area.visible and leaves==["village"],"returns exact farm gate")
	area.open_region(state,"creek")
	area.avatar = Vector2(420,105)
	var initial := area.avatar
	key(KEY_D)
	area._process(0.1)
	key(KEY_D,false)
	check(area.avatar.x > initial.x and area.facing==Vector2.RIGHT,"keyboard moves body right")
	var after_walk := area.avatar
	key(KEY_Z)
	key(KEY_D)
	area._process(0.1)
	key(KEY_D,false)
	check(area.avatar.x-after_walk.x > after_walk.x-initial.x, "Z switches actual speed")
	key(KEY_Z)
	key(KEY_D,false)
	state.guardians.choose("cheongryong",state.day)
	var pet_xp := state.guardians.xp("cheongryong")
	key(KEY_U)
	check(state.guardians.xp("cheongryong")>pet_xp,"region can care for active guardian")
	area.avatar=Region.FISHING.creek
	var casts := state.fishing.remaining(state.day)
	area.interact()
	check(requested==["creek"] and state.fishing.remaining(state.day)==casts,"shared fishing overlay requested without charge")
	area.suspended=true
	area.interact()
	var last := area.avatar
	area.move(Vector2(20,0))
	check(area.avatar==last and requested.size()==1,"suspension freezes region input")
	area.suspended=false
	state.rider.unlock()
	key(KEY_H)
	check(state.rider.mounted,"mounted in region")
	area.move(Vector2(-12,0))
	check(area.avatar.x<last.x and area.facing==Vector2.LEFT,"same rider moves and faces left in region")
	area.avatar=Vector2(250,185)
	area.move(Vector2(0,130))
	check(area.avatar.y<191.0 and not area.blocked(area.avatar),"creek impassable without bridge")
	area.avatar=Vector2(320,174)
	area.move(Vector2(0,74))
	check(area.avatar.y>234.0 and not area.blocked(area.avatar),"creek bridge reachable")
	area.avatar=Vector2(320,285)
	area.interact()
	check(area.id=="reservoir" and not area.blocked(area.avatar),"creek connects reservoir")
	area.open_region(state,"range")
	area.avatar=Region.MINE
	area.interact()
	check(not area.visible and mines==1,"mining request once")
	area.interact()
	check(mines==1,"no hidden duplicate mining")
	area.queue_free()
	await process_frame
	if errors.is_empty():
		print("REGION MAP PASS: all 9 areas, reachability, reciprocal transitions, shared fishing, 5-day market, shop transactions and collision")
	else:
		for e in errors:
			printerr("FAIL: ",e)
	quit(int(not errors.is_empty()))
