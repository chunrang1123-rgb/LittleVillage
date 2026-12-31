extends SceneTree
## Actual map targets, hotbar, store, mixed crops and profession benefits.
const MainScene = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func press(world, code: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	world._input(e)
	world._unhandled_key_input(e)

func _run() -> void:
	var world = MainScene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var farm = world.state
	# The actual E command opens the on-site seed shop, not a hidden purchase.
	world.player = world.SEEDS
	var before: Dictionary = farm.snapshot()
	press(world, KEY_E)
	check(world.book.visible and world.book._page == 7 and farm.snapshot() == before, "seed shop opens without spending")
	check(world.book._seed_shop_allowed, "on-site shop permission")
	world._close_book()
	farm.coins = 2000
	farm.buy_seeds("potato", 4)
	farm.add_item("springbell_seed", 4)
	# New plots start untilled; use contextual E to till, then R to plant/water.
	for i in range(8):
		world.player = world.WEST_PLOTS[i]
		check(world._target() == 21+i and not world._is_blocked(world.player), "west plot %d reachable" % i)
		farm.vitals.refill()
		press(world, KEY_E)
		check(farm.tilled[4+i], "hoe new plot")
		var crop := "springbell" if i < 4 else "potato"
		farm.select_crop(crop)
		press(world, KEY_2)
		press(world, KEY_R)
		press(world, KEY_3)
		press(world, KEY_R)
		check(farm.crop_ids[4+i] == crop, "R planted chosen species %d" % i)
	world.player = world.WEST_PLOTS[0]
	farm.add_item("compost",1)
	press(world, KEY_F)
	check(farm.fertilized[4], "F maps new target to plot index")
	for i in range(2):
		farm.sleep_until_morning()
	check(not farm.harvest_ready(25), "three-day crops not mature after two days")
	farm.sleep_until_morning()
	for i in range(8):
		world.player = world.WEST_PLOTS[i]
		farm.vitals.refill()
		press(world, KEY_4)
		press(world, KEY_R)
	check(farm.item_count("springbell") >= 4 and farm.item_count("potato") >= 4 and farm.progress.xp("farm") == 8, "all west harvests have proper rewards")
	# Existing optional skill harvest also works on expanded plots.
	farm.add_item("potato_seed",1)
	farm.select_crop("potato")
	world.player = world.WEST_PLOTS[7]
	press(world,KEY_2)
	press(world,KEY_R)
	press(world,KEY_3)
	press(world,KEY_R)
	for i in range(3):
		farm.sleep_until_morning()
	press(world,KEY_SPACE)
	check(world.challenge.visible and world.challenge_target == 28, "new plot triggers skill challenge")
	world.challenge.hide()
	var mana: int = farm.vitals.mana
	world._challenge_completed(true)
	check(farm.progress.xp("farm") == 9 and farm.vitals.mana == mana - 5, "new plot skill bonus integrated")
	# Mine progress comes from committed resource claims only, and changes actual reward.
	var mine = farm.mine
	farm.progress.record("explore",59)
	mine.begin(farm)
	mine.pos = Vector2i(4,1)
	mine.act(farm)
	check(farm.progress.level("explore") == 3 and farm.item_count("copper") == 2, "level awarded after claim, not before")
	var exp: int = farm.progress.xp("explore")
	mine.act(farm)
	check(farm.progress.xp("explore") == exp, "claimed ore cannot grant XP twice")
	mine.pos = Vector2i(12,1)
	mine.act(farm)
	check(farm.item_count("iron") == 3 and mine.attack_power(farm) == 8, "level benefit applies to next vein and attack")
	world.queue_free()
	await process_frame
	if failures.is_empty(): print("PASS: 12 plot map, on-site seed shop, hotbar, skill harvest, exploration progression")
	else:
		for failure in failures: printerr("FAIL: ",failure)
	quit(0 if failures.is_empty() else 1)
