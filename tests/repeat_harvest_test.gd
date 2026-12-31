extends SceneTree
## Full crop lifecycles using purchase, plot, sale, recipe, skill and save APIs.
const State = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
const GARDEN := {
	"tomato":[4,3,3,310,420,1,"cook_tomato_egg","egg"],
	"cucumber":[3,3,3,190,300,29,"cook_cucumber_soup",""],
	"pepper":[4,4,4,280,420,29,"cook_pepper_pancake","egg"],
	"lettuce":[2,2,4,115,180,1,"cook_lettuce_salad",""],
	"zucchini":[3,2,3,260,300,29,"cook_zucchini_noodles","buckwheat"]
}
var failures := 0
var rounds := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	for id in GARDEN:
		test_harvest(id)
	test_seasons()
	test_skill_and_overflow()
	test_save()
	if failures == 0:
		print("REPEAT HARVEST PASS: 5 species, %d harvests, growth, regrowth, rain, irrigation, skill, recipes, prices, season changes, full inventory, v10 compatibility and save integrity." % rounds)
	quit(0 if failures == 0 else 1)

func plant(id: String, start: int, irrigation := false) -> State:
	var farm := State.new()
	farm.day = start
	if irrigation:
		farm.add_item("irrigator",1)
	farm.buy_seeds(id,1)
	farm.select_crop(id)
	farm.use_tool("seed",0)
	farm.select_crop("carrot")
	return farm

func roundtrip(farm: State, message: String) -> void:
	var data := farm.snapshot()
	var clone := State.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(data,"",true,true))) and clone.snapshot() == data,message)

func test_harvest(id: String) -> void:
	var spec: Array = GARDEN[id]
	var farm := plant(id, spec[5])
	check(farm.coins == State.START_COINS - spec[3] and farm.item_count(id+"_seed") == 0,"pay seed once "+id)
	for i in range(spec[2]):
		var days: int = spec[0] if i == 0 else spec[1]
		check(farm.harvest_round(0) == i+1 and farm.crop_cycle_days(0) == days and not farm.fertilized[0], "round and clear compost "+id)
		check(farm.action_hint(0).contains("%d/%d차" % [i+1, spec[2]]),"round shown on plot "+id)
		roundtrip(farm,"restore before watering "+id)
		if farm.weather_name() == "Rain":
			check(farm.crop_states[0] == State.CropState.WATERED,"auto water in rain "+id)
		else:
			check(farm.crop_states[0] == State.CropState.PLANTED,"manual water in dry weather "+id)
			farm.use_tool("water",0)
		check(farm.crop_timers[0] == days * 144.0 and farm.crop_growth_ratio(0) == 0.0, "fresh growth duration "+id)
		check(farm.crop_care.plots[0].count == 1, "no prior moisture bonus "+id)
		if i == 0:
			farm.add_item("compost",1)
			farm.use_tool("fertilizer",0)
		for n in range(days):
			check(not farm.harvest_ready(0),"never ripe early "+id)
			farm.sleep_until_morning()
			if farm.crop_needs_care(0):
				farm.use_tool("water",0)
			roundtrip(farm, "growing or mature save "+id)
		var expected := 1 + int(i == 0) + farm.crop_bonus(0)
		check(farm.harvest_ready(0) and farm.can_regrow(0) == (i+1 < spec[2]), "eligible for exact round count "+id)
		farm.use_tool("sickle",0)
		check(farm.item_count(id) == expected and farm.progress.xp("farm") == i+1, "exact crop quantity and XP "+id)
		rounds += 1
		var before := farm.snapshot()
		farm.use_tool("sickle",0)
		check(farm.snapshot() == before, "stale sickle harmless "+id)
		if i == 0:
			if spec[7] != "":
				farm.add_item(spec[7],1)
			check(farm.can_cook_meal(spec[6]),"dish ingredients "+id)
			farm.cook_meal(spec[6])
			check(farm.item_count(spec[6]) == 1 and farm.kitchen.discovered().has(spec[6]), "cook and record "+id)
		var count := farm.item_count(id)
		var previous := farm.coins
		if count:
			farm.sell_goods({id:count})
		check(farm.coins == previous + count*int(spec[4]), "sell remaining harvest "+id)
	check(farm.crop_ids[0].is_empty() and farm.harvest_round(0) == 0 and farm.crop_cycle_days(0) == 0 and not farm.snapshot().has("repeat_rounds"),"finite harvest clears ledger "+id)
	roundtrip(farm,"restore finished plot "+id)

