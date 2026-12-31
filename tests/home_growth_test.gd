extends SceneTree

const State := preload("res://scripts/game_state.gd")
const Save := preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	test_expansion()
	test_rest()
	test_saves()
	if failures == 0:
		print("HOME GROWTH PASS: voluntary upgrades, atomic payments, rest, v10 saves, ranch preservation and invalid data.")
	else:
		printerr("HOME GROWTH FAIL: ", failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

func refuse(s: State, description: String) -> void:
	var before := s.snapshot()
	var level := s.home_level
	check(not s.home_offer().can_upgrade, description + " in preview")
	check(not s.upgrade_home().is_empty(), description + " gives feedback")
	check(s.snapshot() == before and s.home_level == level, description + " preserves state")

func test_expansion() -> void:
	var s := State.new()
	check(s.home_level == 1 and not s.snapshot().has("home_level"), "initial home omitted from save")
	check(s.home_offer() == {
		"from_label":"오두막", "to_label":"산골집", "wood":6, "iron":0, "coins":800,
		"can_upgrade":false, "maxed":false, "rest_bonus":0, "next_rest_bonus":5,
	}, "starter offer")
	s.coins = 800
	s.add_item("wood", 5)
	refuse(s, "one wood short")
	s.add_item("wood", 1)
	var quote := s.home_offer()
	check(quote.can_upgrade and s.home_level == 1, "affording or viewing a home does not expand it")
	quote.coins = 0
	s.coins -= 1
	refuse(s, "stale or modified quote")
	s.coins += 1
	s.vitals.stamina = 0
	check(s.upgrade_home().contains("산골집") and s.home_level == 2, "first expansion without quests or stamina")
	check(s.coins == 0 and s.item_count("wood") == 0 and s.vitals.stamina == 0, "first exact payment")
	refuse(s, "immediate second click without funds")
	s.coins = 3200
	s.add_item("wood", 14)
	s.add_item("iron", 2)
	refuse(s, "insufficient iron preserves all wood")
	s.add_item("iron", 1)
	s.remove_item("wood", 1)
	refuse(s, "insufficient wood preserves all iron")
	s.add_item("wood", 1)
	s.coins -= 1
	refuse(s, "second expansion one won short")
	s.coins += 1
	check(s.home_offer() == {
		"from_label":"산골집", "to_label":"너른 한옥", "wood":14, "iron":3, "coins":3200,
		"can_upgrade":true, "maxed":false, "rest_bonus":5, "next_rest_bonus":10,
	}, "second offer")
	check(s.upgrade_home().contains("너른 한옥") and s.home_level == 3, "second expansion")
	check(s.coins == 0 and s.item_count("wood") == 0 and s.item_count("iron") == 0, "second exact payment")
	s.coins = 8000
	s.add_item("wood", 40)
	s.add_item("iron", 6)
	check(s.home_offer() == {
		"from_label":"너른 한옥", "to_label":"너른 한옥", "wood":0, "iron":0, "coins":0,
		"can_upgrade":false, "maxed":true, "rest_bonus":10, "next_rest_bonus":10,
	}, "maximum home offer")
	for i in range(3):
		refuse(s, "repeated clicks at maximum level")
	for level in [-1, 0, 4]:
		s.home_level = level
		refuse(s, "invalid runtime level")

func test_rest() -> void:
	var s := State.new()
	s.coins = 4000
	s.add_item("wood", 20)
	s.add_item("iron", 3)
	for level in [1, 2, 3]:
		if level > 1:
			s.upgrade_home()
		check(s.home_level == level, "one level per purchase even with surplus funds")
		var amount := 20 + 5 * (int(level) - 1)
		var start := s.minute_of_day
		s.vitals.stamina = 0
		s.vitals.health = 1
		s.vitals.mana = 0
		check(s.rest_at_home().contains("+%d" % amount), "rest text matches current home")
		check(s.minute_of_day == start + 60 and s.vitals.snapshot() == {"stamina":amount, "health":3, "mana":4}, "one-hour recovery")
		s.rest_outside()
		check(s.vitals.snapshot() == {"stamina":amount + 10, "health":3, "mana":4}, "outdoor rest unchanged")
		s.vitals.stamina = 95
		s.rest_at_home()
		check(s.vitals.stamina == State.Vitals.MAX_STAMINA, "recovery capped")
		s.sleep_until_morning()
		check(s.day == level + 1 and s.minute_of_day == State.WAKE_MINUTE, "normal dawn")
		check(s.vitals.snapshot() == State.Vitals.new().snapshot(), "morning refill unchanged")
	s.minute_of_day = State.FORCED_SLEEP_MINUTE - 60
	s.vitals.stamina = 0
	s.rest_at_home()
	check(s.day == 5 and s.minute_of_day == State.WAKE_MINUTE and s.auto_sleep_serial == 1, "late rest still triggers one dawn")
	check(s.vitals.stamina == State.Vitals.MAX_STAMINA and s.home_level == 3, "late rest preserves home and refill")

func reject(s: State, data: Dictionary, description: String) -> void:
	var before := s.snapshot()
	check(not s.restore(data) and s.snapshot() == before, description + " rejected before mutation")

func test_saves() -> void:
	var s := State.new()
	s.coins = 5000
	s.add_item("wood", 28)
	s.add_item("iron", 3)
	s.perform_action(11)
	s.housing_upgrade("coop")
	s.housing_buy(12)
	s.add_item("feed", 2)
	s.housing_feed(12)
	s.tick(State.production_real_seconds(1.0))
	var legacy := s.snapshot()
	check(not legacy.has("home_level") and legacy.industry.barn_upgraded and s.housing_level("coop") == 2, "legacy ranch fixture")
	var path := "user://home_growth_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var loaded := State.new()
	for level in [1, 2, 3]:
		if level > 1:
			s.upgrade_home()
		var saved := s.snapshot()
		check(saved.schema_version == 10 and saved.get("home_level", 1) == level, "optional v10 field")
		check(saved.industry == legacy.industry and saved.ranch_housing == legacy.ranch_housing, "home upgrades preserve ranch")
		check(Save.save_game(s, Vector2(100, 100), path).is_empty(), "save level %d" % level)
		var result := Save.load_game(loaded, path)
		check(result.ok and loaded.home_level == level and loaded.snapshot() == saved, "load level %d" % level)
	for suffix in ["", ".bak", ".tmp", ".rollback"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for value in [null, true, false, "2", [], {}, -1, 0, 1, 2.5, 4, INF, NAN]:
		var bad := legacy.duplicate(true)
		bad.home_level = value
		reject(loaded, bad, "invalid home value %s" % str(value))
	var v9 := State.new().snapshot()
	v9.schema_version = 9
	v9.erase("crop_care")
	check(State.new().restore(v9), "valid v9 fixture before adding home")
	for version in [null, "10", true, 9, 10.5, 11]:
		var bad := v9.duplicate(true)
		bad.home_level = 2
		bad.schema_version = version
		reject(loaded, bad, "home field on incompatible schema")
	var invalid_ranch := legacy.duplicate(true)
	invalid_ranch.home_level = 2
	invalid_ranch.ranch_housing.levels.coop = 3
	reject(loaded, invalid_ranch, "late failure after valid home")
	check(loaded.restore(legacy) and loaded.home_level == 1 and loaded.snapshot() == legacy, "legacy load resets just the home")
	check(loaded.housing_capacity("coop") == 8 and loaded.animal_count(12) == 2 and loaded.animal_members(12)[1].timer == 3.0, "expanded coop and production retained")
	loaded.upgrade_home()
	check(loaded.home_level == 2 and loaded.restore(v9) and loaded.home_level == 1, "pre-v10 save defaults to cottage")
