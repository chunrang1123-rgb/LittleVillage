extends SceneTree

const GameState := preload("res://scripts/game_state.gd")
var failures := 0

func _initialize() -> void:
	test_calendar_and_rain()
	test_sleep()
	test_special_harvests()
	test_orders()
	test_schema()
	if failures == 0:
		print("CALENDAR ORDERS TEST PASS: repeating seasonal weather, rain watering, exact sleep simulation, all four special crops, eight atomic one-time contracts, versioned migration and corrupt-save rejection.")
		quit(0)
	else:
		printerr("CALENDAR ORDERS TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func test_calendar_and_rain() -> void:
	var s := GameState.new()
	check(s.day == 1 and s.season_name() == "Spring" and s.season_day() == 1 and s.weather_name() == "Clear", "initial calendar")
	var weather_patterns := [
		["Clear", "Rain", "Clear", "Wind", "Rain", "Clear", "Wind"],
		["Clear", "Clear", "Rain", "Wind", "Clear", "Rain", "Clear"],
		["Wind", "Clear", "Rain", "Wind", "Clear", "Wind", "Rain"],
		["Snow", "Clear", "Snow", "Wind", "Snow", "Clear", "Snow"]
	]
	var seasons := ["Spring", "Summer", "Autumn", "Winter"]
	for d in range(1, 225):
		s.day = d
		var expected_season := floori(float((d - 1) % 112) / 28.0)
		var expected_day := (d - 1) % 28 + 1
		check(s.season_name() == seasons[expected_season] and s.season_day() == expected_day and s.weather_name() == weather_patterns[expected_season][(expected_day - 1) % 7], "day %d deterministic calendar" % d)
	s.day = 1
	s.minute_of_day = 1400
	s.perform_action(0)
	s.perform_action(1)
	s.perform_action(1)
	check(s.crop_states[0] == GameState.CropState.PLANTED and s.crop_states[1] == GameState.CropState.WATERED, "clear weather needs water")
	s.tick(GameState.production_real_seconds(5.0))
	check(s.day == 1 and s.minute_of_day == 10 and s.weather_name() == "Clear", "midnight remains prior lifestyle day")
	s.tick(110.0)
	check(s.day == 2 and s.minute_of_day == 360 and s.weather_name() == "Rain" and s.auto_sleep_serial == 1, "02:00 forced sleep reaches rainy morning")
	check(s.crop_states[1] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[1],GameState.GROW_SECONDS-40.0) and s.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[0], GameState.GROW_SECONDS), "existing production advances, rain-watered crop gets full timer")
	s.perform_action(2)
	check(s.crop_states[2] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[2], GameState.GROW_SECONDS), "rainy planting auto-waters")
	s.tick(GameState.production_real_seconds(1.0))
	check(is_equal_approx(s.crop_timers[0], GameState.GROW_SECONDS-1.0) and is_equal_approx(s.crop_timers[2], GameState.GROW_SECONDS-1.0), "subsequent growth progresses")
	var restored := GameState.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(s.snapshot()))), "calendar roundtrip")
	check(restored.day == 2 and restored.season_name() == "Spring" and restored.season_day() == 2 and restored.weather_name() == "Rain", "derived weather restored from day only")

func test_sleep() -> void:
	var s := GameState.new()
	s.perform_action(0)
	s.perform_action(0)
	s.perform_action(1)
	s.perform_action(8)
	s.add_item("feed", 2)
	s.perform_action(7)
	s.perform_action(12)
	s.tick(GameState.production_real_seconds(0.05))
	var inventory_before: Dictionary = s.snapshot().inventory
	s.sleep_until_morning()
	check(s.day == 2 and s.minute_of_day == 360 and s.snapshot().clock_fraction == 0.0 and s.time_text() == "D2 06:00", "sleep advances to exact next morning")
	check(s.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[0],GameState.GROW_SECONDS-144.0) and s.crop_states[1] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[1], GameState.GROW_SECONDS), "sleep advances crop growth and applies rain afterwards")
	check(s.tree_states[0] == GameState.TreeState.MATURE and s.cow_state == GameState.CowState.READY and s.animal_state(12) == GameState.CowState.READY, "sleep advances forestry and all animals")
	check(s.snapshot().inventory == inventory_before, "sleep doesn't collect any rewards or gift resources")
	s.sleep_until_morning()
	check(s.day == 3 and s.crop_states[1] == GameState.CropState.WATERED and is_equal_approx(s.crop_timers[1],GameState.GROW_SECONDS-144.0) and s.cow_state == GameState.CowState.READY and s.snapshot().inventory == inventory_before, "second sleep keeps reward claims and advances prior rainy crop")
	s.day = GameState.MAX_DAY
	var before := s.snapshot()
	s.sleep_until_morning()
	check(s.snapshot() == before, "calendar limit refuses sleep atomically")

