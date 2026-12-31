extends SceneTree

const Farm = preload("res://scripts/game_state.gd")
const Shore = preload("res://scripts/shore_life.gd")
const Region = preload("res://scripts/region_map.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func run() -> void:
	var area := Region.new()
	var farm := Farm.new()
	root.add_child(area)
	area.open_region(farm,"village")
	area.avatar = Region.GATES.village[1][1]
	area.interact()
	check(area.id=="coast","village gate reaches coast")
	for x in range(45,436):
		check(not area.blocked(Vector2(x,180)),"open shore lane")
	for obstacle in [Shore.HOUSE,Shore.SHED,Shore.RACK,Shore.NET]:
		check(area.blocked(obstacle.get_center()),"solid harbour fixtures")
	area.move(Vector2(150,0))
	area.move(Vector2(0,75))
	check(area.hint().contains("영수"),"fisher accessible from lane")
	var heard := []
	for sample in [[1,360],[1,670],[1,720],[1,1100],[2,700],[4,650],[85,730]]:
		farm.day = sample[0]
		farm.minute_of_day = sample[1]
		var before := farm.snapshot()
		area.interact()
		check(area.message.begins_with(Shore.GREETING) and area.message not in heard,"lines follow weather and hour")
		heard.append(area.message)
		await process_frame
		check(farm.snapshot()==before,"harbour is purely ambient")
	area.move(Vector2(0,-60))
	check(area.message.is_empty() and not area.hint().contains("영수"),"line clears on departure")
	area.move(Vector2(0,60))
	farm.minute_of_day = 1139
	area.interact()
	check(area.message.begins_with(Shore.GREETING),"still working before closing")
	farm.minute_of_day = 1140
	area._process(0.1)
	check(area.message.is_empty() and not area.hint().contains("영수"),"fisher goes home at seven")
	check(Shore.line(15,"Wind").is_empty()," no midnight work")
	await process_frame
	area.avatar = Region.GATES.coast[0][1]
	area.interact()
	check(area.id=="village","walk back to village")
	area.queue_free()
	await process_frame
	Art.clear_cache()
	print("SHORE LIFE ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
