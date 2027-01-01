extends SceneTree
## Real farm, keyboard routing and collision map. Only disposable saves are used.
const Scene = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
const Night = preload("res://scripts/night_save.gd")
const Art = preload("res://scripts/minhwa_art.gd")

var world
var farm: State
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", note)

func _key(code: Key, down: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	return event

func tap(code: Key) -> void:
	root.push_input(_key(code, true), true)
	root.push_input(_key(code, false), true)

func _run() -> void:
	var base := "user://home_qa_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]
	world = Scene.instantiate()
	world.manual_path = base + "manual.json"
	world.night_path = base + "night.json"
	world.options_path = base + "prefs.cfg"
	root.add_child(world)
	world.set_physics_process(false)
	farm = world.state
	world._present_title()
	world.title_screen.options[0].grab_focus()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if world.guardians_view.choosing_friend:tap(KEY_ENTER)
	check(not world.title_screen.visible and not world.guardians_view.visible and world.pin_name.is_empty() and world.pin == Vector2.ZERO, "new game has no assigned route")
	if world.book.visible:
		tap(KEY_J)
	world.player = world.START_POSITION
	tap(KEY_Y)
	tap(KEY_V)
	check(not world.porch.visible and not world.home_view.visible, "both interactions require the house")
	world.player = world.SLEEP
	tap(KEY_J)
	tap(KEY_Y)
	tap(KEY_V)
	check(world.book.visible and not world.porch.visible and not world.home_view.visible, "journal guards home keys")
	tap(KEY_J)
	_check_porch()
	var before_rest := farm.snapshot()
	_check_rest(world.START_POSITION, Vector3i(4, 1, 2), "outdoors")
	_check_rest(world.SLEEP, Vector3i(6, 2, 3), "starter home")
	check(farm.restore(before_rest), "restore construction resources after rest checks")
	var former_path := _check_home()
	_check_ranch()
	_check_saves(former_path)
	for path in [world.manual_path, world.night_path, world.options_path]:
		for suffix in ["", ".tmp", ".rollback", ".bak"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("HOME WORLD ", checks, " checks, ", failures, " failures")
	quit(1 if failures else 0)

func _check_porch() -> void:
	farm.vitals.spend(7, 3)
	var passive := State.new()
	check(passive.restore(farm.snapshot()), "passive comparison farm")
	tap(KEY_Y)
	check(world.porch.visible and world._modal_open(), "Y sits down")
	for key in [KEY_V, KEY_J, KEY_G, KEY_E, KEY_C, KEY_K, KEY_R]:
		tap(key)
	check(world.porch.visible and not world.home_view.visible and not world.book.visible and not world.atlas.visible, "seated input stays on the porch")
	check(not FileAccess.file_exists(world.manual_path) and passive.snapshot() == farm.snapshot(), "no actions or saves while seated")
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	world._physics_process(60.0)
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(passive.snapshot() == farm.snapshot(), "losing focus pauses seated time")
	world._physics_process(8.0)
	passive.tick(8.0)
	check(farm.snapshot() == passive.snapshot() and world.porch.visible, "normal time passes with no rest bonus or reward")
	tap(KEY_Y)
	check(not world._modal_open(), "second Y stands up")
	tap(KEY_Y)
	tap(KEY_ESCAPE)
	check(not world._modal_open(), "Esc stands up without opening settings")
	tap(KEY_Y)
	# Movement is also polled through Input, so press and release around a tick.
	Input.parse_input_event(_key(KEY_D, true))
	Input.flush_buffered_events()
	world._physics_process(1.0 / 60.0)
	Input.parse_input_event(_key(KEY_D, false))
	Input.flush_buffered_events()
	check(not world._modal_open(), "walking leaves the porch")

func _check_rest(at: Vector2, gain: Vector3i, location: String) -> void:
	world.player = at
	farm.vitals.stamina = 46
	farm.vitals.health = 12
	farm.vitals.mana = 15
	var before := farm._active_offset()
	tap(KEY_C)
	var actual := Vector3i(farm.vitals.stamina, farm.vitals.health, farm.vitals.mana)
	check(is_equal_approx(farm._active_offset(), before + 10.0), "one C tap advances exactly ten game minutes " + location)
	check(actual == Vector3i(46, 12, 15) + gain, "C restores matching vitals " + location)
	check(world.hud_message.visible and world.hud_message.text.contains("10분"), "HUD reports short rest " + location)
	world._physics_process(1.0)
	check(is_equal_approx(farm._active_offset(), before + 10.0 + State.GAME_MINUTES_PER_SECOND), "normal clock resumes after one tap " + location)

func _check_home() -> Vector2:
	world.player = world.SLEEP
	var view = world.home_view
	var edge := Vector2.ZERO
	var first := farm.snapshot()
	tap(KEY_V)
	check(view.visible and world._modal_open() and view._upgrade_button.disabled, "insufficient materials allow preview only")
	for key in [KEY_E, KEY_J, KEY_Y, KEY_G, KEY_C, KEY_K]:
		tap(key)
	world._physics_process(120.0)
	check(view.visible and farm.snapshot() == first and not FileAccess.file_exists(world.manual_path), "preview freezes clock, actions and save")
	tap(KEY_ESCAPE)
	check(not world._modal_open(), "preview closes cleanly")
	farm.coins = 10000
	farm.add_item("wood", 100)
	farm.add_item("iron", 6)
	for stage in [1, 2]:
		world.player = world.SLEEP
		var before := farm.snapshot()
		var offer := farm.home_offer()
		var old: Rect2 = world._home_body()
		edge = Vector2(old.end.x + 7, old.get_center().y)
		check(not world._is_blocked(edge) and world._is_blocked(old.get_center()), "current home collision %d" % stage)
		tap(KEY_V)
		tap(KEY_ENTER)
		check(view._cancel_button.has_focus() and farm.snapshot() == before, "first Enter previews, defaults to Cancel")
		tap(KEY_ESCAPE)
		check(view.visible and farm.snapshot() == before, "Esc cancels without paying")
		tap(KEY_ENTER)
		tap(KEY_LEFT)
		check(view._confirm_button.has_focus(), "explicit confirmation selected")
		# Simulate an old position inside the strip the new wall will occupy.
		world.player = edge
		var wood := farm.item_count("wood")
		var iron := farm.item_count("iron")
		var coins := farm.coins
		tap(KEY_ENTER)
		check(farm.home_level == stage + 1 and farm.coins == coins - offer.coins, "one expansion and payment")
		check(farm.item_count("wood") == wood - offer.wood and farm.item_count("iron") == iron - offer.iron, "materials debited once")
		var expanded: Rect2 = world._home_body()
		check(expanded.get_area() > old.get_area() and world._is_blocked(edge), "larger home changes collision")
		if view.visible:
			tap(KEY_ESCAPE)
		check(not world._modal_open() and world.player == world.SLEEP and world.pet_at == world.player and world.camera.position == world.player, "player, pet and camera relocate to the doorstep")
		check(not world._is_blocked(world.SLEEP) and world._target_at(world.SLEEP) == 19, "home entrance remains usable")
	world.player = world.SLEEP
	tap(KEY_V)
	check(view.visible and view._upgrade_button.visible and view._upgrade_button.disabled and view._quote().reason.contains("3년 차"), "the last original house previews its locked annex")
	tap(KEY_ESCAPE)
	return edge

func _check_ranch() -> void:
	farm.coins=35000
	farm.add_item("wood",90)
	farm.vitals.stamina=farm.vitals.max_stamina
	check(world.HOUSE_TARGETS.size() == 5, "five ranch buildings")
	for id in world.HOUSE_TARGETS:
		if not farm.housing_built(id):
			farm.housing_build(id)
		if id=="coop":
			farm.housing_buy(12)
			farm.housing_buy(12)
		var old: Rect2 = world._housing_body(id)
		var edge := Vector2(old.end.x + 7, old.get_center().y)
		check(farm.housing_level(id) == 1 and world._is_blocked(old.get_center()) and not world._is_blocked(edge), "starter walls " + id)
		farm.housing_upgrade(id)
		var expanded: Rect2 = world._housing_body(id)
		if id=="coop":
			check(not world._is_blocked(old.get_center()),"yard clear after relocation")
			edge=expanded.get_center()
		check(farm.housing_level(id) == 2 and expanded.get_area() > old.get_area() and world._is_blocked(edge), "expanded walls " + id)
		var door: Vector2 = world.RANCH_ENTRANCES[id]
		check(not world._is_blocked(door) and world._target_at(door) == world.HOUSE_TARGETS[id], "usable entrance " + id)
	world.player = world.RANCH_ENTRANCES.cow
	tap(KEY_V)
	check(world.ranch_visit.visible and not world.home_view.visible, "V still enters the barn")
	tap(KEY_ESCAPE)

func _same_save(saved: Dictionary, loaded: Dictionary) -> bool:
	# The 1/60 s movement frame can round at the last decimal in JSON.
	if absf(saved.clock_fraction - loaded.clock_fraction) > 1.0e-12:
		return false
	var normalized := loaded.duplicate()
	normalized.clock_fraction = saved.clock_fraction
	return normalized == saved

func _check_saves(former_path: Vector2) -> void:
	# Older saves can place the player where a wall now stands.
	world.player = former_path
	var earlier := farm.snapshot()
	check(world._save_game(), "fixture with an obsolete position")
	farm.vitals.spend(1)
	tap(KEY_L)
	check(_same_save(earlier, farm.snapshot()), "loaded farm intact with obsolete position")
	check(world.player == world.START_POSITION and not world._is_blocked(world.player), "safe fallback after load %s -> %s, %s" % [former_path, world.player, world.message])
	_check_rest(world.SLEEP, Vector3i(8, 2, 3), "fully upgraded home")
	tap(KEY_K)
	var manual := FileAccess.get_file_as_string(world.manual_path)
	var saved := farm.snapshot()
	farm.vitals.spend(1)
	world.player = world.START_POSITION
	tap(KEY_L)
	check(not manual.is_empty() and _same_save(saved, farm.snapshot()) and world.player == world.SLEEP, "K/L round trip after all upgrades")
	var day := farm.day
	farm.minute_of_day = State.FORCED_SLEEP_MINUTE - 1
	tap(KEY_Y)
	check(world.porch.visible, "late night on the porch")
	world._physics_process(1.0 / State.GAME_MINUTES_PER_SECOND)
	check(not world._modal_open() and world.player == world.SLEEP and farm.day == day + 1 and farm.minute_of_day == State.WAKE_MINUTE, "02:00 stands up and returns home at 06:00")
	var morning := State.new()
	var slot := Night.load_game(morning, world.night_path)
	check(slot.ok and slot.position == world.SLEEP and _same_save(farm.snapshot(), morning.snapshot()), "morning save keeps the upgraded farm")
	check(FileAccess.get_file_as_string(world.manual_path) == manual, "automatic sleep preserves manual save")
	world.player = world.START_POSITION
	farm.minute_of_day = State.FORCED_SLEEP_MINUTE - 10
	var serial := farm.auto_sleep_serial
	var today := farm.day
	tap(KEY_C)
	check(farm.day == today + 1 and farm.minute_of_day == State.WAKE_MINUTE and farm.auto_sleep_serial == serial + 1, "C reaching 02:00 sleeps once")
	check(world.player == world.SLEEP and world.pet_at == world.SLEEP and not world._modal_open(), "forced sleep during rest returns to doorstep")
	check(FileAccess.get_file_as_string(world.manual_path) == manual, "rest-induced sleep preserves manual slot")