func harvest_plot(s, i: int) -> void:
	s.perform_action(i)
	if s.crop_states[i] == GameState.CropState.PLANTED:
		s.perform_action(i)
	for j in range(3): s.sleep_until_morning()
	s.perform_action(i)

func test_special_harvests() -> void:
	var days := [2, 30, 57, 86]
	var ids := ["rainroot", "sunfruit", "amber_carrot", "frost_carrot"]
	var prices := [420, 440, 470, 500]
	for i in range(days.size()):
		var s := GameState.new()
		s.day = days[i]
		harvest_plot(s, 0)
		check(s.carrots == 1 and s.item_count(ids[i]) == 1, "seasonal bonus with regular carrot: " + ids[i])
		s.perform_action(0)
		check(s.item_count(ids[i]) == 1, "no duplicate bonus: " + ids[i])
		s.perform_action(5)
		check(s.coins == GameState.START_COINS + GameState.CROP_PRICE + prices[i] and s.item_count(ids[i]) == 0 and s.carrots == 0, "special sale price: " + ids[i])
		check(GameState.SPECIAL_CROPS[ids[i]] == prices[i], "special catalog price: " + ids[i])
	for d in [1, 4, 31, 58, 85]:
		var s := GameState.new()
		s.day = d
		harvest_plot(s, 0)
		check(s.carrots == 1, "regular crop on nonmatching weather")
		for id in ids:
			check(s.item_count(id) == 0, "no bonus on day %d for %s" % [d, id])

	# Crop planted on a clear day, harvested on a rainy day: harvest day governs bonus.
	var crossing := GameState.new()
	crossing.day = 3
	crossing.perform_action(0)
	crossing.perform_action(0)
	for j in range(3): crossing.sleep_until_morning()
	# Next rainy morning (day 5), starting clear day 1 at a late hour: instead set the harvest day directly after growth to test harvest-time weather.
	crossing.day = 5
	crossing.perform_action(0)
	check(crossing.carrots == 1 and crossing.item_count("rainroot") == 1, "harvest-time calendar governs bonus")

	# Fertilizer and limited capacity do not multiply or partially grant specials.
	var capped := GameState.new()
	capped.day = 2
	capped.perform_action(0)
	capped.add_item("compost", 1)
	capped.fertilize_plot(0)
	for j in range(3): capped.sleep_until_morning()
	capped.add_item("rainroot", GameState.MAX_ITEM_COUNT)
	var before := capped.snapshot()
	capped.perform_action(0)
	check(capped.snapshot() == before and capped.crop_states[0] == GameState.CropState.RIPE and capped.fertilized[0], "bonus stack cap prevents entire harvest")
	capped.remove_item("rainroot", 1)
	capped.perform_action(0)
	check(capped.carrots == 2 and capped.item_count("rainroot") == GameState.MAX_ITEM_COUNT and not capped.fertilized[0], "retry grants two carrots and exactly one special")

func test_orders() -> void:
	var needs := [{"carrot": 2, "egg": 2}, {"milk": 2, "egg": 3}, {"wood": 4}, {"compost": 3, "wood": 2}, {"wool": 2, "goat_milk": 2}, {"duck_egg": 4, "angora_wool": 2}, {"alpaca_fiber": 4, "truffle": 2}, {"milk": 1, "egg": 1, "wool": 1, "goat_milk": 1, "duck_egg": 1, "angora_wool": 1, "alpaca_fiber": 1, "truffle": 1, "carrot": 2, "wood": 2}]
	var rewards := [1040,1080,520,490,1640,1510,2700,3550]
	check(GameState.ORDERS.size() == 8, "eight contracts")
	for index in range(8):
		var s := GameState.new()
		check(GameState.ORDERS[index].needs == needs[index] and GameState.ORDERS[index].reward == rewards[index], "contract %d defined correctly" % index)
		check(not s.order_available(index) and not s.order_completed(index), "initially unavailable contract %d" % index)
		var before := s.snapshot()
		s.complete_order(index)
		check(s.snapshot() == before, "missing ingredients fail atomically")
		for id in needs[index]:
			s.add_item(id, int(needs[index][id]) + 1)
		check(s.order_available(index), "available after collecting goods")
		s.complete_order(index)
		check(s.coins == GameState.START_COINS + rewards[index] and s.order_completed(index) and not s.order_available(index), "paid and completed exactly once")
		for id in needs[index]:
			check(s.item_count(id) == 1, "contract consumes only requested goods")
			s.add_item(id, int(needs[index][id]))
		before = s.snapshot()
		s.complete_order(index)
		check(s.snapshot() == before, "completed contract cannot repeat")
		var restored := GameState.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(before))), "completed contract JSON roundtrip")
		check(restored.order_completed(index) and not restored.order_available(index), "completed contract persists")
		restored.complete_order(index)
		check(restored.snapshot() == before, "reload cannot duplicate reward")

	var capped := GameState.new()
	capped.add_item("carrot", 2)
	capped.add_item("egg", 2)
	capped.coins = GameState.MAX_COINS - int(GameState.ORDERS[0].reward) + 1
	var before := capped.snapshot()
	capped.complete_order(0)
	check(capped.snapshot() == before and not capped.order_available(0), "coin cap refuses entire order")
	for invalid in [-1, 8, 100]:
		check(not capped.order_completed(invalid) and not capped.order_available(invalid), "invalid order query")
		capped.complete_order(invalid)
		check(capped.snapshot() == before, "invalid order claim")
	capped.coins -= 1
	check(capped.order_available(0), "exact coin headroom available")
	capped.complete_order(0)
	check(capped.coins == GameState.MAX_COINS and capped.order_completed(0), "exact cap accepted")

