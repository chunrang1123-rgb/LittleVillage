extends SceneTree
## Independent QA: reachability through the actual movement collision function
## and keyboard-handler dispatch for planting/fertilizing. Uses NO save files.

const MainScene = preload("res://scenes/main.tscn")
const LEGACY_ALIASES := [14,15,17,32,33]
const EXPECTED_TARGETS := 34
const STEP := 8

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var world = MainScene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var player_position: Vector2 = world.get("player")
	var start := Vector2i(roundi(player_position.x), roundi(player_position.y))
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	var reachable: Dictionary = {}
	var cursor := 0
	# Keep an upper bound even when more pastures are added.
	while cursor < queue.size() and cursor < 60000:
		var current: Vector2i = queue[cursor]
		cursor += 1
		world.set("player", Vector2(current))
		var target := int(world.call("_target"))
		if target >= 0 and not reachable.has(target):
			reachable[target] = current
		# Component movement is the same collision-aware function as player input.
		for offset in [Vector2i(STEP, 0), Vector2i(-STEP, 0), Vector2i(0, STEP), Vector2i(0, -STEP)]:
			var next: Vector2i = current + offset
			if seen.has(next):
				continue
			var moved: Vector2 = world.call("_move_with_collision", Vector2(current), Vector2(offset))
			if moved != Vector2(next):
				continue
			seen[next] = true
			queue.append(next)
	var failures: Array[String] = []
	for i in range(39):
		if i in LEGACY_ALIASES: continue
		if not reachable.has(i):
			failures.append("interaction target %d not reachable" % i)
	var state = world.get("state")
	if reachable.has(0):
		world.set("player", Vector2(reachable[0]))
		_press(world, KEY_E)
		if state.seeds != 3 or state.crop_states[0] != 1:
			failures.append("E did not plant a seed")
		_press(world, KEY_E, true)
		if state.crop_states[0] != 1:
			failures.append("echoed E unexpectedly watered a seed")
		state.add_item("compost", 1)
		_press(world, KEY_F)
		if not state.fertilized[0] or state.item_count("compost") != 0:
			failures.append("F did not apply compost")
		_press(world, KEY_F)
		if not state.fertilized[0] or state.item_count("compost") != 0:
			failures.append("repeated F corrupted fertilizer state")
		_press(world, KEY_E)
		if state.crop_states[0] != 2:
			failures.append("E did not water the crop")
	# Actual E on each shared house, followed by the real focused panel
	# buttons. Inputs are staged so this verifies dispatch, not economy.
	state.add_item("wood",50)
	state.add_item("feed",30)
	state.coins = 20000
	for id in world.HOUSE_TARGETS:
		var target: int = world.HOUSE_TARGETS[id]
		if not reachable.has(target): continue
		world.player = Vector2(reachable[target])
		state.vitals.refill()
		_press(world,KEY_E)
		var view = world.ranch_view
		if not view.visible or view.house_id != id:
			failures.append("E did not open "+id)
			continue
		var before: Dictionary = state.snapshot()
		world._physics_process(10.0)
		_press(world,KEY_E)
		if state.snapshot()!=before: failures.append("management must pause world")
		if not state.housing_built(id):
			_activate(view._build)
			if not state.housing_built(id) or state.housing_count(id)!=0:
				failures.append("construction must create empty building "+id)
		var group: Array = state.Housing.SPECS[id].targets
		for i in range(group.size()):
			var animal: int = group[i]
			if state.animal_count(animal)==0: _activate(view._rows[i].buy)
			_activate(view._rows[i].feed)
			if state.animal_count(animal)!=1 or state.animal_state(animal)!=1:
				failures.append("panel did not acquire/feed animal %d" % animal)
		_escape()
		if view.visible: failures.append("Escape did not close "+id)
	# All members remain independently timed and all constructed entrances
	# are collision-safe and reachable (including old save position recovery).
	state.tick(state.production_real_seconds(30.0))
	if not world._targets_accessible(): failures.append("constructed homes block map")
	for id in world.HOUSE_TARGETS:
		state.vitals.refill()
		world.player = world.RANCH_ENTRANCES[id]
		_press(world,KEY_E)
		var view = world.ranch_view
		if not view.visible or view.house_id != id:
			failures.append("built building inaccessible "+id)
			continue
		for i in range(state.Housing.SPECS[id].targets.size()):
			var animal: int = state.Housing.SPECS[id].targets[i]
			_activate(view._rows[i].collect)
			if state.animal_state(animal)!=0: failures.append("collect failed for "+str(animal))
		_escape()
	if reachable.has(19):
		world.set("player", Vector2(reachable[19]))
		var old_day: int = state.day
		_press(world, KEY_E)
		if state.day != old_day + 1 or state.minute_of_day != 360:
			failures.append("E at home did not advance day to 06:00")
	# Import must make the original looping soundtrack available; the
	# headless driver intentionally does not physically play it.
	var audio_player: AudioStreamPlayer = world.get("music")
	if audio_player == null or not audio_player.stream is AudioStreamOggVorbis:
		failures.append("game music asset did not import")
	elif not audio_player.stream.loop or absf(audio_player.stream.get_length() - 32.0) > 0.5:
		failures.append("game music duration/loop not configured")
	var music_before: bool = world.get("music_enabled")
	var music_event := InputEventKey.new()
	music_event.physical_keycode = KEY_M
	music_event.pressed = true
	world.call("_input", music_event)
	if bool(world.get("music_enabled")) == music_before:
		failures.append("M did not change music toggle")
	world.call("_input", music_event)
	if bool(world.get("music_enabled")) != music_before:
		failures.append("M did not restore music toggle")
	if failures.is_empty():
		print("ACCESSIBILITY TEST PASS: reached all %d targets via collision-safe path (%d reachable grid samples), E/F dispatch, every shared livestock building + real panel controls, repeat-key guard." % [EXPECTED_TARGETS, seen.size()])
		quit(0)
	else:
		for message in failures:
			printerr("FAIL: ", message)
		quit(1)

func _press(world, key: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	event.echo = echo
	world.call("_unhandled_key_input", event)

func _activate(button: Button) -> void:
	button.grab_focus()
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ENTER
		event.physical_keycode = KEY_ENTER
		event.pressed = down
		root.push_input(event,true)

func _escape() -> void:
	for down in [true,false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = down
		root.push_input(event,true)
