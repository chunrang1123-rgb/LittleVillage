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
	farm.coins = 100
	farm.buy_seeds("springbell", 4)
	farm.select_crop("springbell")
	# Grow two kinds of crops on original and added plots through actual R.
	for i in range(8):
		world.player = world.WEST_PLOTS[i]
		check(world._target() == 21+i and not world._is_blocked(world.player), "west plot %d reachable" % i)
		farm.select_crop("springbell" if i < 4 else "carrot")
		press(world, KEY_2)
		press(world, KEY_R)
		press(world, KEY_3)
		press(world, KEY_R)
		check(farm.crop_ids[4+i] == ("springbell" if i < 4 else "carrot"), "R planted chosen species %d" % i)
	world.player = world.WEST_PLOTS[0]
	farm.add_item("compost",1)
	press(world, KEY_F)
	check(farm.fertilized[4], "F maps new target to plot index")
	farm.tick(5.0)
	check(farm.harvest_ready(25) and not farm.harvest_ready(21), "independent growth by species")
	world.queue_redraw()
	await process_frame
	farm.tick(3.0)
	for i in range(8):
		world.player = world.WEST_PLOTS[i]
		press(world, KEY_4)
		press(world, KEY_R)
	check(farm.item_count("springbell") == 9 and farm.item_count("carrot") == 4 and farm.progress.xp("farm") == 8, "all west harvests have proper rewards")
	# The new plots also accept existing optional skill harvest.
	farm.add_item("springbell_seed",1)
	farm.select_crop("springbell")
	world.player = world.WEST_PLOTS[7]
	press(world,KEY_2)
	press(world,KEY_R)
	press(world,KEY_3)
	press(world,KEY_R)
	farm.tick(8.0)
	press(world,KEY_SPACE)
	check(world.challenge.visible and world.challenge_target == 28, "new plot triggers skill challenge")
	world.challenge.hide()
	world._challenge_completed(true)
	check(farm.item_count("springbell") == 12 and farm.progress.xp("farm") == 9, "new plot skill bonus integrated")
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