func test_schema() -> void:
	var s := GameState.new()
	s.add_item("wood", 6)
	s.complete_order(2)
	s.perform_action(13)
	s.add_item("feed", 1)
	s.perform_action(13)
	s.tick(GameState.production_real_seconds(1.0))
	var current := s.snapshot()
	check(current.schema_version == GameState.SCHEMA_VERSION and current.completed_orders == [2], "current completion payload")
	var copy := s.snapshot()
	copy.completed_orders.append(0)
	check(not s.order_completed(0), "snapshot completion array detached")
	var restored := GameState.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(current))) and restored.snapshot() == current, "current exact roundtrip")
	for value in [null, {}, [2, 2], [-1], [8], [1.5], [true], ["2"], [0, 1, 2, 3, 4, 5, 6, 7, 0]]:
		var invalid := current.duplicate(true)
		invalid.completed_orders = value
		check_rejected(s, invalid, "malformed completed_orders: " + str(value))
	var bad := current.duplicate(true)
	bad.erase("completed_orders")
	check_rejected(s, bad, "current missing completed_orders")
	bad = current.duplicate(true)
	bad.schema_version = GameState.SCHEMA_VERSION + 1
	check_rejected(s, bad, "future schema")
	bad = current.duplicate(true)
	bad.erase("mine")
	bad.erase("crop_care")
	bad.erase("life")
	bad.erase("career")
	bad.erase("kitchen")
	bad.erase("fishing")
	bad.schema_version = 3
	bad.industry.livestock.erase("32")
	bad.industry.livestock.erase("33")
	bad.erase("crop_ids")
	bad.erase("selected_crop")
	bad.erase("progress")
	bad.erase("seasonal_claims")
	bad.erase("vitals")
	bad.erase("tilled")
	bad.erase("forage_claims")
	bad.crop_states = bad.crop_states.slice(0, 4)
	bad.crop_timers = bad.crop_timers.slice(0, 4)
	bad.industry.fertilized = bad.industry.fertilized.slice(0, 4)
	check_rejected(s, bad, "schema3 unexpected completed_orders")
	bad.erase("mine")
	bad.erase("completed_orders")
	check(restored.restore(bad) and restored.snapshot().completed_orders == [] and restored.animal_owned(13) and restored.animal_state(13) == GameState.CowState.PROCESSING and is_equal_approx(restored.animal_timer(13), 8.0), "schema3 migration preserves livestock state and empty contract history")
	var corrupt_v3 := bad.duplicate(true)
	corrupt_v3.industry.livestock["13"].timer = 0.0
	check_rejected(restored, corrupt_v3, "legacy schema3 retains livestock consistency validation")
	var v2 := bad.duplicate(true)
	v2.erase("crop_care")
	v2.erase("kitchen")
	v2.erase("fishing")
	v2.schema_version = 2
	v2.industry.erase("livestock")
	check(restored.restore(v2) and not restored.animal_owned(13) and restored.animal_owned(12) and restored.snapshot().completed_orders == [], "schema2 migration default livestock and orders")
	var v1 := v2.duplicate(true)
	v1.erase("crop_care")
	v1.erase("kitchen")
	v1.erase("fishing")
	v1.erase("schema_version")
	v1.erase("industry")
	v1.inventory.erase("sapling")
	check(restored.restore(v1) and restored.item_count("sapling") == 2 and restored.snapshot().completed_orders == [], "schema1 migration grants only historical saplings and empty orders")

func check_rejected(s, data: Dictionary, label: String) -> void:
	var before: Dictionary = s.snapshot()
	check(not s.restore(data) and s.snapshot() == before, label + " rejected atomically")
