extends SceneTree

const GameState := preload("res://scripts/game_state.gd")
const TOOLS := ["", "seed", "water", "sickle", "feed", "collect", "axe", "sapling", "fertilizer", "mill", "compost", "build", "pickaxe", "unknown"]
var failures := 0

func _initialize() -> void:
	test_crop_tools()
	test_forest_tools()
	test_livestock_tools()
	test_station_tools()
	test_resource_and_capacity_guards()
	test_contextual_hand()
	if failures == 0:
		print("TOOL USE TEST PASS: contextual and explicit actions, crop / forestry / all livestock / station tools, equipment effects, invalid and stale tool rejection, inventory and capacity guards, legacy hand actions.")
		quit(0)
	else:
		printerr("TOOL USE TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func wrong_tools(s, target: int, allowed: Array) -> void:
	var before: Dictionary = s.snapshot()
	for tool in TOOLS:
		if allowed.has(tool):
			continue
		s.use_tool(tool, target)
		check(s.snapshot() == before, "wrong tool %s @ target %d, expected %s" % [tool, target, str(allowed)])

func assert_context(s, target: int, expected: String) -> void:
	check(s.contextual_tool(target) == expected, "contextual tool at %d is %s" % [target, expected])

func test_crop_tools() -> void:
	var s := GameState.new()
	for target in range(4):
		assert_context(s, target, "seed")
		wrong_tools(s, target, ["seed"])
		s.use_tool("seed", target)
		assert_context(s, target, "water")
		wrong_tools(s, target, ["water", "fertilizer"])
		check(s.crop_states[target] == GameState.CropState.PLANTED, "selected seed plants only")
		s.add_item("compost", 1)
		s.use_tool("fertilizer", target)
		var once := s.snapshot()
		s.use_tool("fertilizer", target)
		check(s.fertilized[target] and s.item_count("compost") == 0 and s.snapshot() == once, "fertilizer once per crop")
		s.use_tool("water", target)
		assert_context(s, target, "hand")
		wrong_tools(s, target, ["fertilizer"])
		check(s.crop_states[target] == GameState.CropState.WATERED, "watering starts growth")
	check(s.seeds == 0, "four seeds consumed once")
	s.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	for target in range(4):
		assert_context(s, target, "sickle")
		wrong_tools(s, target, ["sickle"])
		s.use_tool("sickle", target)
		assert_context(s, target, "seed")
		var before := s.snapshot()
		s.use_tool("sickle", target)
		check(s.snapshot() == before, "stale sickle can't replant")
	check(s.carrots == 8, "fertilized yield preserved")
	var rainy := GameState.new()
	rainy.day = 2
	rainy.use_tool("seed", 0)
	check(rainy.crop_states[0] == GameState.CropState.WATERED, "rain auto-water preserved")
	assert_context(rainy, 0, "hand")
	var upgraded := GameState.new()
	upgraded.add_item("irrigator", 1)
	upgraded.use_tool("seed", 0)
	check(upgraded.crop_states[0] == GameState.CropState.WATERED, "irrigator effect preserved")

func test_forest_tools() -> void:
	var s := GameState.new()
	s.add_item("saw", 1)
	for target in [8, 9]:
		assert_context(s, target, "sapling")
		wrong_tools(s, target, ["sapling"])
		s.use_tool("sapling", target)
		assert_context(s, target, "hand")
		wrong_tools(s, target, [])
	check(s.item_count("sapling") == 0, "saplings consumed")
	s.tick(GameState.production_real_seconds(GameState.TREE_SECONDS))
	for target in [8, 9]:
		assert_context(s, target, "axe")
		wrong_tools(s, target, ["axe"])
		s.use_tool("axe", target)
		assert_context(s, target, "sapling")
		var before := s.snapshot()
		s.use_tool("axe", target)
		check(s.snapshot() == before, "stale axe cannot plant")
	check(s.item_count("wood") == 6 and s.item_count("sapling") == 2, "renewal and saw bonus preserved")

func test_livestock_tools() -> void:
	var s := GameState.new()
	var targets := [7, 12, 13, 14, 15, 16, 17, 18, 32,33]
	s.add_item("wood", 24)
	for target in targets:
		if not s.animal_owned(target):
			assert_context(s, target, "build")
			wrong_tools(s, target, ["build"])
			var cost: int = GameState.LIVESTOCK[target].wood
			var wood := s.item_count("wood")
			s.use_tool("build", target)
			check(s.animal_owned(target) and s.item_count("wood") == wood - cost, "build pen consumes exact wood")
		assert_context(s, target, "feed")
		wrong_tools(s, target, ["feed"])
		s.add_item("feed", 2)
		var feed := s.item_count("feed")
		s.use_tool("feed", target)
		var feed_cost: int = 1 if target == 7 else int(GameState.LIVESTOCK[target].feed)
		check(s.animal_state(target) == GameState.CowState.PROCESSING and s.item_count("feed") == feed - feed_cost, "feed exactly once")
		assert_context(s, target, "hand")
		wrong_tools(s, target, [])
	s.tick(GameState.production_real_seconds(14.0))
	s.sleep_until_morning()
	for target in targets:
		assert_context(s, target, "collect")
		wrong_tools(s, target, ["collect"])
		s.use_tool("collect", target)
		assert_context(s, target, "feed")
		var product: String = "milk" if target == 7 else GameState.LIVESTOCK[target].product
		var quantity: int = 1 if target == 7 else GameState.LIVESTOCK[target]["yield"]
		check(s.item_count(product) == quantity, "normal production yield preserved")
		var before := s.snapshot()
		s.use_tool("collect", target)
		check(s.snapshot() == before, "stale collect can't feed")
	check(s.item_count("manure") == 11, "manure outputs preserved")

func test_station_tools() -> void:
	var s := GameState.new()
	for target in [4, 5, 19, 20, -1, 29, 100]:
		assert_context(s, target, "hand")
		wrong_tools(s, target, [])
	assert_context(s, 6, "mill")
	s.add_item("carrot", 2)
	s.add_item("separator", 1)
	wrong_tools(s, 6, ["mill"])
	s.use_tool("mill", 6)
	check(s.carrots == 1 and s.item_count("feed") == 3, "mill with separator consumes carrot and yields feed")
	s.add_item("wood", 4)
	s.add_item("manure", 2)
	assert_context(s, 10, "build")
	wrong_tools(s, 10, ["build"])
	s.use_tool("build", 10)
	assert_context(s, 10, "compost")
	wrong_tools(s, 10, ["compost"])
	check(s.compost_built and s.item_count("wood") == 2 and s.item_count("manure") == 2, "build cannot produce compost")
	s.use_tool("compost", 10)
	check(s.item_count("manure") == 1 and s.item_count("compost") == 1, "compost conversion")
	assert_context(s, 11, "build")
	wrong_tools(s, 11, ["build"])
	s.use_tool("build", 11)
	assert_context(s, 11, "hand")
	wrong_tools(s, 11, [])
	check(s.barn_upgraded and s.item_count("wood") == 0, "barn upgrades once")

func test_resource_and_capacity_guards() -> void:
	var s := GameState.new()
	var before := s.snapshot()
	s.use_tool("feed", 7)
	s.use_tool("mill", 6)
	s.use_tool("build", 10)
	s.use_tool("build", 11)
	s.use_tool("build", 18)
	check(s.snapshot() == before, "missing inputs deny all actions")
	s.remove_item("carrot_seed", 4)
	s.remove_item("sapling", 2)
	before = s.snapshot()
	s.use_tool("seed", 0)
	s.use_tool("sapling", 8)
	check(s.snapshot() == before, "missing seed/sapling")
	var cap := GameState.new()
	cap.add_item("carrot", GameState.MAX_ITEM_COUNT)
	cap.use_tool("seed", 0)
	cap.use_tool("water", 0)
	cap.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	before = cap.snapshot()
	cap.use_tool("sickle", 0)
	check(cap.snapshot() == before and cap.harvest_ready(0), "crop capacity retains harvest")
	cap.use_tool("sapling", 8)
	cap.tick(GameState.production_real_seconds(10.0))
	cap.add_item("wood", GameState.MAX_ITEM_COUNT - 1)
	before = cap.snapshot()
	cap.use_tool("axe", 8)
	check(cap.snapshot() == before and cap.harvest_ready(8), "forestry capacity retains tree")
	cap.add_item("feed", 1)
	cap.use_tool("feed", 7)
	cap.tick(GameState.production_real_seconds(6.0))
	cap.add_item("manure", GameState.MAX_ITEM_COUNT)
	before = cap.snapshot()
	cap.use_tool("collect", 7)
	check(cap.snapshot() == before and cap.harvest_ready(7), "manure capacity protects milk harvest atomically")
	cap.add_item("feed", GameState.MAX_ITEM_COUNT - 1)
	before = cap.snapshot()
	cap.use_tool("mill", 6)
	check(cap.snapshot() == before, "feed cap protects carrot")
	cap.use_tool("build", 10)
	cap.add_item("compost", GameState.MAX_ITEM_COUNT)
	before = cap.snapshot()
	cap.use_tool("compost", 10)
	check(cap.snapshot() == before, "compost cap protects manure")

func test_contextual_hand() -> void:
	var s := GameState.new()
	var legacy := GameState.new()
	for target in [4, 0, 0, 8, 9, 6, 7, 12, 13, 10, 11]:
		check(s.use_tool("hand", target) == legacy.perform_action(target) and s.snapshot() == legacy.snapshot(), "hand matches legacy on %d" % target)
	s.tick(GameState.production_real_seconds(14.0))
	legacy.tick(GameState.production_real_seconds(14.0))
	for target in [0, 8, 9, 10, 11, 13, 6, 7, 12, 5, 19, 20, -1]:
		check(s.use_tool("hand", target) == legacy.perform_action(target) and s.snapshot() == legacy.snapshot(), "hand matches legacy post-growth on %d" % target)
