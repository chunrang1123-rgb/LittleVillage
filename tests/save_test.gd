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

	var envelope := {"version": 3, "position": {"x": 1, "y": 2}, "state": saved.duplicate(true)}
	_write(path, "{\"version\":")
	_expect_failure_without_mutation(state, path, "truncated JSON with backup present")
	_write(path, "[]")
	_expect_failure_without_mutation(state, path, "wrong envelope")
	envelope.version = 4
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "unsupported version")
	envelope.version = "3"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "string version")
	envelope.version = 3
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
	envelope.state = saved.duplicate(true)
	envelope.state.erase("industry")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 missing industry")
	envelope.state = saved.duplicate(true)
	envelope.state.erase("schema_version")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 missing schema")
	envelope.state = saved.duplicate(true)
	envelope.state.schema_version = "3"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 string schema")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.tree_states = [0]
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 invalid industry")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.erase("livestock")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 missing livestock")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock = []
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 non-dictionary livestock")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock.erase("18")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 livestock missing target")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["19"] = {"owned": false, "state": 0, "timer": 0.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 livestock extra target")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].owned = false
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 chicken not owned")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].owned = 1
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 livestock ownership wrong type")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["13"] = {"owned": false, "state": 1, "timer": 1.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 locked livestock in progress")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 2, "timer": 1.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 ready livestock with timer")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 1, "timer": 0.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 processing livestock without timer")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 1, "timer": 5.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 livestock timer beyond species bound")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].timer = "0"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 livestock timer wrong type")
	envelope.version = 2
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v2 envelope with v3 state")
	envelope.state.schema_version = 2
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v2 schema with livestock")
	envelope.version = 1
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v1 envelope with v3 state")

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
	envelope = {"version": 3, "position": {"x": 80, "y": 80}, "state": second}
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
	_write(repeat_path, JSON.stringify({"version": 3, "position": {"x": 10, "y": 10}, "state": invalid_state}))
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
	_write(repeat_path + ".rollback", JSON.stringify({"version": 3, "position": {"x": 80, "y": 80}, "state": newest}, "", true, true))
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

	# v0.0.3 really used the seven fields below, with no schema or industry.
	# Keep a frozen legacy file rather than deriving it from today's save.
	var legacy_path := path + ".legacy"
	var legacy_state := GameState.new()
	var legacy_pos := Vector2(512.25, 370.5)
	var legacy_data := {
		"inventory": {"carrot_seed": 3, "carrot": 2},
		"coins": 48,
		"crop_states": [2, 1, 3, 0],
		"crop_timers": [2.35, 0.0, 0.0, 0.0],
		"day": 2,
		"minute_of_day": 780,
		"clock_fraction": 0.125,
	}
	_write(legacy_path, JSON.stringify({"version": 1, "position": {"x": legacy_pos.x, "y": legacy_pos.y}, "state": legacy_data}, "", true, true))
	result = SaveStore.load_game(legacy_state, legacy_path)
	_check(result.ok and result.get("position") == legacy_pos, "v1 migration lost position")
	var migrated := legacy_state.snapshot()
	for key in ["coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		_check(migrated[key] == legacy_data[key], "v1 migration lost " + key)
	_check(legacy_state.item_count("carrot_seed") == 3 and legacy_state.item_count("carrot") == 2, "v1 migration lost inventory")
	_check(legacy_state.item_count("sapling") == 2, "v1 migration should grant two starting saplings")
	_check(migrated.get("schema_version") == 3, "v1 migration schema not upgraded")
	var migrated_industry: Dictionary = migrated.industry.duplicate(true)
	_check_default_livestock(migrated_industry.get("livestock"), "v1 migration")
	migrated_industry.erase("livestock")
	_check(migrated_industry == {"tree_states": [0, 0], "tree_timers": [0.0, 0.0], "cow_state": 0, "cow_timer": 0.0, "compost_built": false, "barn_upgraded": false, "fertilized": [false, false, false, false]}, "v1 migration industry state incorrect")

	# Saving migrated progress creates a v3 primary and retains the valid
	# original v1 as backup. Reloading v3 must not grant starting saplings.
	_check(legacy_state.remove_item("sapling", 1), "migration sapling consumption")
	var consumed := legacy_state.snapshot()
	_check(SaveStore.save_game(legacy_state, legacy_pos, legacy_path).is_empty(), "v1 migration overwrite failed")
	_check(_version(legacy_path) == 3 and _version(legacy_path + ".bak") == 1, "v1-to-v3 rotation versions incorrect")
	for i in range(3):
		_check(legacy_state.add_item("sapling", 1), "migration test stock change")
		result = SaveStore.load_game(legacy_state, legacy_path)
		_check(result.ok and legacy_state.snapshot() == consumed, "repeat v3 load did not restore migrated progress")
		_check(legacy_state.item_count("sapling") == 1, "repeated v3 load granted extra saplings")
	_remove(legacy_path)
	result = SaveStore.load_game(legacy_state, legacy_path)
	_check(result.ok and result.get("position") == legacy_pos and legacy_state.snapshot() == migrated, "v1 backup recovery failed")
	_check(SaveStore.save_game(legacy_state, legacy_pos, legacy_path).is_empty(), "v1 backup recovery save failed")
	_check(_version(legacy_path) == 3, "recovered v1 not upgraded on save")
	result = SaveStore.load_game(legacy_state, legacy_path)
	_check(result.ok and legacy_state.snapshot() == migrated and legacy_state.item_count("sapling") == 2, "recovered v3 load duplicated starting saplings")

	# New saves must retain independently progressing crops, livestock,
	# forestry, upgraded facilities, fertilizer flags and all industry stock.
	var industry_path := path + ".industry"
	var industry_state := GameState.new()
	var industry_fixture := {
		"schema_version": 2,
		"inventory": {"carrot_seed": 2, "carrot": 5, "feed": 3, "milk": 9, "manure": 2, "compost": 4, "sapling": 1, "wood": 7},
		"coins": 98,
		"crop_states": [2, 1, 3, 0],
		"crop_timers": [1.25, 0.0, 0.0, 0.0],
		"day": 4,
		"minute_of_day": 1430,
		"clock_fraction": 0.75,
		"industry": {
			"tree_states": [1, 2],
			"tree_timers": [4.5, 0.0],
			"cow_state": 1,
			"cow_timer": 2.25,
			"compost_built": true,
			"barn_upgraded": true,
			"fertilized": [true, false, false, false],
		},
	}
	# A real v0.0.4/v2 file had industry progress but no livestock key.
	var industry_pos := Vector2(820.5, 490.25)
	_write(industry_path, JSON.stringify({"version": 2, "position": {"x": industry_pos.x, "y": industry_pos.y}, "state": industry_fixture}, "", true, true))
	result = SaveStore.load_game(industry_state, industry_path)
	_check(result.ok and result.get("position") == industry_pos, "v2 migration lost position")
	var industry_saved := industry_state.snapshot()
	_check(industry_saved.get("schema_version") == 3, "v2 migration schema not upgraded")
	for key in ["inventory", "coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		_check(industry_saved[key] == industry_fixture[key], "v2 migration lost " + key)
	var previous_industry: Dictionary = industry_saved.industry.duplicate(true)
	_check_default_livestock(previous_industry.get("livestock"), "v2 migration")
	previous_industry.erase("livestock")
	_check(previous_industry == industry_fixture.industry, "v2 migration lost original industry state")
	_check(SaveStore.save_game(industry_state, industry_pos, industry_path).is_empty(), "v2 migration overwrite failed")
	_check(_version(industry_path) == 3 and _version(industry_path + ".bak") == 2, "v2-to-v3 rotation versions incorrect")
	_remove(industry_path)
	result = SaveStore.load_game(industry_state, industry_path)
	_check(result.ok and industry_state.snapshot() == industry_saved and result.get("position") == industry_pos, "v2 backup recovery failed")
	_check(SaveStore.save_game(industry_state, industry_pos, industry_path).is_empty(), "v2 backup recovery save failed")
	_check(_version(industry_path) == 3, "v2 backup was not upgraded")
	_check(SaveStore.load_game(industry_state, industry_path).ok and industry_state.snapshot() == industry_saved, "v2-to-v3 repeated load changed progress")
	industry_state.tick(40.0)
	industry_state.perform_action(5)
	result = SaveStore.load_game(industry_state, industry_path)
	_check(result.ok and result.get("position") == industry_pos, "cross-industry load lost position")
	_check(industry_state.snapshot() == industry_saved, "cross-industry snapshot mismatch")
	industry_state.tick(3.0)
	var progressed := industry_state.snapshot()
	_check(progressed.crop_states[0] == 3 and progressed.crop_timers[0] == 0.0, "reloaded crop timer did not advance")
	_check(progressed.industry.cow_state == 2 and progressed.industry.cow_timer == 0.0, "reloaded cow timer did not advance")
	_check(progressed.industry.tree_states[0] == 1 and is_equal_approx(progressed.industry.tree_timers[0], 1.5), "reloaded tree timer did not advance")
	_check(progressed.day == 5 and progressed.minute_of_day == 20, "reloaded clock did not cross day boundary")
	_check(progressed.industry.compost_built and progressed.industry.barn_upgraded and progressed.industry.fertilized[0], "reloaded facility/compost flags lost")
	_check(progressed.inventory == industry_fixture.inventory, "reloaded industry stock lost")
	industry_state.tick(2.0)
	_check(industry_state.snapshot().industry.tree_states[0] == 2, "reloaded tree did not mature")

	# v3 must persist every species independently alongside the original
	# cow/crop/forest/compost/clock systems and all product inventories.
	var livestock_path := path + ".livestock"
	var livestock_state := GameState.new()
	var livestock_fixture: Dictionary = industry_saved.duplicate(true)
	livestock_fixture.industry.livestock = {
		"12": {"owned": true, "state": 1, "timer": 1.5},
		"13": {"owned": true, "state": 1, "timer": 4.75},
		"14": {"owned": true, "state": 2, "timer": 0.0},
		"15": {"owned": true, "state": 0, "timer": 0.0},
		"16": {"owned": false, "state": 0, "timer": 0.0},
		"17": {"owned": true, "state": 1, "timer": 8.0},
		"18": {"owned": true, "state": 2, "timer": 0.0},
	}
	for item in ["egg", "wool", "goat_milk", "duck_egg", "angora_wool", "alpaca_fiber", "truffle"]:
		livestock_fixture.inventory[item] = 3
	_check(livestock_state.restore(livestock_fixture), "v3 multi-animal snapshot fixture rejected")
	var livestock_saved := livestock_state.snapshot()
	var livestock_pos := Vector2(861.25, 451.75)
	_check(SaveStore.save_game(livestock_state, livestock_pos, livestock_path).is_empty(), "v3 multi-animal save failed")
	_check(_version(livestock_path) == 3, "v3 multi-animal envelope version")
	livestock_state.tick(40.0)
	livestock_state.perform_action(5)
	result = SaveStore.load_game(livestock_state, livestock_path)
	_check(result.ok and result.get("position") == livestock_pos, "v3 multi-animal position lost")
	_check(livestock_state.snapshot() == livestock_saved, "v3 multi-animal roundtrip mismatch")
	livestock_state.tick(2.0)
	var resumed := livestock_state.snapshot()
	var animals: Dictionary = resumed.industry.livestock
	_check(animals["12"].state == 2 and animals["12"].timer == 0.0, "reloaded chicken not ready")
	_check(animals["13"].state == 1 and is_equal_approx(animals["13"].timer, 2.75), "reloaded sheep timer incorrect")
	_check(animals["14"].state == 2 and animals["14"].timer == 0.0, "reloaded goat readiness lost")
	_check(animals["15"] == {"owned": true, "state": 0, "timer": 0.0}, "reloaded duck hunger lost")
	_check(animals["16"] == {"owned": false, "state": 0, "timer": 0.0}, "reloaded locked angora state changed")
	_check(animals["17"].state == 1 and is_equal_approx(animals["17"].timer, 6.0), "reloaded alpaca timer incorrect")
	_check(animals["18"].state == 2 and animals["18"].timer == 0.0, "reloaded pig readiness lost")
	_check(resumed.industry.cow_state == 1 and is_equal_approx(resumed.industry.cow_timer, 0.25), "reloaded cow independence lost")
	_check(resumed.industry.tree_states[0] == 1 and is_equal_approx(resumed.industry.tree_timers[0], 2.5), "reloaded tree independence lost")
	_check(resumed.crop_states[0] == 3 and resumed.crop_timers[0] == 0.0, "reloaded crop independence lost")
	_check(resumed.inventory == livestock_fixture.inventory, "reloaded livestock inventory changed")
	_check(resumed.industry.compost_built and resumed.industry.barn_upgraded and resumed.industry.fertilized[0], "reloaded industry flags lost")
	livestock_state.tick(3.0)
	resumed = livestock_state.snapshot()
	_check(resumed.industry.livestock["13"].state == 2 and resumed.industry.livestock["17"].state == 1, "livestock timers did not finish independently")

	# Tests own only a unique slot and its companion files.
	for slot in [path, repeat_path, legacy_path, industry_path, livestock_path]:
		for suffix in ["", ".tmp", ".rollback", ".bak"]:
			_remove(slot + suffix)
	if failures == 0:
		print("LittleVillage save test PASS: roundtrip, overwrite, invalid inputs, no mutation, failed write, six sequential saves, valid backup protection, rollback recovery, genuine v1/v2 migration, v3 cross-industry and independent livestock roundtrip/timers.")
	else:
		printerr("LittleVillage save test FAIL: %d checks" % failures)
	quit(0 if failures == 0 else 1)

func _check_default_livestock(value, label: String) -> void:
	if not (value is Dictionary) or value.size() != 7:
		_check(false, label + ": livestock defaults missing")
		return
	for target in range(12, 19):
		_check(value.get(str(target)) == {"owned": target == 12, "state": 0, "timer": 0.0}, label + ": livestock default mismatch " + str(target))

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

func _version(path: String) -> int:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return -1
	var data = JSON.parse_string(file.get_as_text())
	file.close()
	if not (data is Dictionary) or not data.has("version"):
		return -1
	return int(data.version)

func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: " + message)
