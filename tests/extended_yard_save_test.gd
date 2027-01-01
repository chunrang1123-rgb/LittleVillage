extends SceneTree
## Signed west/north world coordinates belong only to the expanded homestead.
const Farm = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
const Night = preload("res://scripts/night_save.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)

func _initialize() -> void:
	var farm := Farm.new()
	farm.start_farm()
	farm.companion.adopt("dog")
	var legacy := Farm.new()
	var path := "user://yard_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var automatic := path.replace("yard_", "yard_night_")
	var fixture := path.replace("yard_", "yard_input_")
	var restored := Farm.new()
	var home := Vector2(372,223)
	check(Store.save_game(legacy,home,path).is_empty(), "legacy generation")
	for at in [Vector2(-265,-164), Vector2(1460,640), home, Vector2(-92,25), Vector2(515,-115), Vector2(-82.5,-12.75)]:
		check(Store.save_game(farm,at,path).is_empty(), "save frontier %s" % at)
		var result := Store.load_game(restored,path)
		check(result.ok and result.position == at and restored.snapshot() == farm.snapshot(), "manual round trip %s" % at)
	var previous := FileAccess.get_file_as_bytes(path)
	var before := restored.snapshot()
	for state in [farm,legacy]:
		var invalid := [Vector2(-265.25,0), Vector2(0,-164.25), Vector2(1460.25,0), Vector2(0,640.25)] if state.frontier else [Vector2(-1,40),Vector2(12,-1)]
		for at in invalid:
			check(not Store.save_game(state,at,path).is_empty() and FileAccess.get_file_as_bytes(path) == previous, "invalid write preserves slot %s" % at)
			var stream := FileAccess.open(fixture,FileAccess.WRITE)
			stream.store_string(JSON.stringify({"version":Store.FORMAT_VERSION,"position":{"x":at.x,"y":at.y},"state":state.snapshot()}))
			stream.close()
			check(not Store.load_game(restored,fixture).ok and restored.snapshot() == before, "bad read leaves current farm intact %s" % at)
	check(Store.save_game(legacy,home,path).is_empty(), "legacy write after frontier")
	check(Store.load_game(restored,path).position == home and not restored.frontier, "legacy position preserved")
	farm.sleep_until_morning()
	var at := Vector2(-85,286)
	check(Night.save_game(farm,at,automatic).is_empty(), "automatic write")
	check(Night.inspect_slot(automatic).position == at and Night.load_game(restored,automatic).position == at and restored.snapshot() == farm.snapshot(), "automatic preview and load")
	check(not Night.save_game(legacy,at,automatic).is_empty() and Night.inspect_slot(automatic).position == at, "invalid night preserves last checkpoint")
	for save_path in [path,automatic,fixture]:
		for suffix in ["",".tmp",".bak",".rollback"]:
			if FileAccess.file_exists(save_path+suffix):
				check(DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path+suffix)) == OK, "clean test save")
	if failures == 0:
		print("EXPANDED YARD SAVE PASS: signed frontier, bounds, legacy, manual and night generations")
	quit(0 if failures == 0 else 1)
