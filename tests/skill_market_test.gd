extends SceneTree

const GameState := preload("res://scripts/game_state.gd")
var failures := 0

func _initialize() -> void:
	test_readiness()
	test_harvest_rewards()
	test_capacity()
	test_market()
	if failures == 0:
		print("SKILL MARKET TEST PASS: optional skill harvests, normal failure yields, independent upgraded and seasonal bonuses, stale reward and cap rejection, selective market, order preservation and malformed sale validation.")
		quit(0)
	else:
		printerr("SKILL MARKET TEST FAIL: ", failures)
		quit(1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func test_readiness() -> void:
	var s := GameState.new()
	for target in range(-2, 21):
		check(not s.harvest_ready(target), "initial target %d not ready" % target)
		var before := s.snapshot()
		s.skill_harvest(target, true)
		s.skill_harvest(target, false)
		check(s.snapshot() == before, "invalid or unavailable skill target %d side-effect free" % target)
	s.perform_action(0)
	s.perform_action(8)
	s.add_item("feed", 2)
	s.perform_action(7)
	s.perform_action(12)
	for target in [0, 7, 8, 12]:
		var before := s.snapshot()
		s.skill_harvest(target, true)
		check(not s.harvest_ready(target) and s.snapshot() == before, "immature target %d not claimable" % target)
	s.perform_action(0)
	s.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
	for target in [0, 7, 8, 12]:
		check(s.harvest_ready(target), "mature target %d claimable" % target)
	check(not s.harvest_ready(13), "locked animal not claimable")

func make_ready(target: int, upgraded: bool = false, seasonal: bool = false):
	var s := GameState.new()
	if upgraded:
		s.add_item("wood", 2)
		s.perform_action(11)
	if seasonal:
		s.day = 2
	if target >= 0 and target < 4:
		s.perform_action(target)
		if upgraded:
			s.add_item("compost", 1)
			s.fertilize_plot(target)
		if s.crop_states[target] == GameState.CropState.PLANTED:
			s.perform_action(target)
		s.sleep_until_morning()
		s.sleep_until_morning()
		s.sleep_until_morning()
		if seasonal:
			while s.weather_name() != "Rain" or s.season_name() != "Spring":
				s.sleep_until_morning()
	elif target == 8 or target == 9:
		s.perform_action(target)
		s.tick(GameState.production_real_seconds(GameState.TREE_SECONDS))
	else:
		if not s.animal_owned(target):
			s.add_item("wood", int(GameState.LIVESTOCK[target].wood))
			s.perform_action(target)
		s.add_item("feed", 2)
		s.perform_action(target)
		s.tick(GameState.production_real_seconds(14.0))
	return s

func test_harvest_rewards() -> void:
	var targets := [0, 1, 2, 3, 7, 8, 9, 12, 13, 14, 15, 16, 17, 18, 32, 33]
	for target in targets:
		for upgraded in [false, true]:
			var ordinary = make_ready(target, upgraded, true)
			var missed := GameState.new()
			var skilled := GameState.new()
			check(missed.restore(ordinary.snapshot()) and skilled.restore(ordinary.snapshot()), "clone ready target")
			check(ordinary.harvest_ready(target), "all harvest sources ready")
			var normal_msg: String = ordinary.perform_action(target)
			var failure_msg := missed.skill_harvest(target, false)
			check(normal_msg == failure_msg and missed.snapshot() == ordinary.snapshot(), "failed skill equals normal action %d" % target)
			var success_msg := skilled.skill_harvest(target, true)
			check(success_msg.contains("Skill bonus +1!") and not skilled.harvest_ready(target), "successful skill claims target %d" % target)
			var expected: Dictionary = ordinary.snapshot()
			var product := "carrot"
			if target == 7:
				product = "milk"
			elif target == 8 or target == 9:
				product = "wood"
			elif target >= 12:
				product = GameState.LIVESTOCK[target].product
			expected.inventory[product] += 1
			expected.vitals.mana -= GameState.SKILL_MANA_COST
			check(skilled.snapshot() == expected, "skill adds only one principal product %d upgraded=%s" % [target, upgraded])
			var before := skilled.snapshot()
			skilled.skill_harvest(target, true)
			skilled.skill_harvest(target, false)
			check(skilled.snapshot() == before, "no stale reward or next-cycle action %d" % target)

func test_capacity() -> void:
	# Each principal product allows normal harvest but not an extra unit.
	for target in [0, 7, 8, 12, 13, 14, 15, 16, 17, 18, 32, 33]:
		var s = make_ready(target, true, true)
		var baseline := GameState.new()
		baseline.restore(s.snapshot())
		baseline.perform_action(target)
		var product := "carrot"
		if target == 7:
			product = "milk"
		elif target == 8:
			product = "wood"
		elif target >= 12:
			product = GameState.LIVESTOCK[target].product
		var yield_qty := baseline.item_count(product) - s.item_count(product)
		s.add_item(product, GameState.MAX_ITEM_COUNT - yield_qty - s.item_count(product))
		var before: Dictionary = s.snapshot()
		var msg: String = s.skill_harvest(target, true)
		check(not msg.contains("Skill bonus") and s.snapshot() == before and s.harvest_ready(target), "bonus cap retains source %d" % target)
		s.skill_harvest(target, false)
		check(s.item_count(product) == GameState.MAX_ITEM_COUNT and not s.harvest_ready(target), "normal harvest retry succeeds %d" % target)
	# Companion output limits deny entire reward even if principal has room.
	var crop = make_ready(0, false, true)
	crop.add_item("rainroot", GameState.MAX_ITEM_COUNT)
	var before: Dictionary = crop.snapshot()
	crop.skill_harvest(0, true)
	check(crop.snapshot() == before, "seasonal bonus cap remains atomic with skill")
	var cow = make_ready(7)
	cow.add_item("manure", GameState.MAX_ITEM_COUNT)
	before = cow.snapshot()
	cow.skill_harvest(7, true)
	check(cow.snapshot() == before, "manure cap remains atomic")
	var tree = make_ready(8)
	tree.add_item("sapling", GameState.MAX_ITEM_COUNT - tree.item_count("sapling"))
	before = tree.snapshot()
	tree.skill_harvest(8, true)
	check(tree.snapshot() == before, "sapling cap remains atomic")

func test_market() -> void:
	var s := GameState.new()
	var expected := {"shiitake":420,"carrot":300,"milk":270,"wood":100,"egg":95,"wool":330,"goat_milk":300,"duck_egg":115,"angora_wool":350,"alpaca_fiber":250,"truffle":540,"rainroot":420,"sunfruit":440,"amber_carrot":470,"frost_carrot":500,"copper":180,"iron":240,"quartz":320,"springbell":380,"honeybean":420,"ember_pumpkin":550,"frostleaf":420,"moonroot":750,"potato":300,"corn":420,"buckwheat":420,"silkie_egg":150,"pheasant_egg":220}
	expected.merge({"fish_minnow":90, "fish_pale_chub":120, "fish_dark_chub":145, "fish_shiner":230, "fish_gudgeon":260, "fish_mountain_trout":320})
	expected.merge({"fish_crucian":115, "fish_carp":180, "fish_catfish":245, "fish_mandarin":355})
	expected.merge({"fish_mackerel":135, "fish_rockfish":165, "fish_flounder":265, "fish_black_porgy":380})
	expected.merge({"fish_red_bream": 310, "fish_yellowtail": 485, "fish_knifejaw": 375, "fish_blue_spot": 595, "fish_moonfin": 790, "fish_star": 1550})
	for id in GameState.TrailFood.ITEMS: expected[id]=GameState.TrailFood.ITEMS[id][1]
	expected.merge({"tomato":420, "cucumber":300, "pepper":420, "lettuce":180, "zucchini":300, "onion":420})
	expected.merge({"silver":390,"gold_ore":490,"jade":600,"obsidian":740})
	expected.merge({"fire_agate":880,"lava_opal":1080,"ember_ruby":1320,"inferno_gem":1640,"sun_core":2000})
	expected.merge({"snow_agate":880,"ice_opal":1080,"frost_sapphire":1320,"glacier_gem":1640,"moon_core":2000})
	check(s.sale_prices() == expected and expected.size() == 82, "all 82 sale goods and prices")
	var detached := s.sale_prices()
	detached["wood"] = 1
	check(s.sale_prices()["wood"] == 100, "catalog detached")
	for id in expected:
		s.add_item(id, 10)
	for id in ["feed", "manure", "compost"]:
		s.add_item(id, 10)
	var before := s.snapshot()
	for request in [{}, {"wood": 0}, {"wood": -1}, {"wood": 0.5}, {"wood": true}, {"wood": "1"}, {"wood": null}, {"wood": NAN}, {"wood": INF}, {"wood": -INF}, {"wood": 11}, {"wood": GameState.MAX_ITEM_COUNT + 1}, {"wood": 2, "carrot": 11}, {"carrot_seed": 1}, {"sapling": 1}, {"feed": 1}, {"manure": 1}, {"compost": 1}, {"wood": 1, "missing": 1}, {7: 1}, {&"wood": 1}]:
		s.sell_goods(request)
		check(s.snapshot() == before, "invalid request rejected: " + str(request))
	var msg := s.sell_goods({"carrot": 8.0, "egg": 8, "wood": 6, "amber_carrot": 2})
	var earned := 8 * 300 + 8 * 95 + 6 * 100 + 2 * 470
	check(msg == "판매 완료 · +%d원" % earned and s.coins == GameState.START_COINS + earned, "selective sale exact payment and JSON whole-number input")
	check(s.carrots == 2 and s.item_count("egg") == 2 and s.item_count("wood") == 4 and s.item_count("amber_carrot") == 8, "exact requested quantities only")
	check(s.item_count("milk") == 10 and s.item_count("feed") == 10 and s.item_count("compost") == 10 and s.seeds == 4 and s.item_count("sapling") == 2, "unsold input and products preserved")
	check(s.order_available(0) and s.order_available(2), "selective sale preserves requested community goods")
	s.complete_order(0)
	s.complete_order(2)
	check(s.order_completed(0) and s.order_completed(2), "reserved goods still allow contracts")
	var total_sale := 0
	for id in s.sale_prices():
		total_sale += s.item_count(id) * s.sale_prices()[id]
	var old_coins := s.coins
	s.perform_action(5)
	check(s.coins == old_coins + total_sale, "legacy sell-all uses catalog")
	for id in expected:
		check(s.item_count(id) == 0, "sell-all clears product " + id)
	check(s.item_count("feed") == 10 and s.seeds == 4 and s.item_count("sapling") == 2, "sell-all excludes inputs")

	var capped := GameState.new()
	capped.add_item("wood", 2)
	capped.add_item("milk", 1)
	capped.coins = GameState.MAX_COINS - 469
	before = capped.snapshot()
	capped.sell_goods({"wood": 2, "milk": 1})
	check(capped.snapshot() == before, "coin overflow denies combined sale")
	capped.coins -= 1
	check(capped.sell_goods({"milk": 1, "wood": 2}) == "판매 완료 · +470원" and capped.coins == GameState.MAX_COINS and capped.item_count("milk") == 0 and capped.item_count("wood") == 0, "exact coin headroom succeeds")
