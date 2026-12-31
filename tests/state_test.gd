extends SceneTree

const GameState = preload("res://scripts/game_state.gd")
var failures := 0

func _initialize() -> void:
	var state := GameState.new()
	check(state.seeds == 4 and state.carrots == 0 and state.coins == GameState.START_COINS, "initial inventory and coins")
	check(state.day == 1 and state.minute_of_day == 360 and state.time_text() == "D1 06:00", "initial clock")
	check(not state.add_item("carrot", -1) and not state.remove_item("carrot_seed", 5), "invalid inventory counts")
	for i in range(4):
		state.perform_action(i)
	check(state.seeds == 0, "all four seeds planted")
	state.tick(GameState.production_real_seconds(20.0))
	check(state.crop_states[0] == GameState.CropState.PLANTED, "dry crops do not grow")
	for i in range(4):
		state.perform_action(i)
	state.tick(GameState.production_real_seconds(2.5))
	check(state.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(state.crop_timers[0], GameState.GROW_SECONDS - 2.5), "watering and growth")
	state.perform_action(0)
	check(state.carrots == 0, "premature harvest denied")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
	var restored := GameState.new()
	check(restored.restore(saved), "JSON roundtrip")
	check(restored.day == state.day and restored.minute_of_day == state.minute_of_day and restored.seeds == 0, "restored clock and inventory")
	check(restored.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(restored.crop_timers[0], GameState.GROW_SECONDS - 2.5), "restored crop timer")
	saved["coins"] = -1.0
	check(not restored.restore(saved) and restored.coins == GameState.START_COINS and restored.crop_states[0] == GameState.CropState.WATERED, "bad coins rejected atomically")
	saved["coins"] = float(GameState.START_COINS)
	saved["crop_timers"][0] = 0.0
	check(not restored.restore(saved), "inconsistent timer rejected")
	var detached := restored.snapshot()
	detached["crop_states"][0] = GameState.CropState.RIPE
	check(restored.crop_states[0] == GameState.CropState.WATERED, "detached snapshot")
	restored.tick(GameState.production_real_seconds(GameState.GROW_SECONDS - 2.5))
	for i in range(4):
		restored.perform_action(i)
		restored.perform_action(i)
	check(restored.carrots == 4 and restored.seeds == 0, "no duplicate harvest")
	var earned := 0
	for id in restored.sale_prices():
		earned += restored.item_count(id) * int(restored.sale_prices()[id])
	restored.perform_action(5)
	restored.perform_action(5)
	check(restored.coins == GameState.START_COINS + earned and restored.carrots == 0, "sale exactly once")
	restored.perform_action(4)
	check(restored.seeds == 1 and restored.coins == GameState.START_COINS + earned - GameState.SEED_PRICE, "buy")
	var capped := restored.snapshot()
	capped["coins"] = GameState.MAX_COINS
	capped["inventory"]["carrot"] = 1
	check(restored.restore(capped), "restore valid caps")
	restored.perform_action(5)
	check(restored.coins == GameState.MAX_COINS and restored.carrots == 1, "sale overflow rejected")
	restored.day = 1
	restored.minute_of_day = 1439
	restored.tick(GameState.production_real_seconds(0.1))
	check(restored.day == 1 and restored.minute_of_day == 0, "midnight rollover")
	restored.tick(GameState.production_real_seconds(-100.0))
	check(restored.day == 1 and restored.minute_of_day == 0, "negative tick ignored")
	if failures == 0:
		print("STATE TEST PASS: inventory, four plots, clock rollover, JSON round-trip, atomic rejection, capped sale.")
		quit(0)
	else:
		printerr("STATE TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
