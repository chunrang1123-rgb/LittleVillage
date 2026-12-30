extends SceneTree
## Independent QA: reachability through the actual movement collision function
## and keyboard-handler dispatch for planting/fertilizing. Uses NO save files.

const MainScene = preload("res://scenes/main.tscn")
const EXPECTED_TARGETS := 12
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
	# The 960x640 map has fewer than 10,000 nodes on this grid.
	while cursor < queue.size() and cursor < 20000:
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
	for i in range(EXPECTED_TARGETS):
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
	if failures.is_empty():
		print("ACCESSIBILITY TEST PASS: reached all %d targets via collision-safe path (%d reachable grid samples), E/F dispatch and repeat-key guard." % [EXPECTED_TARGETS, seen.size()])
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
