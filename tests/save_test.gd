extends SceneTree
## Run: godot --headless --path . --script res://tests/save_test.gd

const GameState := preload("res://scripts/game_state.gd")
const SaveStore := preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	var path := "user://save_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var state := GameState.new()
	var initial := state.snapshot()
	var position := Vector2(494.25, 358.5)
	_expect_failure_without_mutation(state, path, "missing file")
	_check(state.snapshot() == initial, "initial state changed")

	# Decimal crop timers and fractional clock state must survive JSON.
	state.perform_action(0)
	state.perform_action(0)
	state.tick(2.35)
	state.perform_action(1)
	var saved := state.snapshot()
	_check(SaveStore.save_game(state, position, path).is_empty(), "first save failed")
	state.tick(200.0)
	state.perform_action(0)
	state.perform_action(5)
	var result := SaveStore.load_game(state, path)
	_check(result.ok, "roundtrip load failed")
	_check(result.get("position") == position, "player position not restored")
	_check(state.snapshot() == saved, "inventory/crop/clock state not restored")

	# Second save keeps the first generation; a corrupt primary must fail
	# instead of silently restoring unrelated older state.
	state.tick(0.5)
	var second := state.snapshot()
	_check(SaveStore.save_game(state, Vector2(500, 400), path).is_empty(), "overwrite save failed")
	_check(FileAccess.file_exists(path + ".bak"), "previous generation missing")
	_expect_failure_without_mutation(state, path + ".missing", "missing independent slot")
	_check(not SaveStore.save_game(state, Vector2(-30, 200), path).is_empty(), "invalid position saved")
	_check(state.snapshot() == second, "invalid save request mutated state")
	# An interrupted write (temporary target is a directory) must never
	# affect a valid existing primary.
	_check(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(path + ".tmp")) == OK, "temp failure setup")
	_check(not SaveStore.save_game(state, position, path).is_empty(), "failed temp write accepted")
	_check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path + ".tmp")) == OK, "temp failure cleanup")
	result = SaveStore.load_game(state, path)
	_check(result.ok and state.snapshot() == second, "failed save damaged primary")

	var envelope := {"version": 1, "position": {"x": 1, "y": 2}, "state": saved.duplicate(true)}
	_write(path, "{\"version\":")
	_expect_failure_without_mutation(state, path, "truncated JSON with backup present")
	_write(path, "[]")
	_expect_failure_without_mutation(state, path, "wrong envelope")
	envelope.version = 2
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "unsupported version")
	envelope.version = "1"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "string version")
	envelope.version = 1
	envelope.position.x = 9999999
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "over-range position")
	envelope.position.x = "5"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "non-numeric position")
	envelope.position.x = 5
	envelope.position.y = -1
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "negative position")
	envelope.position.y = 2
	envelope.state.coins = -1
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "invalid state coins")
	envelope.state = saved.duplicate(true)
	envelope.state.crop_states = [1, 0]
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "invalid crop array")
	envelope.state = []
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "wrong state type")

	# When the primary is absent (interrupted rename), loading falls back
	# to the most recent surviving generation. A malformed recovery
	# candidate may be skipped only because no primary exists.
	_remove(path)
	_write(path + ".rollback", "{broken")
	result = SaveStore.load_game(state, path)
	_check(result.ok, "backup recovery failed")
	_check(state.snapshot() == saved, "recovered wrong generation")
	_check(result.get("position") == position, "backup position mismatch")
	_remove(path + ".rollback")

	# A valid rollback generation takes precedence over an older backup.
	envelope = {"version": 1, "position": {"x": 80, "y": 80}, "state": second}
	_write(path + ".rollback", JSON.stringify(envelope, "", true, true))
	result = SaveStore.load_game(state, path)
	_check(result.ok and result.get("position") == Vector2(80, 80), "rollback recovery failed")
	_check(state.snapshot() == second, "rollback state mismatch")

	# Repeated save rotation must work even on platforms that reject
	# rename-over-existing. After six writes, backup is generation five.
	var repeat_path := path + ".repeat"
	var repeat_state := GameState.new()
	var preceding := repeat_state.snapshot()
	var preceding_position := Vector2.ZERO
	var newest := repeat_state.snapshot()
	var newest_position := Vector2.ZERO
	for i in range(6):
		preceding = newest
		preceding_position = newest_position
		repeat_state.tick(float(i) + 1.0)
		newest = repeat_state.snapshot()
		newest_position = Vector2(100 + i, 200 + i)
		_check(SaveStore.save_game(repeat_state, newest_position, repeat_path).is_empty(), "sequential save %d" % i)
		_check(SaveStore.load_game(repeat_state, repeat_path).ok, "sequential load %d" % i)
		_check(repeat_state.snapshot() == newest, "sequential state %d" % i)
	_check(FileAccess.file_exists(repeat_path + ".bak"), "sequential backup missing")
	_check(not FileAccess.file_exists(repeat_path + ".rollback"), "sequential stale rollback")
	_remove(repeat_path)
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and result.get("position") == preceding_position, "sequential backup position mismatch")
	_check(repeat_state.snapshot() == preceding, "sequential backup not immediately previous")

	# An envelope that parses successfully but has invalid state must not
	# replace an older valid backup when another save is made.
	var invalid_state: Dictionary = newest.duplicate(true)
	invalid_state.coins = -1
	_write(repeat_path, JSON.stringify({"version": 1, "position": {"x": 10, "y": 10}, "state": invalid_state}))
	_expect_failure_without_mutation(repeat_state, repeat_path, "malformed primary with valid backup")
	repeat_state.tick(20.0)
	var new_valid := repeat_state.snapshot()
	_check(SaveStore.save_game(repeat_state, Vector2(150, 250), repeat_path).is_empty(), "replacement after malformed primary")
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and repeat_state.snapshot() == new_valid, "replacement did not load")
	_remove(repeat_path)
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and result.get("position") == preceding_position, "valid backup lost after malformed primary")
	_check(repeat_state.snapshot() == preceding, "malformed primary incorrectly became backup")

	# A missing primary with an interrupted-save rollback can recover,
	# then save again and keep rotating normally.
	_write(repeat_path + ".rollback", JSON.stringify({"version": 1, "position": {"x": 80, "y": 80}, "state": newest}, "", true, true))
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and repeat_state.snapshot() == newest, "interrupted replacement recovery")
	_check(SaveStore.save_game(repeat_state, Vector2(160, 260), repeat_path).is_empty(), "save after rollback recovery")
	repeat_state.tick(2.0)
	_check(SaveStore.save_game(repeat_state, Vector2(170, 270), repeat_path).is_empty(), "second save after rollback recovery")
	_check(not FileAccess.file_exists(repeat_path + ".rollback"), "rollback not cleared after recovery")
	var stable_state := repeat_state.snapshot()
	repeat_state.coins = -1
	_check(not SaveStore.save_game(repeat_state, Vector2(180, 280), repeat_path).is_empty(), "invalid live state saved")
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and repeat_state.snapshot() == stable_state, "invalid state write damaged primary")

	# Tests own only a unique slot and its companion files.
	for slot in [path, repeat_path]:
		for suffix in ["", ".tmp", ".rollback", ".bak"]:
			_remove(slot + suffix)
	if failures == 0:
		print("LittleVillage save test PASS: roundtrip, overwrite, invalid inputs, no mutation, failed write, six sequential saves, valid backup protection, rollback recovery.")
	else:
		printerr("LittleVillage save test FAIL: %d checks" % failures)
	quit(0 if failures == 0 else 1)

func _expect_failure_without_mutation(state, path: String, label: String) -> void:
	var before: Dictionary = state.snapshot()
	var result: Dictionary = SaveStore.load_game(state, path)
	_check(not result.ok, label + ": should fail")
	_check(not result.get("error", "").is_empty(), label + ": missing error message")
	_check(state.snapshot() == before, label + ": mutated state")

func _write(path: String, data: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "test fixture write failed")
	if file != null:
		file.store_string(data)
		file.close()

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)
