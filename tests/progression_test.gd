extends SceneTree
## Verify all 8 livestock and industry upgrades are obtainable from an
## untouched starting farm without granting items or coins through debug APIs.
const GameState = preload("res://scripts/game_state.gd")
var failures := 0
func _initialize() -> void:
	var s := GameState.new()
	for cycle in range(5):
		s.sleep_until_morning()
		s.perform_action(8)
		s.perform_action(9)
		s.tick(GameState.production_real_seconds(10.0))
		s.perform_action(8)
		s.perform_action(9)
	check(s.item_count("wood") == 20, "renewable forestry yields all facility materials")
	s.sleep_until_morning()
	for target in range(12, 19):
		if not s.animal_owned(target):
			s.perform_action(target)
		check(s.animal_owned(target), "unlocked animal %d" % target)
	s.perform_action(10)
	s.perform_action(11)
	check(s.compost_built and s.barn_upgraded and s.item_count("wood") == 0, "all facilities built exclusively from harvested wood")
	# Four starting seeds, then purchase a fifth using the starting money.
	s.sleep_until_morning()
	for i in range(4):
		s.perform_action(i)
		if s.crop_states[i] == GameState.CropState.PLANTED:
			s.perform_action(i)
	s.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	for i in range(4):
		s.perform_action(i)
		s.perform_action(6)
	s.perform_action(4)
	s.perform_action(0)
	s.perform_action(0)
	s.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	s.perform_action(0)
	s.perform_action(6)
	check(s.item_count("feed") == 10 and s.coins == GameState.START_COINS-GameState.SEED_PRICE, "feed all 8 species within starter budget")
	s.sleep_until_morning()
	s.perform_action(7)
	for target in range(12, 19):
		s.perform_action(target)
		check(s.animal_state(target) == GameState.CowState.PROCESSING, "animal was fed: %d" % target)
	check(s.item_count("feed") == 0, "all feed consumed exactly")
	s.tick(GameState.production_real_seconds(14.0))
	s.perform_action(7)
	for target in range(12, 19):
		s.perform_action(target)
		var spec: Dictionary = GameState.LIVESTOCK[target]
		check(s.item_count(spec.product) == int(spec["yield"]) + 1, "received upgraded product %d" % target)
	check(s.item_count("milk") == 2 and s.item_count("manure") == 9, "cow and manure yields")
	s.perform_action(10)
	s.perform_action(5)
	check(s.coins > 200 and s.item_count("compost") == 1, "profitable operation funds expansion and retains compost")
	s.perform_action(4)
	s.perform_action(0)
	s.fertilize_plot(0)
	s.perform_action(0)
	s.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	s.perform_action(0)
	check(s.carrots == 2, "continued renewable farm production")
	if failures == 0:
		print("PROGRESSION TEST PASS: untouched starter farm unlocked, fed and collected all 8 animals; all facilities built, profitable sale and fertilized crop.")
		quit(0)
	else:
		quit(1)
func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", detail)
