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
	state.tick(GameState.production_real_seconds(2.35))
	state.perform_action(1)
	var saved := state.snapshot()
	_check(SaveStore.save_game(state, position, path).is_empty(), "first save failed")
	state.tick(GameState.production_real_seconds(200.0))
	state.perform_action(0)
	state.perform_action(5)
	var result := SaveStore.load_game(state, path)
	_check(result.ok, "roundtrip load failed")
	_check(result.get("position") == position, "player position not restored")
	_check(state.snapshot() == saved, "inventory/crop/clock state not restored")

	# Second save keeps the first generation; a corrupt primary must fail
	# instead of silently restoring unrelated older state.
	state.tick(GameState.production_real_seconds(0.5))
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

	var envelope := {"version": 10, "position": {"x": 1, "y": 2}, "state": saved.duplicate(true)}
	_write(path, "{\"version\":")
	_expect_failure_without_mutation(state, path, "truncated JSON with backup present")
	_write(path, "[]")
	_expect_failure_without_mutation(state, path, "wrong envelope")
	envelope.version = 11
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "unsupported version")
	envelope.version = "6"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "string version")
	envelope.version = 10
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
	_expect_failure_without_mutation(state, path, "v6 missing industry")
	envelope.state = saved.duplicate(true)
	envelope.state.erase("schema_version")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 missing schema")
	envelope.state = saved.duplicate(true)
	envelope.state.schema_version = "6"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 string schema")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.tree_states = [0]
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 invalid industry")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.erase("livestock")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 missing livestock")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock = []
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 non-dictionary livestock")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock.erase("18")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 livestock missing target")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["19"] = {"owned": false, "state": 0, "timer": 0.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 livestock extra target")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].owned = false
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 chicken not owned")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].owned = 1
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 livestock ownership wrong type")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["13"] = {"owned": false, "state": 1, "timer": 1.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 locked livestock in progress")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 2, "timer": 1.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 ready livestock with timer")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 1, "timer": 0.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 processing livestock without timer")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"] = {"owned": true, "state": 1, "timer": 5.0}
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 livestock timer beyond species bound")
	envelope.state = saved.duplicate(true)
	envelope.state.industry.livestock["12"].timer = "0"
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 livestock timer wrong type")
	envelope.state = saved.duplicate(true)
	envelope.state.erase("completed_orders")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 missing completed_orders")
	for bad_orders in [null, {}, "0", [0, 0], [8], [-1], [true], ["0"], [1.5]]:
		envelope.state = saved.duplicate(true)
		envelope.state.completed_orders = bad_orders
		_write(path, JSON.stringify(envelope))
		_expect_failure_without_mutation(state, path, "v6 malformed completed_orders: " + str(bad_orders))
	envelope.state = saved.duplicate(true)
	envelope.state.erase("mine")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v6 missing mine")
	for invalid_mine in [
		null, [], 1, "mine", {}, {"unknown": true},
		{"day": 0, "exhausted": null}, {"day": -1, "exhausted": []},
		{"day": "1", "exhausted": []}, {"day": 1.5, "exhausted": []},
		{"day": saved.day + 1, "exhausted": []},
		{"day": 1, "exhausted": [405]}, {"day": 1, "exhausted": [-1]},
		{"day": 1, "exhausted": [true]}, {"day": 1, "exhausted": [1.5]},
		{"day": 1, "exhausted": [0]}, # outer wall
		{"day": 0, "exhausted": [19]}, # unvisited ore claim
		{"day": 1, "exhausted": [19, 19]}, # duplicate ore claim
	]:
		envelope.state = saved.duplicate(true)
		envelope.state.mine = invalid_mine
		_write(path, JSON.stringify(envelope))
		_expect_failure_without_mutation(state, path, "malformed mine " + str(invalid_mine))
	for id in ["irrigator", "separator", "saw", "prism_pick"]:
		envelope.state = saved.duplicate(true)
		envelope.state.inventory[id] = 2
		_write(path, JSON.stringify(envelope))
		_expect_failure_without_mutation(state, path, "duplicate installed equipment " + id)
	envelope.version = 4
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v4 envelope with v6 state")
	envelope.state.schema_version = 4
	_trim_crop_schema(envelope.state)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v4 schema with injected mine")
	envelope.state.erase("mine")
	envelope.state.erase("completed_orders")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v4 missing orders")
	envelope.version = 3
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 envelope with v6 state")
	envelope.state.schema_version = 3
	_trim_crop_schema(envelope.state)
	envelope.state.erase("mine")
	envelope.state.completed_orders = [0]
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v3 schema with injected completed_orders")
	envelope.version = 2
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v2 envelope with v6 state")
	envelope.state.schema_version = 2
	_trim_crop_schema(envelope.state)
	envelope.state.erase("mine")
	envelope.state.erase("completed_orders")
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v2 schema with livestock")
	envelope.version = 1
	envelope.state = saved.duplicate(true)
	_write(path, JSON.stringify(envelope))
	_expect_failure_without_mutation(state, path, "v1 envelope with v6 state")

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
	envelope = {"version": 10, "position": {"x": 80, "y": 80}, "state": second}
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
		repeat_state.tick(GameState.production_real_seconds(float(i) + 1.0))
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
	_write(repeat_path, JSON.stringify({"version": 10, "position": {"x": 10, "y": 10}, "state": invalid_state}))
	_expect_failure_without_mutation(repeat_state, repeat_path, "malformed primary with valid backup")
	repeat_state.tick(GameState.production_real_seconds(20.0))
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
	_write(repeat_path + ".rollback", JSON.stringify({"version": 10, "position": {"x": 80, "y": 80}, "state": newest}, "", true, true))
	result = SaveStore.load_game(repeat_state, repeat_path)
	_check(result.ok and repeat_state.snapshot() == newest, "interrupted replacement recovery")
	_check(SaveStore.save_game(repeat_state, Vector2(160, 260), repeat_path).is_empty(), "save after rollback recovery")
	repeat_state.tick(GameState.production_real_seconds(2.0))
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
	var migrated_original_fields := migrated.duplicate(true)
	_trim_crop_schema(migrated_original_fields)
	for key in ["coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		_check((is_equal_approx(migrated_original_fields.crop_timers[0], legacy_data.crop_timers[0]) if key == "crop_timers" else migrated_original_fields[key] == legacy_data[key]), "v1 migration lost " + key)
	_check(legacy_state.item_count("carrot_seed") == 3 and legacy_state.item_count("carrot") == 2, "v1 migration lost inventory")
	_check(legacy_state.item_count("sapling") == 2, "v1 migration should grant two starting saplings")
	_check(migrated.get("schema_version") == 10, "v1 migration schema not upgraded")
	_check(migrated.get("completed_orders") == [], "v1 migration order defaults incorrect")
	_check(migrated.get("mine") == initial.get("mine"), "v1 migration default mine incorrect")
	var migrated_industry: Dictionary = migrated_original_fields.industry.duplicate(true)
	_check_default_livestock(migrated_industry.get("livestock"), "v1 migration")
	migrated_industry.erase("livestock")
	_check(migrated_industry == {"tree_states": [0, 0], "tree_timers": [0.0, 0.0], "cow_state": 0, "cow_timer": 0.0, "compost_built": false, "barn_upgraded": false, "fertilized": [false, false, false, false]}, "v1 migration industry state incorrect")

	# Saving migrated progress creates a v6 primary and retains the valid
	# original v1 as backup. Reloading v6 must not grant starting saplings.
	_check(legacy_state.remove_item("sapling", 1), "migration sapling consumption")
	var consumed := legacy_state.snapshot()
	_check(SaveStore.save_game(legacy_state, legacy_pos, legacy_path).is_empty(), "v1 migration overwrite failed")
	_check(_version(legacy_path) == 10 and _version(legacy_path + ".bak") == 1, "v1-to-v6 rotation versions incorrect")
	for i in range(3):
		_check(legacy_state.add_item("sapling", 1), "migration test stock change")
		result = SaveStore.load_game(legacy_state, legacy_path)
		_check(result.ok and legacy_state.snapshot() == consumed, "repeat v6 load did not restore migrated progress")
		_check(legacy_state.item_count("sapling") == 1, "repeated v6 load granted extra saplings")
	_remove(legacy_path)
	result = SaveStore.load_game(legacy_state, legacy_path)
	_check(result.ok and result.get("position") == legacy_pos and legacy_state.snapshot() == migrated, "v1 backup recovery failed")
	_check(SaveStore.save_game(legacy_state, legacy_pos, legacy_path).is_empty(), "v1 backup recovery save failed")
	_check(_version(legacy_path) == 10, "recovered v1 not upgraded on save")
	result = SaveStore.load_game(legacy_state, legacy_path)
	_check(result.ok and legacy_state.snapshot() == migrated and legacy_state.item_count("sapling") == 2, "recovered v6 load duplicated starting saplings")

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
	var industry_original_fields := industry_saved.duplicate(true)
	_trim_crop_schema(industry_original_fields)
	_check(industry_saved.get("schema_version") == 10, "v2 migration schema not upgraded")
	_check(industry_saved.get("completed_orders") == [], "v2 migration order defaults incorrect")
	for key in ["inventory", "coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		_check(industry_original_fields[key] == industry_fixture[key], "v2 migration lost " + key)
	_check(industry_saved.get("mine") == initial.get("mine"), "v2 migration default mine incorrect")
	var previous_industry: Dictionary = industry_original_fields.industry.duplicate(true)
	_check_default_livestock(previous_industry.get("livestock"), "v2 migration")
	previous_industry.erase("livestock")
	_check(previous_industry == industry_fixture.industry, "v2 migration lost original industry state")
	_check(SaveStore.save_game(industry_state, industry_pos, industry_path).is_empty(), "v2 migration overwrite failed")
	_check(_version(industry_path) == 10 and _version(industry_path + ".bak") == 2, "v2-to-v6 rotation versions incorrect")
	_remove(industry_path)
	result = SaveStore.load_game(industry_state, industry_path)
	_check(result.ok and industry_state.snapshot() == industry_saved and result.get("position") == industry_pos, "v2 backup recovery failed")
	_check(SaveStore.save_game(industry_state, industry_pos, industry_path).is_empty(), "v2 backup recovery save failed")
	_check(_version(industry_path) == 10, "v2 backup was not upgraded")
	_check(SaveStore.load_game(industry_state, industry_path).ok and industry_state.snapshot() == industry_saved, "v2-to-v6 repeated load changed progress")
	industry_state.tick(GameState.production_real_seconds(40.0))
	industry_state.perform_action(5)
	result = SaveStore.load_game(industry_state, industry_path)
	_check(result.ok and result.get("position") == industry_pos, "cross-industry load lost position")
	_check(industry_state.snapshot() == industry_saved, "cross-industry snapshot mismatch")
	industry_state.tick(GameState.production_real_seconds(3.0))
	var progressed := industry_state.snapshot()
	_check(progressed.crop_states[0] == 2 and is_equal_approx(progressed.crop_timers[0],105.0), "reloaded crop timer did not advance")
	_check(progressed.industry.cow_state == 2 and progressed.industry.cow_timer == 0.0, "reloaded cow timer did not advance")
	_check(progressed.industry.tree_states[0] == 1 and is_equal_approx(progressed.industry.tree_timers[0], 1.5), "reloaded tree timer did not advance")
	_check(progressed.day == 4 and progressed.minute_of_day == 20, "reloaded clock did not cross day boundary")
	_check(progressed.industry.compost_built and progressed.industry.barn_upgraded and progressed.industry.fertilized[0], "reloaded facility/compost flags lost")
	_check(progressed.inventory == industry_fixture.inventory, "reloaded industry stock lost")
	industry_state.tick(GameState.production_real_seconds(2.0))
	_check(industry_state.snapshot().industry.tree_states[0] == 2, "reloaded tree did not mature")

	# Frozen genuine v3/v0.0.5 fixture: all livestock present, no orders.
	# Migrate it and verify all existing species and original industry data.
	var livestock_path := path + ".livestock"
	var livestock_state := GameState.new()
	var livestock_fixture: Dictionary = industry_fixture.duplicate(true)
	livestock_fixture.schema_version = 3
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
	var livestock_pos := Vector2(861.25, 451.75)
	_write(livestock_path, JSON.stringify({"version": 3, "position": {"x": livestock_pos.x, "y": livestock_pos.y}, "state": livestock_fixture}, "", true, true))
	result = SaveStore.load_game(livestock_state, livestock_path)
	_check(result.ok and result.get("position") == livestock_pos, "v3 migration lost position")
	var livestock_saved := livestock_state.snapshot()
	var livestock_original_fields := livestock_saved.duplicate(true)
	_trim_crop_schema(livestock_original_fields)
	_check(livestock_saved.get("mine") == initial.get("mine"), "v3 migration default mine incorrect")
	_check(livestock_saved.get("schema_version") == 10 and livestock_saved.get("completed_orders") == [], "v3 migration order defaults incorrect")
	for key in ["inventory", "coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction", "industry"]:
		_check(livestock_original_fields[key] == livestock_fixture[key], "v3 migration lost " + key)
	_check(SaveStore.save_game(livestock_state, livestock_pos, livestock_path).is_empty(), "v3 migration overwrite failed")
	_check(_version(livestock_path) == 10 and _version(livestock_path + ".bak") == 3, "v3-to-v6 rotation versions incorrect")
	_remove(livestock_path)
	result = SaveStore.load_game(livestock_state, livestock_path)
	_check(result.ok and livestock_state.snapshot() == livestock_saved and result.get("position") == livestock_pos, "v3 backup recovery failed")
	_check(SaveStore.save_game(livestock_state, livestock_pos, livestock_path).is_empty(), "v3 backup recovery save failed")
	_check(_version(livestock_path) == 10, "v3 backup was not upgraded")
	_check(SaveStore.load_game(livestock_state, livestock_path).ok and livestock_state.snapshot() == livestock_saved, "v3-to-v6 repeated load changed progress")
	livestock_state.tick(GameState.production_real_seconds(40.0))
	livestock_state.perform_action(5)
	result = SaveStore.load_game(livestock_state, livestock_path)
	_check(result.ok and result.get("position") == livestock_pos, "v6 multi-animal position lost")
	_check(livestock_state.snapshot() == livestock_saved, "v6 multi-animal roundtrip mismatch")
	livestock_state.tick(GameState.production_real_seconds(2.0))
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
	_check(resumed.crop_states[0] == 2 and is_equal_approx(resumed.crop_timers[0],106.0), "reloaded crop independence lost")
	_check(resumed.inventory == livestock_fixture.inventory, "reloaded livestock inventory changed")
	_check(resumed.industry.compost_built and resumed.industry.barn_upgraded and resumed.industry.fertilized[0], "reloaded industry flags lost")
	livestock_state.tick(GameState.production_real_seconds(3.0))
	resumed = livestock_state.snapshot()
	_check(resumed.industry.livestock["13"].state == 2 and resumed.industry.livestock["17"].state == 1, "livestock timers did not finish independently")

	# Community order IDs must persist without repeating rewards; calendar
	# date/time must resume across a seasonal boundary with the same weather.
	var orders_path := path + ".orders"
	var orders_state := GameState.new()
	# Genuine v4: all prior industry fields, in-progress animals and completed
	# contracts, but no mine field. Check both ordinary load and backup rotation.
	var v4_path := path + ".v4"
	var v4_fixture: Dictionary = livestock_fixture.duplicate(true)
	v4_fixture.schema_version = 4
	v4_fixture.completed_orders = [1, 3, 7]
	v4_fixture.inventory["rainroot"] = 7
	var v4_pos := Vector2(725.25, 130.5)
	_write(v4_path, JSON.stringify({"version": 4, "position": {"x": v4_pos.x, "y": v4_pos.y}, "state": v4_fixture}, "", true, true))
	result = SaveStore.load_game(orders_state, v4_path)
	_check(result.ok and result.get("position") == v4_pos, "v4 migration lost position")
	var v4_migrated := orders_state.snapshot()
	var v4_original_fields := v4_migrated.duplicate(true)
	_trim_crop_schema(v4_original_fields)
	_check(v4_migrated.get("mine") == initial.get("mine"), "v4 migration default mine incorrect")
	_check(v4_migrated.get("schema_version") == 10 and v4_migrated.get("mine") is Dictionary, "mine progress not initialized on v4 migration")
	for key in v4_fixture:
		if key != "schema_version":
			_check(v4_original_fields.get(key) == v4_fixture[key], "v4 migration lost " + key)
	orders_state.complete_order(1)
	_check(orders_state.snapshot() == v4_migrated, "repeated v4 delivery rewarded again")
	_check(SaveStore.save_game(orders_state, v4_pos, v4_path).is_empty(), "v4 migrated save failed")
	_check(_version(v4_path) == 10 and _version(v4_path + ".bak") == 4, "v4 backup rotation")
	_remove(v4_path)
	result = SaveStore.load_game(orders_state, v4_path)
	_check(result.ok and result.get("position") == v4_pos and orders_state.snapshot() == v4_migrated, "v4 backup recovery changed progress")
	_check(SaveStore.save_game(orders_state, v4_pos, v4_path).is_empty(), "re-save v4 backup as v6")
	_check(SaveStore.load_game(orders_state, v4_path).ok and orders_state.snapshot() == v4_migrated, "v6 re-load after v4 migration")
	var orders_fixture: Dictionary = livestock_saved.duplicate(true)
	orders_fixture.day = 35
	orders_fixture.minute_of_day = 1430
	orders_fixture.clock_fraction = 0.75
	_check(orders_state.restore(orders_fixture), "v6 orders/calendar fixture rejected")
	_check(orders_state.season_name() == "Summer" and orders_state.weather_name() == "Clear" and orders_state.season_day() == 7, "calendar before save")
	var old_coins: int = orders_state.coins
	var old_carrots: int = orders_state.item_count("carrot")
	var old_eggs: int = orders_state.item_count("egg")
	var old_wood: int = orders_state.item_count("wood")
	orders_state.complete_order(0) # Garden Basket: two carrots + two eggs, 75 coins.
	orders_state.complete_order(2) # Lumber: four wood, 60 coins.
	_check(orders_state.order_completed(0) and orders_state.order_completed(2), "order completions failed")
	_check(orders_state.coins == old_coins + 1560 and orders_state.item_count("carrot") == old_carrots - 2 and orders_state.item_count("egg") == old_eggs - 2 and orders_state.item_count("wood") == old_wood - 4, "order rewards/materials did not apply exactly once")
	# Ensure repeat submissions are refused even with enough stock.
	orders_state.add_item("egg", 8)
	orders_state.add_item("carrot", 8)
	orders_state.add_item("wood", 8)
	var orders_saved := orders_state.snapshot()
	_check(orders_saved.get("completed_orders") == [0, 2], "completed order IDs snapshot incorrect")
	var orders_pos := Vector2(503.5, 231.25)
	_check(SaveStore.save_game(orders_state, orders_pos, orders_path).is_empty(), "v6 orders/calendar save failed")
	_check(_version(orders_path) == 10, "v6 orders/calendar envelope version")
	orders_state.tick(GameState.production_real_seconds(60.0))
	orders_state.complete_order(1)
	_check(orders_state.order_completed(1), "order mutation fixture failed")
	result = SaveStore.load_game(orders_state, orders_path)
	_check(result.ok and result.get("position") == orders_pos and orders_state.snapshot() == orders_saved, "v6 orders/calendar roundtrip mismatch")
	_check(not orders_state.order_completed(1), "unsaved order persisted")
	_check(orders_state.season_name() == "Summer" and orders_state.weather_name() == "Clear" and orders_state.season_day() == 7, "calendar did not restore")
	for i in range(3):
		orders_state.complete_order(0)
		orders_state.complete_order(2)
		_check(orders_state.snapshot() == orders_saved, "reloaded order rewarded twice or consumed more stock")
		_check(SaveStore.load_game(orders_state, orders_path).ok, "repeated order load failed")
	orders_state.tick(GameState.production_real_seconds(1.0))
	_check(orders_state.day == 35 and orders_state.minute_of_day == 0 and orders_state.season_name() == "Summer" and orders_state.weather_name() == "Clear" and orders_state.season_day() == 7, "reloaded seasonal/weather calendar did not advance")
	_check(orders_state.snapshot().completed_orders == [0, 2], "calendar rollover reset permanent orders")
	orders_state.complete_order(1)
	_check(orders_state.order_completed(1) and orders_state.coins == orders_saved.coins + 1080, "incomplete order did not award after reload")

	# Reach the starting floor vein and guardian using ordinary expedition
	# commands. Reloading on the same day must retain both spent claims.
	var mine_path := path + ".mine"
	var explorer := GameState.new()
	var mine_position := Vector2(521.5, 418.25)
	explorer.mine.begin(explorer)
	for step in range(3):
		explorer.mine.move(Vector2i.RIGHT)
	explorer.mine.act(explorer)
	_check(explorer.item_count("copper") == 2, "first vein did not yield copper")
	var route := "RDDRRRDRRURRDRDDL"
	for direction in route:
		explorer.mine.move({"U": Vector2i.UP, "D": Vector2i.DOWN, "L": Vector2i.LEFT, "R": Vector2i.RIGHT}[direction])
	explorer.mine.act(explorer)
	_check(explorer.mine.fighting, "first guardian not reached")
	for action in ["attack", "guard", "attack"]:
		explorer.mine.battle(explorer, action)
	_check(not explorer.mine.fighting and explorer.item_count("prism") == 1, "guardian did not grant one prism")
	explorer.add_item("wood", 8)
	explorer.add_item("iron", 6)
	explorer.add_item("copper", 1)
	explorer.add_item("quartz", 2)
	for id in ["irrigator", "separator", "saw", "prism_pick"]:
		explorer.forge(id)
		_check(explorer.item_count(id) == 1, "equipment setup " + id)
	var before_return := explorer.snapshot()
	_check(before_return.mine.exhausted.size() == 2, "both ore and guardian claims recorded")
	_check(SaveStore.save_game(explorer, mine_position, mine_path).is_empty(), "v6 expedition save")
	explorer.tick(GameState.production_real_seconds(160.0))
	explorer.mine.begin(explorer)
	result = SaveStore.load_game(explorer, mine_path)
	_check(result.ok and result.get("position") == mine_position and explorer.snapshot() == before_return, "v6 mine and equipment round trip")
	_check(explorer.mine.exited and not explorer.mine.fighting, "reload must return to a safe farm")
	explorer.mine.begin(explorer)
	_check(explorer.mine.tile(Vector2i(4, 1)) == "." and explorer.mine.tile(Vector2i(12, 6)) == ".", "same-day duplicate rewards after reload")
	explorer.sleep_until_morning()
	explorer.mine.begin(explorer)
	_check(explorer.mine.tile(Vector2i(4, 1)) == "C" and explorer.mine.tile(Vector2i(12, 6)) == "G", "next-day claims did not reset")
	# Tests own only a unique slot and its companion files.
	for slot in [path, repeat_path, legacy_path, industry_path, livestock_path, orders_path, v4_path, mine_path]:
		for suffix in ["", ".tmp", ".rollback", ".bak"]:
			_remove(slot + suffix)
	if failures == 0:
		print("LittleVillage save test PASS: roundtrip, overwrite, invalid inputs, no mutation, failed write, six sequential saves, valid backup protection, rollback recovery, genuine v1/v2/v3/v4 migration, v6 cross-industry/independent livestock, community orders, seasonal calendar, depleted ore/guardian and equipment roundtrip.")
	else:
		printerr("LittleVillage save test FAIL: %d checks" % failures)
	quit(0 if failures == 0 else 1)

func _check_default_livestock(value, label: String) -> void:
	if not (value is Dictionary) or value.size() != 7:
		_check(false, label + ": livestock defaults missing")
		return
	for target in GameState.LEGACY_LIVESTOCK_TARGETS:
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

func _trim_crop_schema(data: Dictionary) -> void:
	data.erase("crop_care")
	data.erase("kitchen")
	data.erase("fishing")
	data.erase("crop_ids")
	data.erase("selected_crop")
	data.erase("progress")
	data.erase("seasonal_claims")
	data.erase("vitals")
	data.erase("tilled")
	data.erase("forage_claims")
	data.crop_states = data.crop_states.slice(0, 4)
	data.crop_timers = data.crop_timers.slice(0, 4)
	for i in range(4):
		data.crop_timers[i] = snappedf(float(data.crop_timers[i]) * 5.0 / GameState.GROW_SECONDS, 0.001)
	if data.has("industry"):
		if data.industry.has("livestock"):
			data.industry.livestock.erase("32")
			data.industry.livestock.erase("33")
		data.industry.fertilized = data.industry.fertilized.slice(0, 4)
