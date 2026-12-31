extends SceneTree
const Trail := preload("res://scripts/trail_walk.gd")
const Farm := preload("res://scripts/game_state.gd")
const Region := preload("res://scripts/region_map.gd")
var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		if failures < 20:
			printerr("FAIL: ",detail)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var area := Region.new()
	root.add_child(area)
	var farm := Farm.new()
	var trail := farm.trail
	var legacy := farm.snapshot()
	check(trail.empty() and not legacy.has("trail") and trail.restore({},1), "empty on old saves")
	for id in ["backmountain","range"]:
		area.open_region(farm,id)
		area.set_process(false)
		check_paths(id)
		var fresh := Trail.new()
		for i in Trail.STOPS[id].size():
			var stop: Array = Trail.STOPS[id][i]
			area.avatar = stop[0]
			check(not Trail.blocked(id,area.avatar), "clear foraging stop")
			check(trail.near(area) == i, "reached stop")
			if stop[1] == "root": continue
			if stop[3] > 0:
				farm.minute_of_day = int(stop[3])*60%1440
				var state := farm.snapshot()
				var saved := trail.snapshot()
				check(not trail.harvest(area).contains("+1") and farm.snapshot() == state and trail.snapshot() == saved, "closing hour exclusive")
			farm.minute_of_day = int(stop[2])*60
			var item := trail._supply(area,i)
			var old := farm.item_count(item)
			var cost := farm.forage_cost()
			farm.vitals.stamina = cost-1
			check(not trail.harvest(area).contains("+1") and farm.item_count(item) == old,"insufficient energy")
			farm.vitals.refill()
			check(trail.hint(area).contains(Trail._label(item)), "name in prompt")
			check(trail.harvest(area).contains("+1") and farm.item_count(item) == old+1 and farm.vitals.stamina == farm.vitals.max_stamina-cost, "one crop or mineral for energy")
			check(not trail.harvest(area).contains("+1") and farm.item_count(item) == old+1, "same-day lock")
		check(fresh.restore(JSON.parse_string(JSON.stringify(trail.snapshot())),farm.day) and fresh.snapshot() == trail.snapshot(), "JSON round trip")
		check(not fresh.harvest(area).contains("+1"), "lock retained on load")
	check(farm.career.xp("forest") == 2 and farm.career.xp("mine") == 1 and farm.career.daily_left(farm.day) == 0,"forest and mine share the training cap")
	var clean := trail.snapshot()
	for invalid in [null,[],{"creek":[1,0,0,0]},{"range":[0,0,0,0,0,0,0,0]},{"range":[1,0,0]},{"range":[1,0,false,0,0,0,0,0]},{"range":[1,0,0,0,0,0,0,1]},{"backmountain":[2,0,0,0,0,0]},{"backmountain":[1.5,0,0,0,0,0]}]:
		check(not trail.restore(invalid,1) and trail.snapshot()==clean, "invalid claim rejected atomically")
	area.open_region(farm,"backmountain")
	area.avatar = Trail.STOPS.backmountain[0][0]
	farm.sleep_until_morning()
	farm.add_item("wild_chive",farm.MAX_ITEM_COUNT-farm.item_count("wild_chive"))
	var before := farm.snapshot()
	check(not trail.harvest(area).contains("+1") and farm.snapshot() == before and clean == trail.snapshot(), "full bag leaves node and stamina unchanged")
	farm.remove_item("wild_chive",1)
	check(trail.harvest(area).contains("+1"), "next morning harvest after making room")
	for day in [29,57,85]:
		farm.day = day
		check(trail.hint(area).contains(Trail.Food.ITEMS[Trail.Food.BASIC[farm._season_index()]][0]),"seasonal supply")
	area.open_region(farm,"range")
	area.avatar = Trail.STOPS.range[4][0]
	for day in [113,141,169,197]:
		farm.day = day
		var item: String = Trail.Food.RARE[farm._season_index()]
		check(trail.hint(area).contains(Trail.Food.ITEMS[item][0]), "deep wood supply")
		check(Trail.Food.ITEMS[item][1] > Trail.Food.ITEMS[Trail.Food.BASIC[farm._season_index()]][1], "deep wood premium")
	for day in [225,253,281,309]:
		farm.day = day
		area.avatar = Trail.SHRINE
		check(trail.harvest(area).contains("17일"),"shrine gives an exact clue")
		area.avatar = Trail.MOSS
		var root_data: Array = Trail.ROOTS[farm._season_index()]
		var previous := farm.item_count(root_data[0])
		farm.minute_of_day = root_data[3]*60
		check(not trail.harvest(area).contains("+1"),"no rare root on ordinary day")
		farm.day += 16
		farm.minute_of_day = root_data[4]*60
		check(not trail.harvest(area).contains("+1"),"rare event closes on time")
		farm.minute_of_day = root_data[3]*60
		check(trail.harvest(area).contains("+1") and farm.item_count(root_data[0]) == previous+1, "rare seasonal herb event")
		var reloaded := Farm.new()
		var saved := farm.snapshot()
		check(reloaded.restore(saved) and reloaded.snapshot() == saved, "full save with rare herb")
		check(not reloaded.trail.harvest(area).contains("+1"), "no second gift on reload")
	area.avatar = Vector2(320,285)
	check(trail.near(area) == -1 and trail.hint(area).is_empty(), "no gathering at gate")
	check(farm.restore(legacy) and farm.trail.empty() and farm.snapshot()==legacy,"old saves retained")
	area.queue_free()
	await process_frame
	if failures == 0:
		print("TRAIL WALK PASS: both mountain routes, 13 gathering places, rare herbs, opening hours, season, capacity, daily lock and save/load.")
	quit(int(failures>0))

func check_paths(id: String) -> void:
	for road in Trail.ROUTES[id]:
		for i in range(1,road.size()-2,2):
			var a := Vector2(road[i],road[i+1])
			var b := Vector2(road[i+2],road[i+3])
			var steps := ceili(a.distance_to(b))
			for j in range(steps+1):
				var p := a.lerp(b,float(j)/steps)
				if Trail.blocked(id,p):
					check(false,"blocked trail %s %s" % [id,p])
					break
	# Both main routes remain connected to the original north/south approach.
	for x in range(320,616):
		check(not Trail.blocked(id,Vector2(x,184)), "eastern opening")
	if id == "backmountain":
		check(Trail.blocked(id,Vector2(827,335)), "stream blocks midbank")
		for y in Trail.STREAM_CROSSINGS:
			check(not Trail.blocked(id,Vector2(827,y)), "bridge crossing")
