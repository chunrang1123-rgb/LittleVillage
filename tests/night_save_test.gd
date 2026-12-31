extends SceneTree
const GameState = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
const Night = preload("res://scripts/night_save.gd")
const HOME := Vector2(372, 223)
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)

func write_fixture(path: String, value: String) -> void:
	var stream := FileAccess.open(path, FileAccess.WRITE)
	check(stream != null, "create fixture")
	if stream:
		stream.store_string(value)
		stream.close()

func remove_file(path: String) -> void:
	if FileAccess.file_exists(path):
		check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK, "remove test slot")

func _initialize() -> void:
	var unique := "%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var path := "user://night_test_%s.json" % unique
	var manual := "user://night_manual_test_%s.json" % unique
	var state := GameState.new()
	var untouched := state.snapshot()
	check(not Night.exists(path) and not Night.inspect_slot(path).ok, "empty automatic slot")
	check(not Night.load_game(state,path).ok and state.snapshot() == untouched, "no automatic save cannot mutate")
	check(Night.DEFAULT_PATH != Store.DEFAULT_PATH, "manual and automatic saves have distinct paths")
	# Check alias protection without ever trying to overwrite a player's data.
	for unsafe in [Store.DEFAULT_PATH,Store.DEFAULT_PATH.to_upper().replace("USER://","user://"),Store.DEFAULT_PATH+".bak","user://./littlevillage_save_v1.json","user:///littlevillage_save_v1.json","user://../s.json","res://s.json","user://a.json.tmp","user://.json","user://abc\u005cfile.json"]:
		check(not Night._slot_allowed(unsafe), "invalid custom path " + unsafe)
	check(not Night.save_game(null,HOME,path).is_empty() and not Night.load_game(null,path).ok, "invalid session target")
	check(Store.save_game(state,HOME,manual).is_empty(), "manual file created")
	var manual_data := FileAccess.get_file_as_bytes(manual)
	state.perform_action(0)
	state.perform_action(0)
	state.sleep_until_morning()
	var first := state.snapshot()
	check(Night.save_game(state,HOME,path).is_empty(), "first night")
	var preview := Night.inspect_slot(path)
	check(preview.ok and not preview.recovered and preview.day == 2 and preview.minute_of_day == 360 and Night.exists(path), "nonmutating preview")
	check(first == state.snapshot(), "preview leaves farm untouched")
	state.tick(1182)
	state.rest_at_home()
	check(state.day == 3 and state.minute_of_day == 402, "forced sleep through a late rest")
	var second := state.snapshot()
	var shift := HOME + Vector2(1,0)
	check(Night.save_game(state,shift,path).is_empty(), "second night")
	check(FileAccess.file_exists(path + ".bak"), "prior checkpoint retained")
	var backup := FileAccess.get_file_as_bytes(path + ".bak")
	check(Night.save_game(state,shift,path).is_empty() and FileAccess.get_file_as_bytes(path + ".bak") == backup, "duplicate call preserves earlier night")
	var loaded := GameState.new()
	var result := Night.load_game(loaded,path)
	check(result.ok and not result.recovered and result.position == shift and loaded.snapshot() == second, "normal automatic load")
	check(not Night.save_game(state,Vector2(-1,4),path).is_empty() and Night.inspect_slot(path).day == 3, "bad position preserves primary")
	var temp_dir := ProjectSettings.globalize_path(path + ".tmp")
	check(DirAccess.make_dir_absolute(temp_dir) == OK, "block temporary write")
	state.sleep_until_morning()
	check(not Night.save_game(state,HOME,path).is_empty() and Night.inspect_slot(path).day == 3, "failed save keeps primary")
	check(DirAccess.remove_absolute(temp_dir) == OK, "clear blocked write")
	# Emulate a crash after staging the primary. Rollback outranks .bak.
	check(DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(path + ".rollback")) == OK, "crash fixture")
	result = Night.load_game(loaded,path)
	check(result.ok and result.recovered and loaded.snapshot() == second, "rollback preferred to older backup")
	write_fixture(path, "{")
	result = Night.load_game(loaded,path)
	check(result.ok and result.recovered and loaded.snapshot() == second, "broken primary falls back to rollback")
	check(not Store.load_game(loaded,path).ok, "manual save policy unchanged")
	write_fixture(path+".rollback", "[]")
	var invalid := first.duplicate(true)
	invalid.coins = -1
	write_fixture(path, JSON.stringify({"version":Store.FORMAT_VERSION,"state":invalid,"position":{"x":1,"y":1}}))
	result = Night.load_game(loaded,path)
	check(result.ok and result.recovered and result.position == HOME and loaded.snapshot() == first, "bad state + bad rollback use valid backup")
	check(FileAccess.get_file_as_bytes(path+".bak") == backup, "preview and recovery are read only")
	check(Night.save_game(state,HOME,path).is_empty() and Night.inspect_slot(path).day == 4, "new checkpoint after recovery")
	check(FileAccess.get_file_as_bytes(path+".bak") == backup, "corrupt data never rotated into good backup")
	write_fixture(path, JSON.stringify({"version": Store.FORMAT_VERSION + 1}))
	check(not Night.save_game(state,HOME,path).is_empty() and Night.inspect_slot(path).recovered, "newer primary protected")
	write_fixture(path+".bak", "[]")
	check(not Night.load_game(loaded,path).ok and not Night.exists(path) and loaded.snapshot() == first, "nothing valid, no mutation")
	remove_file(path)
	remove_file(path+".bak")
	write_fixture(path+".tmp", FileAccess.get_file_as_string(manual))
	check(not Night.exists(path), "uncommitted temporary files ignored")
	check(FileAccess.get_file_as_bytes(manual) == manual_data and not FileAccess.file_exists(manual+".bak"), "manual save unchanged")
	for slot in [manual,path]:
		for suffix in ["",".tmp",".rollback",".bak"]:
			remove_file(slot+suffix)
	if failures == 0:
		print("NIGHT SAVE PASS: independent checkpoints, duplicate wake, late rest, crash rotation, corruption recovery, version and manual slot protection")
	quit(1 if failures else 0)
