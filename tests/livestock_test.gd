extends SceneTree

const GameState := preload("res://scripts/game_state.gd")
var failures := 0

func _initialize() -> void:
	test_all_species()
	test_atomicity()
	test_migrations_and_validation()
	if failures == 0:
		print("LIVESTOCK TEST PASS: 10 species including cow, unique products/costs/timers, pens, independent production, upgrades, combined sales, capacity guards, v1/v2/v3 migrations and current schema restoration.")
		quit(0)
	else:
		printerr("LIVESTOCK TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func test_all_species() -> void:
	var s := GameState.new()
	var expected := [
		["egg", 95, 1, 4.0, 2, 1, 0],
		["wool", 330, 1, 9.0, 1, 1, 2],
		["goat_milk", 300, 1, 7.0, 1, 1, 2],
		["duck_egg", 115, 1, 6.0, 2, 1, 2],
		["angora_wool", 350, 1, 8.0, 1, 1, 2],
		["alpaca_fiber", 250, 2, 12.0, 2, 1, 4],
		["truffle", 540, 2, 14.0, 1, 2, 4],
		["silkie_egg",150,1,8.0,2,1,2],
		["pheasant_egg",220,1,10.0,1,1,4],
	]
	check(GameState.LIVESTOCK.size() == 9, "nine additions to existing cow")
	check(s.animal_owned(7) and s.animal_owned(12), "cow and chicken initially owned")
	var wood_total := 0
	var feed_total := 0
	var manure_total := 0
	for i in range(expected.size()):
		var target: int = GameState.LIVESTOCK.keys()[i]
		var spec: Dictionary = GameState.LIVESTOCK[target]
		var values := [spec.product, spec.price, spec.feed, spec.seconds, spec["yield"], spec.manure, spec.wood]
		check(values == expected[i], "catalog exact " + str(target))
		wood_total += int(spec.wood)
		feed_total += int(spec.feed)
		manure_total += int(spec.manure)
		check(s.animal_owned(target) == (target == 12), "initial ownership " + str(target))
		check(s.animal_state(target) == GameState.CowState.HUNGRY and s.animal_timer(target) == 0.0, "initial state " + str(target))
	check(s.add_item("wood", wood_total) and s.add_item("feed", feed_total + 1), "stock for production including cow")
	var remaining_wood := wood_total
	for target in GameState.LIVESTOCK.keys().slice(1):
		check(s.action_hint(target).contains("wood"), "locked pen hint")
		var cost: int = GameState.LIVESTOCK[target].wood
		s.perform_action(target)
		remaining_wood -= cost
		check(s.animal_owned(target) and s.item_count("wood") == remaining_wood, "pen built once " + str(target))
		check(s.item_count("feed") == feed_total + 1 and s.animal_state(target) == 0, "construction does not feed animal")
	# Cow retains its existing path, alongside the new animals.
	s.sleep_until_morning()
	s.perform_action(7)
	for target in GameState.LIVESTOCK:
		var before_wood := s.item_count("wood")
		s.perform_action(target)
		var after_feed := s.item_count("feed")
		s.perform_action(target)
		check(s.animal_state(target) == 1 and s.animal_timer(target) == GameState.LIVESTOCK[target].seconds, "feeding " + str(target))
		check(s.item_count("feed") == after_feed and s.item_count("wood") == before_wood, "no repeated consumption")
	check(s.item_count("feed") == 0 and s.cow_state == 1, "total feed cost including cow")
	s.tick(GameState.production_real_seconds(4.0))
	check(s.animal_state(12) == 2 and s.animal_state(15) == 1 and s.animal_timer(15) == 2.0 and s.animal_state(18) == 1 and s.animal_timer(18) == 10.0, "independent timers")
	s.tick(GameState.production_real_seconds(2.0))
	check(s.animal_state(15) == 2 and s.cow_state == 2 and s.animal_state(13) == 1, "duck and cow ready before sheep")
	s.tick(GameState.production_real_seconds(8.0))
	for target in GameState.LIVESTOCK:
		var spec: Dictionary = GameState.LIVESTOCK[target]
		check(s.animal_state(target) == 2 and s.animal_timer(target) == 0.0, "ready " + str(target))
		s.perform_action(target)
		check(s.item_count(spec.product) == spec["yield"] and s.animal_state(target) == 0, "collected " + str(spec.product))
		var collected := s.snapshot()
		s.perform_action(target)
		check(s.snapshot() == collected, "no duplicate reward " + str(target))
	s.perform_action(7)
	check(s.item_count("milk") == 1 and s.cow_state == 0 and s.item_count("manure") == manure_total + 1, "all ordinary yields")
	# One common barn upgrade increases all product yields, not manure.
	s.sleep_until_morning()
	s.add_item("wood", 2)
	s.perform_action(11)
	check(s.barn_upgraded and s.item_count("wood") == 0, "barn upgrade")
	s.add_item("feed", feed_total + 1)
	for target in GameState.LIVESTOCK:
		s.perform_action(target)
	s.perform_action(7)
	s.tick(GameState.production_real_seconds(14.0))
	for target in GameState.LIVESTOCK:
		var spec: Dictionary = GameState.LIVESTOCK[target]
		s.perform_action(target)
		check(s.item_count(spec.product) == int(spec["yield"]) * 2 + 1, "upgraded yield " + str(target))
	s.perform_action(7)
	check(s.item_count("milk") == 3 and s.item_count("manure") == (manure_total + 1) * 2, "cow and manure unchanged")
	# One combined sale includes every product, but never inputs.
	s.add_item("carrot", 2)
	s.add_item("wood", 1)
	s.add_item("feed", 3)
	s.add_item("compost", 1)
	var expected_sale := 2 * 300 + 3 * 270 + 100
	for spec in GameState.LIVESTOCK.values():
		expected_sale += (int(spec["yield"]) * 2 + 1) * int(spec.price)
	var prior_coins := s.coins
	s.perform_action(5)
	s.perform_action(5)
	check(s.coins == prior_coins + expected_sale, "all products sold at catalog price exactly once")
	for spec in GameState.LIVESTOCK.values():
		check(s.item_count(spec.product) == 0, "sold " + str(spec.product))
	check(s.carrots == 0 and s.item_count("milk") == 0 and s.item_count("wood") == 0, "legacy goods sold too")
	check(s.item_count("feed") == 3 and s.item_count("manure") == (manure_total + 1) * 2 and s.item_count("compost") == 1 and s.item_count("sapling") == 2, "inputs never sold")

func test_atomicity() -> void:
	var s := GameState.new()
	s.add_item("feed", 1)
	var before := s.snapshot()
	s.perform_action(13)
	check(s.snapshot() == before and not s.animal_owned(13), "insufficient wood cannot acquire pen")
	s.perform_action(-1)
	s.perform_action(19)
	check(s.snapshot() == before and not s.animal_owned(19) and s.animal_state(-1) == -1 and s.animal_timer(19) == 0.0, "invalid target defense")
	s.perform_action(12)
	s.tick(GameState.production_real_seconds(4.0))
	s.add_item("egg", GameState.MAX_ITEM_COUNT - 1)
	before = s.snapshot()
	s.perform_action(12)
	check(s.snapshot() == before and s.animal_state(12) == 2, "egg capacity denies full harvest and keeps reward ready")
	s.remove_item("egg", 1)
	s.add_item("manure", GameState.MAX_ITEM_COUNT)
	before = s.snapshot()
	s.perform_action(12)
	check(s.snapshot() == before, "manure capacity denies egg output")
	s.remove_item("manure", 1)
	s.perform_action(12)
	check(s.item_count("egg") == GameState.MAX_ITEM_COUNT and s.item_count("manure") == GameState.MAX_ITEM_COUNT and s.animal_state(12) == 0, "harvest retries safely")
	s.coins = GameState.MAX_COINS
	before = s.snapshot()
	s.perform_action(5)
	check(s.snapshot() == before, "coin capacity rejects new product sale")
	var full := GameState.new()
	full.add_item("feed", 1)
	full.perform_action(12)
	full.tick(GameState.production_real_seconds(4.0))
	for i in range(GameState.MAX_ITEM_TYPES - 3):
		full.add_item("item_%d" % i, 1)
	before = full.snapshot()
	full.perform_action(12)
	check(full.snapshot() == before, "two product types require available slots without partial reward")
	var pig := GameState.new()
	pig.add_item("wood", 4)
	pig.add_item("feed", 1)
	pig.perform_action(18)
	before = pig.snapshot()
	pig.perform_action(18)
	check(pig.snapshot() == before, "two-feed animal never consumes partial input")

func test_migrations_and_validation() -> void:
	var source := GameState.new()
	source.add_item("wood", 2)
	source.add_item("feed", 4)
	source.perform_action(13)
	source.perform_action(12)
	source.perform_action(13)
	source.perform_action(7)
	source.tick(GameState.production_real_seconds(4.0))
	var current := source.snapshot()
	var v3 := current.duplicate(true)
	v3.erase("crop_care")
	v3.erase("life")
	v3.erase("career")
	v3.erase("kitchen")
	v3.erase("fishing")
	v3.schema_version = 3
	v3.industry.livestock.erase("32")
	v3.industry.livestock.erase("33")
	v3.erase("crop_ids")
	v3.erase("selected_crop")
	v3.erase("progress")
	v3.erase("seasonal_claims")
	v3.erase("vitals")
	v3.erase("tilled")
	v3.erase("forage_claims")
	v3.crop_states = v3.crop_states.slice(0, 4)
	v3.crop_timers = v3.crop_timers.slice(0, 4)
	v3.industry.fertilized = v3.industry.fertilized.slice(0, 4)
	v3.erase("mine")
	v3.erase("completed_orders")
	var v2 := v3.duplicate(true)
	v2.erase("crop_care")
	v2.erase("kitchen")
	v2.erase("fishing")
	v2.schema_version = 2
	v2.industry.erase("livestock")
	v2.inventory["sapling"] = 1
	var migrated := GameState.new()
	migrated.add_item("wood", 4)
	migrated.perform_action(18)
	check(migrated.restore(v2), "schema2 restored")
	check(migrated.animal_owned(12) and not migrated.animal_owned(13) and not migrated.animal_owned(18) and migrated.animal_state(12) == 0, "v2 defaults ownership and timers")
	check(migrated.item_count("sapling") == 1 and migrated.item_count("feed") == source.item_count("feed"), "v2 no inventory grants")
	check(migrated.cow_state == source.cow_state and is_equal_approx(migrated.cow_timer, source.cow_timer), "v2 existing cow preserved")
	check(migrated.snapshot().schema_version == GameState.SCHEMA_VERSION, "migration re-saves current schema")
	var v1 := v2.duplicate(true)
	v1.erase("crop_care")
	v1.erase("kitchen")
	v1.erase("fishing")
	v1.erase("schema_version")
	v1.erase("industry")
	v1.inventory.erase("sapling")
	check(migrated.restore(v1) and migrated.item_count("sapling") == 2 and migrated.animal_owned(12), "schema-less v1 preserved old sapling migration")
	check(migrated.restore(v1) and migrated.item_count("sapling") == 2, "v1 reload does not accumulate grants")
	var json_data: Dictionary = JSON.parse_string(JSON.stringify(v3))
	check(migrated.restore(json_data), "v3 JSON migration")
	var expected := current.duplicate(true)
	expected.erase("life")
	expected.erase("career")
	expected.vitals = GameState.Vitals.new().snapshot()
	expected.tilled.fill(true)
	check(migrated.snapshot() == expected, "full v3 progress preserved during migration")
	json_data = JSON.parse_string(JSON.stringify(current))
	check(migrated.restore(json_data) and migrated.snapshot() == current, "exact full v4 snapshot restore")
	check(migrated.animal_state(12) == 2 and migrated.animal_state(13) == 1 and migrated.animal_timer(13) == 5.0 and not migrated.animal_owned(18), "ready/processing/locked restored")
	var bad := migrated.snapshot()
	bad.industry.erase("livestock")
	reject(migrated, bad, "current schema missing livestock")
	bad = migrated.snapshot()
	bad.industry.livestock.erase("17")
	reject(migrated, bad, "missing animal")
	bad = migrated.snapshot()
	bad.industry.livestock["19"] = {"owned": false, "state": 0, "timer": 0}
	reject(migrated, bad, "extra animal")
	bad = migrated.snapshot()
	bad.industry.livestock["12"].owned = false
	reject(migrated, bad, "starter chicken cannot be unowned")
	bad = migrated.snapshot()
	bad.industry.livestock["13"].timer = 0.0
	reject(migrated, bad, "processing with zero timer")
	bad = migrated.snapshot()
	bad.industry.livestock["13"].timer = 10.0
	reject(migrated, bad, "timer above own species maximum")
	bad = migrated.snapshot()
	bad.industry.livestock["12"].timer = 1.0
	reject(migrated, bad, "ready with timer")
	bad = migrated.snapshot()
	bad.industry.livestock["18"].state = 2
	reject(migrated, bad, "unowned ready animal")
	bad = migrated.snapshot()
	bad.industry.livestock["17"].owned = 1
	reject(migrated, bad, "non-bool ownership")
	bad = migrated.snapshot()
	bad.industry.livestock["13"].state = 1.5
	reject(migrated, bad, "non-integer status")
	bad = migrated.snapshot()
	bad.industry.livestock["13"].erase("timer")
	reject(migrated, bad, "missing timer")
	bad = migrated.snapshot()
	bad.erase("crop_care")
	bad.erase("life")
	bad.erase("career")
	bad.erase("kitchen")
	bad.erase("fishing")
	bad.schema_version = 2
	bad.erase("mine")
	bad.erase("completed_orders")
	reject(migrated, bad, "livestock fields mislabeled schema2")

func reject(state, snapshot: Dictionary, description: String) -> void:
	var before: Dictionary = state.snapshot()
	check(not state.restore(snapshot) and state.snapshot() == before, description + " rejected atomically")
