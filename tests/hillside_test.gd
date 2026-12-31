extends SceneTree

const Farm = preload("res://scripts/game_state.gd")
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
	root.add_child(area)
	var action := InputEventKey.new()
	action.physical_keycode = KEY_E
	action.pressed = true
	for gate in Region.GATES.backmountain:
		check(Region.HILLSIDE.distance_to(gate[1])>Region.REACH*2,"no exit overlap")
	check(Region.HILLSIDE.distance_to(Region.NPC.backmountain[1])>Region.REACH*2,"no dialogue overlap")
	for season in range(4):
		var farm := Farm.new()
		farm.day = season * Farm.DAYS_PER_SEASON + 1
		var good: String = ["springbell","honeybean","shiitake","wood"][season]
		var art: Array = Region.HILLSIDE_ART[good]
		check(Art.texture(art[0])!=null and Art.source_box(art[0],art[1]).has_area(),"painted "+good)
		check(farm.hillside_id()==good and farm.hillside_ready(),"new seasonal patch "+good)
		area.open_region(farm,"backmountain")
		check(not area.blocked(Region.HILLSIDE) and not area.hint().contains("채집"),"clear approach")
		area.move(Vector2(-8,-42))
		check(area.avatar.distance_to(Vector2(312,230))<0.1 and area.hint().contains(Farm.HILLSIDE_NAMES[good]),"nearby E hint "+good)
		var count := farm.item_count(good)
		var stamina: int = farm.vitals.stamina
		await process_frame
		area._input(action)
		check(not farm.hillside_ready() and area.hint().contains("채집한 자리"),"picked appearance "+good)
		check(farm.item_count(good)==count+1 and farm.vitals.stamina==stamina-Farm.FORAGE_STAMINA_COST,"one timed gather "+good)
		var picked := farm.snapshot()
		area._input(action)
		check(farm.snapshot()==picked,"no double gather "+good)
		await process_frame
		var loaded := Farm.new()
		check(loaded.restore(picked) and not loaded.hillside_ready(),"same-day reload "+good)
		loaded.sleep_until_morning()
		check(loaded.hillside_ready() and not loaded.snapshot().has("hillside_picked"),"next morning reset "+good)
	var tired := Farm.new()
	tired.vitals.stamina = 0
	area.open_region(tired,"backmountain")
	area.avatar = Region.HILLSIDE
	var before := tired.snapshot()
	area._input(action)
	check(tired.snapshot()==before and tired.hillside_ready(),"no lost patch when exhausted")
	area.queue_free()
	await process_frame
	Art.clear_cache()
	print("HILLSIDE ", "PASS" if failures==0 else "FAIL")
	quit(int(failures>0))
