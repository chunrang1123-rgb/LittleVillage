extends SceneTree
const MainScene = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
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
	var state = world.state
	world.player = world.FISHING_SPOT
	check(world._target() == 38 and not world._is_blocked(world.player), "fishing point reachable")
	world._interact()
	check(world.angling.visible, "fishing screen opens")
	world.angling._finish(1,"success")
	world.angling._deliver()
	check(state.fishing.remaining(1) == 2 and state.fishing.discovered().size() == 1 and state.vitals.stamina == 94, "actual fishing interaction commits catch")
	var fish_id: String = state.fishing.discovered()[0]
	check(state.item_count(fish_id) == 1, "fish inventory")
	var value: int = state.sale_prices()[fish_id]
	var money: int = state.coins
	state.sell_goods({fish_id:1})
	check(state.coins == money + value and state.fishing.discovered().has(fish_id), "fish sale and permanent discovery")
	state.add_item("carrot", 1)
	state.add_item("egg", 1)
	world.player = world.SLEEP
	world._open_book(8)
	check(world.book.get("_kitchen_allowed"), "kitchen allowed near home")
	var recipe := "cook_carrot_omelette"
	world.book._cook_one(recipe, world.book.get("_page_generation"))
	check(state.item_count(recipe) == 1 and state.item_count("carrot") == 0 and state.kitchen.discovered().has(recipe), "cook uses real stock and records")
	state.vitals.spend(15, 3)
	state.vitals.damage(5)
	state.eat_food(recipe)
	check(state.item_count(recipe) == 0 and state.vitals.stamina == 100 and state.vitals.health == 30, "food restores")
	state.add_item("egg", 2)
	var suggestion: String = state.meal_recommendation()
	check(not suggestion.is_empty() and state.meal_recommendation().is_empty(), "reminder cooldown")
	state.kitchen.enabled = false
	check(state.meal_recommendation().is_empty(), "mute")
	var before: Dictionary = state.snapshot()
	var restored := State.new()
	check(restored.restore(before) and restored.snapshot() == before, "current save restores both systems")
	var path := "user://lifestyle_integration_%d.json" % OS.get_process_id()
	check(SaveStore.save_game(state, world.player, path).is_empty(), "current file save")
	check(SaveStore.load_game(restored, path).ok and restored.snapshot() == before, "current file load")
	DirAccess.remove_absolute(path)
	var old: Dictionary = before.duplicate(true)
	old.erase("crop_care")
	old.erase("life")
	old.erase("career")
	old.erase("kitchen")
	old.erase("fishing")
	old.schema_version = 8
	check(restored.restore(old) and restored.day == state.day and restored.fishing.discovered().is_empty(), "v8 migration no duplicate calendar expansion")
	var legacy_snapshot: Dictionary = restored.snapshot()
	before.fishing.attempts = 99
	check(not restored.restore(before) and restored.snapshot() == legacy_snapshot, "invalid fish payload fails atomically")
	world.queue_free()
	await process_frame
	if failures == 0:
		print("LIFESTYLE INTEGRATION PASS: catch, sale, cooking UI, recovery, collection, recommendations, v8 migration and current file roundtrip")
	quit(0 if failures == 0 else 1)
