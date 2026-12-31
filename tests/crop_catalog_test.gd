extends SceneTree
## Six distinct crops, twelve plots, legacy migration and profession bonuses.
const GameState = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	test_catalog()
	test_mixed_plots()
	test_professions()
	test_schema()
	if failures == 0:
		print("CROP CATALOG TEST PASS: 6 crops, 12 target-mapped plots, season/restrictions, production/market, mastery, v5-to-v6 migration and atomic invalid-save rejection.")
	else:
		printerr("CROP CATALOG TEST FAIL: ", failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func test_catalog() -> void:
	var seasons_day := {"Spring":1, "Summer":8, "Autumn":15, "Winter":22}
	check(GameState.CROPS.size() == 6 and GameState.PLOT_COUNT == 12, "catalog and field size")
	for raw_id in GameState.CROPS:
		var id: String = raw_id
		var spec: Dictionary = GameState.CROPS[id]
		var state := GameState.new()
		state.coins = 1000
		check(state.select_crop(id), "select " + id)
		check(state.item_count(spec.seed) == (4 if id == "carrot" else 0), "starting stock " + id)
		var before := state.snapshot()
		for q in [0, -1, GameState.MAX_ITEM_COUNT+1]:
			state.buy_seeds(id, q)
			check(state.snapshot() == before, "invalid seed purchase quantity " + id)
		state.buy_seeds("unknown", 1)
		check(state.snapshot() == before and not state.select_crop("unknown"), "invalid species does not select or purchase")
		state.buy_seeds(id, 2)
		check(state.coins == 1000 - 2 * int(spec.seed_price) and state.item_count(spec.seed) == (6 if id == "carrot" else 2), "bulk price and stock " + id)
		for season in seasons_day:
			state.day = seasons_day[season]
			check(state.can_plant(id) == (season in spec.seasons), "season check " + id + "/" + season)
			if not state.can_plant(id):
				before = state.snapshot()
				state.use_tool("seed", 21)
				check(state.snapshot() == before, "disallowed planting is atomic " + id)
		state.day = seasons_day[spec.seasons[0]]
		state.use_tool("seed", 21)
		check(state.crop_ids[4] == id and state.crop_states[4] != GameState.CropState.EMPTY, "species bound at planting " + id)
		if state.crop_states[4] == GameState.CropState.PLANTED:
			state.use_tool("water", 21)
		check(is_equal_approx(state.crop_timers[4], float(spec.grow_seconds)), "species-specific timer " + id)
		# The selected seed type cannot transform growing plants.
		state.select_crop("carrot")
		state.tick(float(spec.grow_seconds) / 2)
		check(is_equal_approx(state.crop_growth_ratio(4), 0.5), "growth ratio at L1 " + id)
		state.tick(float(spec.grow_seconds) / 2)
		check(state.harvest_ready(21) and is_equal_approx(state.crop_growth_ratio(4), 1.0), "mature " + id)
		state.use_tool("sickle", 21)
		check(state.item_count(id) == int(spec.yield) and state.crop_ids[4].is_empty() and state.progress.xp("farm") == 1, "species-specific harvest " + id)
		var coins_before := state.coins
		state.sell_goods({id: int(spec.yield)})
		check(state.coins == coins_before + int(spec.yield) * int(spec.price) and state.item_count(id) == 0, "species-specific sale " + id)

	var poor := GameState.new()
	poor.coins = 1
	var pre := poor.snapshot()
	poor.buy_seeds("moonroot", 1)
	check(poor.snapshot() == pre, "insufficient coins")
	var cap := GameState.new()
	cap.coins = GameState.MAX_COINS
	cap.add_item("springbell_seed", GameState.MAX_ITEM_COUNT)
	pre = cap.snapshot()
	cap.buy_seeds("springbell", 1)
	check(cap.snapshot() == pre, "full seed stack protects coins")

func test_mixed_plots() -> void:
	var state := GameState.new()
	state.add_item("carrot_seed", 8)
	for index in range(GameState.PLOT_COUNT):
		var target := GameState.plot_target(index)
		check(GameState.plot_index(target) == index and state.contextual_tool(target) == "seed", "plot mapping %d" % index)
		state.use_tool("seed", target)
		state.use_tool("water", target)
	check(state.seeds == 0 and state.crop_ids.count("carrot") == 12, "all 12 plots planted")
	check(GameState.plot_index(4) == -1 and GameState.plot_index(19) == -1 and GameState.plot_index(20) == -1 and GameState.plot_index(29) == -1 and GameState.plot_target(12) == -1, "nonplot target mapping")
	state.tick(GameState.GROW_SECONDS)
	for index in range(GameState.PLOT_COUNT):
		state.use_tool("sickle", GameState.plot_target(index))
	check(state.carrots == 12 and state.progress.xp("farm") == 12 and state.crop_ids.count("") == 12, "all 12 plots harvested")
	var mixed := GameState.new()
	mixed.day = 2 # Rain, spring
	mixed.add_item("springbell_seed", 1)
	mixed.select_crop("springbell")
	mixed.use_tool("seed", 21)
	check(mixed.crop_states[4] == GameState.CropState.WATERED and mixed.crop_timers[4] == 8.0, "rain auto-waters new species")
	mixed.select_crop("carrot")
	mixed.use_tool("seed", 0)
	mixed.add_item("compost", 1)
	mixed.use_tool("fertilizer", 21)
	mixed.tick(5.0)
	check(mixed.harvest_ready(0) and not mixed.harvest_ready(21) and mixed.crop_timers[4] == 3.0, "independent species timers")
	mixed.use_tool("sickle", 0)
	mixed.tick(3.0)
	mixed.skill_harvest(21, true)
	check(mixed.item_count("springbell") == 4 and mixed.item_count("rainroot") == 1 and mixed.progress.xp("farm") == 2, "fertilization and skill stack on new crop; special drops carrot only")
	var crossing := GameState.new()
	crossing.day = 7
	crossing.minute_of_day = 1439
	crossing.add_item("springbell_seed", 1)
	crossing.select_crop("springbell")
	crossing.use_tool("seed", 28)
	crossing.use_tool("water", 28)
	crossing.tick(8.0)
	check(crossing.season_name() == "Summer" and not crossing.can_plant("springbell") and crossing.harvest_ready(28), "season transition retains previously planted crop")
	crossing.use_tool("sickle", 28)
	check(crossing.item_count("springbell") == 2, "harvest across seasons")

func test_professions() -> void:
	var s := GameState.new()
	s.add_item("carrot_seed", 80)
	for i in range(60):
		s.use_tool("seed", 21)
		if s.crop_states[4] == GameState.CropState.PLANTED:
			s.use_tool("water", 21)
		if i == 20:
			check(is_equal_approx(s.crop_timers[4], 4.25), "farm level 2 speeds new crop")
		s.tick(6.0)
		s.use_tool("sickle", 21)
	check(s.progress.level("farm") == 3 and s.carrots == 60, "60 genuine harvests reach level 3")
	s.use_tool("seed", 21)
	if s.crop_states[4] == GameState.CropState.PLANTED:
		s.use_tool("water", 21)
	s.tick(5.0)
	s.use_tool("sickle", 21)
	check(s.carrots == 62 and s.progress.xp("farm") == 61, "+1 farm yield after mastery")
	# Demonstrate mastery bonuses in all production sectors at level 3.
	s.progress.record("ranch", 60)
	s.progress.record("forest", 60)
	s.add_item("feed", 2)
	s.use_tool("feed", 7)
	s.use_tool("feed", 12)
	s.use_tool("sapling", 8)
	check(is_equal_approx(s.cow_timer, GameState.COW_SECONDS * 0.85) and is_equal_approx(s.animal_timer(12), 3.4) and is_equal_approx(s.tree_timers[0], 8.5), "ranch/forest production time buff")
	s.tick(10.0)
	s.use_tool("collect", 7)
	s.skill_harvest(12, true)
	s.use_tool("axe", 8)
	check(s.item_count("milk") == 2 and s.item_count("egg") == 4 and s.item_count("manure") == 2 and s.item_count("wood") == 3 and s.item_count("sapling") == 2, "ranch/forest yield bonus only principal item")
	check(s.progress.xp("ranch") == 62 and s.progress.xp("forest") == 61, "normal and skill harvest both award one XP")
	var snapshot := s.snapshot()
	s.use_tool("axe", 8)
	s.use_tool("collect", 12)
	s.skill_harvest(21, true)
	check(s.snapshot() == snapshot, "stale calls give no XP")
	s.use_tool("seed", 21)
	if s.crop_states[4] == GameState.CropState.PLANTED:
		s.use_tool("water", 21)
	s.tick(5.0)
	s.add_item("carrot", GameState.MAX_ITEM_COUNT - s.carrots)
	snapshot = s.snapshot()
	s.use_tool("sickle", 21)
	check(s.snapshot() == snapshot, "capacity failure gives no XP and retains crop")

func test_schema() -> void:
	var s := GameState.new()
	s.use_tool("seed", 0)
	s.use_tool("water", 0)
	s.tick(1.5)
	var v5 := s.snapshot()
	for field in ["progress", "crop_ids", "selected_crop", "seasonal_claims"]:
		v5.erase(field)
	v5.schema_version = 5
	v5.crop_states = v5.crop_states.slice(0, 4)
	v5.crop_timers = v5.crop_timers.slice(0, 4)
	v5.industry.fertilized = v5.industry.fertilized.slice(0, 4)
	# Test a real v5 on-disk envelope and preserve the earlier generation.
	var path := "user://crop_catalog_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":5, "position":{"x":1,"y":2}, "state":v5}))
	file.close()
	var migrated := GameState.new()
	var result := SaveStore.load_game(migrated, path)
	check(result.ok and migrated.selected_crop == "carrot" and migrated.crop_ids[0] == "carrot" and migrated.crop_ids.count("") == 11 and migrated.crop_timers[0] == 3.5, "legacy v5 maps planted carrots and appends empty plots")
	check(migrated.crop_states.size() == 12 and migrated.crop_timers.size() == 12 and migrated.fertilized.size() == 12 and migrated.progress.xp("farm") == 0, "migration expands validated state")
	migrated.add_item("moonroot_seed", 1)
	migrated.select_crop("moonroot")
	migrated.use_tool("seed", 28)
	migrated.use_tool("water", 28)
	migrated.progress.record("farm", 21)
	migrated.tick(0.5)
	var saved := migrated.snapshot()
	check(SaveStore.save_game(migrated, Vector2(1,2), path).is_empty() and FileAccess.file_exists(path + ".bak"), "v5 rotation to v6")
	var loaded := GameState.new()
	result = SaveStore.load_game(loaded, path)
	check(result.ok and loaded.snapshot() == saved, "v6 mixed-plot and mastery roundtrip")
	for field in ["crop_ids", "selected_crop", "progress", "seasonal_claims"]:
		var bad := saved.duplicate(true)
		bad.erase(field)
		check(not loaded.restore(bad) and loaded.snapshot() == saved, "missing field rejected " + field)
	for invalid in ["", "missing", 42, null]:
		var bad: Dictionary = JSON.parse_string(JSON.stringify(saved))
		bad.crop_ids[11] = invalid
		check(not loaded.restore(bad) and loaded.snapshot() == saved, "invalid planted ID")
	var bad := saved.duplicate(true)
	bad.crop_ids[1] = "carrot"
	check(not loaded.restore(bad) and loaded.snapshot() == saved, "empty plot rejects occupied identity")
	bad = saved.duplicate(true)
	bad.crop_timers[11] = 15.0
	check(not loaded.restore(bad) and loaded.snapshot() == saved, "species timer above limit")
	bad = saved.duplicate(true)
	bad.progress.farm = -1
	check(not loaded.restore(bad) and loaded.snapshot() == saved, "invalid XP rejected")
	bad = saved.duplicate(true)
	bad.crop_states = bad.crop_states.slice(0,4)
	check(not loaded.restore(bad) and loaded.snapshot() == saved, "v6 short array rejected")
	for suffix in ["", ".bak", ".rollback", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