func test_seasons() -> void:
	var spring := plant("tomato",28,true)
	for i in range(4):
		spring.sleep_until_morning()
	check(spring.harvest_ready(0) and spring.can_regrow(0),"spring tomato survives into summer")
	spring.perform_action(0)
	check(spring.crop_states[0] == State.CropState.WATERED and spring.crop_timers[0] == 432.0, "irrigation restarts with regrowth period")
	var summer := plant("zucchini",53,true)
	for i in range(3):
		summer.sleep_until_morning()
	summer.perform_action(0)
	check(summer.harvest_round(0) == 2 and summer.crop_timers[0] == 288.0, "shortened zucchini cycle")
	summer.sleep_until_morning()
	check(is_equal_approx(summer.crop_growth_ratio(0),0.5) and summer.crop_care_text(0) == "관리 2/2일", "regrowth ratio and care use current duration")
	summer.sleep_until_morning()
	check(summer.harvest_ready(0) and summer.can_regrow(0), "summer zucchini survives into autumn")
	var autumn := plant("lettuce",84,true)
	autumn.sleep_until_morning()
	autumn.sleep_until_morning()
	check(autumn.harvest_ready(0) and not autumn.can_regrow(0) and autumn.action_hint(0).contains("마지막 수확"), "preserve out-of-season last harvest")
	autumn.perform_action(0)
	check(autumn.item_count("lettuce") >= 1 and autumn.harvest_round(0) == 0,"no new winter lettuce")
	var waiting := plant("lettuce",1,true)
	waiting.tick(56.0 * State.ACTIVE_MINUTES)
	check(waiting.season_name() == "Autumn" and waiting.harvest_ready(0) and not waiting.can_regrow(0), "cannot skip inactive summer to renew lettuce")
	var rain := plant("lettuce",1)
	rain.use_tool("water",0)
	rain.sleep_until_morning()
	rain.sleep_until_morning()
	rain.perform_action(0)
	rain.sleep_until_morning()
	check(rain.crop_states[0] == State.CropState.PLANTED,"no growth while dry")
	rain.sleep_until_morning()
	check(rain.weather_name() == "Rain" and rain.crop_timers[0] == 288.0 and rain.crop_care.plots[0].count == 1,"rain starts regrowth without retroactive growth")

func test_skill_and_overflow() -> void:
	var farm := plant("tomato",1,true)
	for i in range(4):
		farm.sleep_until_morning()
	farm.progress.record("farm",19)
	farm.add_item("tomato",State.MAX_ITEM_COUNT)
	var before := farm.snapshot()
	farm.skill_harvest(0,true)
	check(farm.snapshot() == before,"inventory cap preserves previous round, stamina, mana and XP")
	farm.remove_item("tomato",State.MAX_ITEM_COUNT)
	var expected := 2 + farm.crop_bonus(0)
	farm.skill_harvest(0,true)
	check(farm.vitals.mana == 35 and farm.item_count("tomato") == expected and farm.harvest_round(0) == 2 and farm.progress.xp("farm") == 20,"bonus and level apply once")
	check(is_equal_approx(farm.crop_timers[0],432.0*0.85), "new mastery affects regrowth timer")
	before = farm.snapshot()
	farm.skill_harvest(0,true)
	check(farm.snapshot() == before, "stale skill cannot claim new round")

func test_save() -> void:
	var farm := plant("tomato",1,true)
	for i in range(4):
		farm.sleep_until_morning()
	farm.perform_action(0)
	farm.perform_action(1)
	var path := "user://repeat_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var clone := State.new()
	check(Store.save_game(farm,Vector2(10,20),path).is_empty() and Store.load_game(clone,path).ok and clone.snapshot()==farm.snapshot(), "v10 file mixed repeat/one-off plot")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var saved := farm.snapshot()
	var bad := saved.duplicate(true)
	bad.erase("repeat_rounds")
	check(not clone.restore(bad) and clone.snapshot()==saved,"missing repeat ledger")
	bad = saved.duplicate(true)
	bad.repeat_rounds[1] = 1
	check(not clone.restore(bad) and clone.snapshot()==saved,"round on single harvest crop rejected")
	bad = saved.duplicate(true)
	bad.crop_timers[0] = 432.01
	check(not clone.restore(bad) and clone.snapshot()==saved,"over-long regrowth timer")
	bad = saved.duplicate(true)
	bad.crop_ids[0] = "pepper"
	check(not clone.restore(bad) and clone.snapshot()==saved,"summer pepper cannot start a new cycle in spring")
	bad = saved.duplicate(true)
	bad.crop_care[0] = {"start":0,"last":0,"count":0,"ripe":0}
	check(not clone.restore(bad) and clone.snapshot()==saved,"repeat crops cannot have a missing care record")
	for value in [null, "2", -1, 0, 1.5, 4, INF, true, []]:
		bad = JSON.parse_string(JSON.stringify(saved))
		bad.repeat_rounds[0] = value
		check(not clone.restore(bad) and clone.snapshot()==saved,"invalid repeat count rejected")
	for value in [null, {}, [1], [0,2,0], false]:
		bad = JSON.parse_string(JSON.stringify(saved))
		bad.repeat_rounds = value
		check(not clone.restore(bad) and clone.snapshot()==saved, "invalid repeat ledger shape")
	var legacy := State.new()
	legacy.perform_action(0)
	legacy.perform_action(0)
	check(not legacy.snapshot().has("repeat_rounds") and clone.restore(legacy.snapshot()) and clone.snapshot()==legacy.snapshot(),"original v10 has no ledger")
	bad = legacy.snapshot()
	bad.repeat_rounds = saved.repeat_rounds.duplicate()
	bad.repeat_rounds.fill(0)
	check(not clone.restore(bad) and clone.snapshot()==legacy.snapshot(),"spurious repeat ledger rejected")
