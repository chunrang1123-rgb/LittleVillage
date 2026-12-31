extends SceneTree
const State = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const MainScene = preload("res://scenes/main.tscn")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _run() -> void:
	var world = MainScene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	world.title_screen.hide()
	var s = world.state
	for plot in [0,1,2]:
		world.player = world.PLOTS[plot]
		world._interact()
		world._interact()
		check(s.crop_care.plots[plot].count == 1, "first watering counted")
	var before: Dictionary = s.snapshot()
	s.use_tool("water", 0)
	check(s.snapshot() == before, "repeat watering never costs or credits")
	s.sleep_until_morning()
	check(s.day == 2 and s.weather_name() == "Rain", "rain day")
	for plot in [0,1,2]:
		check(s.crop_care.plots[plot].count == 2 and not s.crop_needs_care(plot), "rain auto watered")
	s.sleep_until_morning()
	check(s.day == 3 and s.crop_needs_care(0), "dry day requires care")
	world.player = world.PLOTS[0]
	world._interact()
	s.use_tool("water", 1)
	check(s.vitals.stamina == 96 and s.crop_care.plots[0].count == 3 and s.crop_care.plots[1].count == 3, "actual map E and selected tool daily care")
	check(s.crop_care.plots[2].count == 2, "missed care stays missed")
	var saved: Dictionary = s.snapshot()
	var restored := State.new()
	check(restored.restore(saved) and restored.snapshot() == saved, "v10 in-progress care roundtrip")
	var path := "user://crop_care_test_%d.json" % OS.get_process_id()
	check(SaveStore.save_game(s, world.player, path).is_empty(), "actual file save")
	check(SaveStore.load_game(restored, path).ok and restored.snapshot() == saved, "actual file load")
	DirAccess.remove_absolute(path)
	s.sleep_until_morning()
	check(s.harvest_ready(0) and s.harvest_ready(1) and s.harvest_ready(2), "basic growth timing retained")
	check(s.crop_bonus(0) == 1 and s.crop_bonus(1) == 0 and s.crop_bonus(2) == 0, "favorable, unfavorable, missed care outcomes")
	var mature: Dictionary = s.snapshot()
	var mature_copy := State.new()
	check(mature_copy.restore(mature), "mature care roundtrip")
	mature_copy.sleep_until_morning()
	check(mature_copy.crop_bonus(0) == 1 and mature_copy.crop_bonus(1) == 0, "no harvest timing reroll")
	var stock: int = s.item_count("carrot")
	s.perform_action(0)
	check(s.item_count("carrot") == stock + 2 and not s.crop_care.tracked(0), "bonus harvested exactly once")
	var paid: int = s.item_count("carrot")
	s.perform_action(1)
	check(s.item_count("carrot") == paid + 1, "unfavorable weather outcome preserves base")
	s.perform_action(2)
	check(s.item_count("carrot") == paid + 2, "missed care preserves base")
	var dry := State.new()
	dry.day = 3
	dry.perform_action(0)
	check(dry.crop_states[0] == State.CropState.PLANTED and dry.crop_care.plots[0].count == 0 and restored.restore(dry.snapshot()), "unwatered later-day seed save")
	# Pre-v10 in-flight crops must migrate without inventing care credit or losing progress.
	var old := saved.duplicate(true)
	old.erase("crop_care")
	old.erase("life")
	old.erase("career")
	old.schema_version = 9
	check(restored.restore(old) and restored.day == 3 and restored.crop_timers == saved.crop_timers and not restored.crop_care.tracked(0), "v9 migration preserves growth")
	var pristine := restored.snapshot()
	var invalid := saved.duplicate(true)
	invalid.crop_care[0].last = 999
	check(not restored.restore(invalid) and restored.snapshot() == pristine, "invalid moisture history rejected atomically")
	var irrigated := State.new()
	irrigated.add_item("irrigator", 1)
	irrigated.perform_action(0)
	check(irrigated.crop_care.plots[0].count == 1, "irrigator at planting")
	irrigated.sleep_until_morning()
	irrigated.sleep_until_morning()
	check(irrigated.crop_care.plots[0].count == 3 and not irrigated.crop_needs_care(0), "irrigator automatic across dry days")
	# Seasonal boundaries and every species: verify real care snapshots through
	# first watering, growth, maturity, and harvest across the 112-day year.
	var cases := 0
	for start_day in range(1, State.DAYS_PER_YEAR + 1, 3):
		for crop_id in State.CROPS:
			var farm := State.new()
			farm.day = start_day
			if not farm.can_plant(crop_id):
				continue
			farm.select_crop(crop_id)
			farm.add_item(State.CROPS[crop_id].seed, 1)
			farm.perform_action(0)
			if farm.crop_states[0] == State.CropState.PLANTED:
				check(State.new().restore(farm.snapshot()), "unwatered snapshot at day %d" % start_day)
				farm.perform_action(0)
			for _n in range(int(State.CROPS[crop_id].grow_days)):
				farm.sleep_until_morning()
				if farm.crop_needs_care(0):
					farm.use_tool("water",0)
				check(State.new().restore(farm.snapshot()), "mid-growth snapshot %s %d" % [crop_id,start_day])
			check(farm.harvest_ready(0), "seasonal crop matures %s %d" % [crop_id,start_day])
			var expected := int(State.CROPS[crop_id].yield) + farm.crop_bonus(0)
			farm.perform_action(0)
			check(farm.item_count(crop_id) == expected and State.new().restore(farm.snapshot()), "valid harvest %s %d" % [crop_id,start_day])
			cases += 1
	print("Crop care seasonal sweep: %d planting cycles" % cases)
	world.queue_free()
	await process_frame
	if failures == 0:
		print("CROP CARE PASS: daily credit, rain, irrigation, E/tool integration, deterministic weather bonus, no reroll, v9 migration and v10 atomic save")
	quit(0 if failures == 0 else 1)
