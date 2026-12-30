extends Node2D
## Farm presentation and input. Authoritative single-player simulation lives in GameState.
## All art is original, drawn with pixel-aligned primitives.

const MAP := Vector2(960, 640)
const WALK_SPEED := 86.0
const RUN_SPEED := 144.0
const REACH := 36.0
const GameState = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
const START_POSITION := Vector2(494, 358)
const PLOTS := [Vector2(424, 280), Vector2(472, 280), Vector2(424, 328), Vector2(472, 328)]
const SELL := Vector2(572, 332)
const SEEDS := Vector2(572, 282)
const HOUSE := Rect2(296, 132, 152, 72)
const POND := Rect2(650, 250, 184, 126)
const TREES := [Vector2(114, 156), Vector2(192, 240), Vector2(101, 342), Vector2(232, 101), Vector2(582, 123), Vector2(745, 142), Vector2(866, 190), Vector2(865, 440), Vector2(743, 508), Vector2(166, 512), Vector2(306, 530), Vector2(527, 532)]
var state := GameState.new()
var player := START_POSITION
var facing := Vector2.DOWN
var walking := false
var walk_phase := 0.0
var obstacles: Array[Rect2] = []
var camera: Camera2D
var hud_stats: Label
var hud_clock: Label
var hud_action: Label
var hud_tip: Label
var hud_message: Label
var message := "Welcome! Plant your first carrot."
var message_time := 4.0

func _ready() -> void:
	# Feet-based collision, independent of the taller visual sprites.
	obstacles.append(HOUSE)
	obstacles.append(POND)
	for tree in TREES:
		obstacles.append(Rect2(tree - Vector2(9, 10), Vector2(18, 16)))
	camera = Camera2D.new()
	camera.position = player
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(MAP.x)
	camera.limit_bottom = int(MAP.y)
	add_child(camera)
	camera.make_current()
	_make_hud()
	_update_hud()
	if "--self-test" in OS.get_cmdline_user_args():
		_run_self_test.call_deferred()

func _physics_process(delta: float) -> void:
	var direction := Vector2(
		int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),
		int(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	)
	walking = direction.length_squared() > 0.0
	if walking:
		direction = direction.normalized()
		facing = direction
		var speed := RUN_SPEED if Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
		var next := _move_with_collision(player, direction * speed * delta)
		if next != player:
			walk_phase += delta * 13.0
		player = next
	else:
		walk_phase = 0.0
	state.tick(delta)
	message_time = maxf(0.0, message_time - delta)
	camera.position = player.round()
	_update_hud()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	match key:
		KEY_E:
			_interact()
		KEY_K:
			_save_game()
		KEY_L:
			_load_game()
		_:
			return
	_update_hud()
	queue_redraw()
	get_viewport().set_input_as_handled()

func _save_game(path: String = "") -> bool:
	var error: String = SaveStore.save_game(state, player) if path.is_empty() else SaveStore.save_game(state, player, path)
	if not error.is_empty():
		_notify("Save failed: " + error)
		return false
	_notify("Game saved. Press L to restore your progress.")
	return true

func _load_game(path: String = "") -> bool:
	var result: Dictionary = SaveStore.load_game(state) if path.is_empty() else SaveStore.load_game(state, path)
	if not result.get("ok", false):
		_notify("Load failed: " + str(result.get("error", "Unknown error.")))
		return false
	var restored_position: Vector2 = result.get("position", START_POSITION)
	var blocked := _is_blocked(restored_position)
	player = START_POSITION if blocked else restored_position
	walking = false
	walk_phase = 0.0
	camera.position = player.round()
	camera.reset_smoothing()
	if blocked:
		_notify("Game loaded. Returned to farm entrance (saved position blocked).")
	else:
		_notify("Game loaded. Your farm progress is restored.")
	_update_hud()
	queue_redraw()
	return true

func _is_blocked(at: Vector2) -> bool:
	var feet := Rect2(at - Vector2(6, 5), Vector2(12, 7))
	if at.x < 10.0 or at.y < 36.0 or at.x > MAP.x - 10.0 or at.y > MAP.y - 8.0:
		return true
	for obstacle in obstacles:
		if feet.intersects(obstacle):
			return true
	return false

func _move_with_collision(from: Vector2, amount: Vector2) -> Vector2:
	# Move each axis independently so walking against corners slides naturally.
	var at := from
	var horizontal := at + Vector2(amount.x, 0)
	if not _is_blocked(horizontal):
		at = horizontal
	var vertical := at + Vector2(0, amount.y)
	if not _is_blocked(vertical):
		at = vertical
	return at

func _target() -> int:
	# 0..3 = plots, 4 = seed stall, 5 = sales basket, -1 = not nearby.
	var best := -1
	var distance := REACH
	for i in range(PLOTS.size()):
		var d: float = player.distance_to(PLOTS[i])
		if d < distance:
			best = i
			distance = d
	var seed_d := player.distance_to(SEEDS)
	if seed_d < distance:
		best = 4
		distance = seed_d
	if player.distance_to(SELL) < distance:
		best = 5
	return best

func _interact() -> void:
	_notify(state.perform_action(_target()))

func _notify(text: String) -> void:
	message = text
	message_time = 4.0

func _make_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	_panel(root, Rect2(10, 8, 620, 60), Color("#263d30"), Color("#b0b789"))
	_label(root, Vector2(23, 12), 15, Color("#f7e7af"), "LittleVillage / Spring Farm")
	hud_clock = _label(root, Vector2(376, 13), 14, Color("#f7e7af"), "")
	hud_clock.size.x = 235.0
	hud_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hud_stats = _label(root, Vector2(23, 31), 13, Color("#f7e7af"), "")
	hud_tip = _label(root, Vector2(23, 49), 10, Color("#bde3b3"), "WASD / Arrows: move   Shift: run   E: interact   K: save   L: load")
	_panel(root, Rect2(10, 305, 620, 45), Color("#263d30"), Color("#b0b789"))
	hud_action = _label(root, Vector2(23, 312), 13, Color("#fff3c7"), "")
	hud_message = _label(root, Vector2(23, 329), 10, Color("#bde3b3"), "")
	hud_message.size.x = 594.0
	hud_message.clip_text = true

func _panel(parent: Control, bounds: Rect2, color: Color, border: Color) -> void:
	var panel := Panel.new()
	panel.position = bounds.position
	panel.size = bounds.size
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)

func _label(parent: Control, at: Vector2, font_size: int, tint: Color, value: String) -> Label:
	var label := Label.new()
	label.position = at
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", tint)
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func _update_hud() -> void:
	hud_clock.text = state.time_text()
	hud_stats.text = "Coins %d   Seeds %d   Carrots %d" % [state.coins, state.seeds, state.carrots]
	var target := _target()
	if target == -1:
		hud_action.text = "Explore your farm"
	elif target == 4:
		hud_action.text = "E  Buy carrot seed (%d coins)" % GameState.SEED_PRICE
	elif target == 5:
		hud_action.text = "E  Sell all carrots (%d coins each)" % GameState.CROP_PRICE
	else:
		match state.crop_states[target]:
			GameState.CropState.EMPTY: hud_action.text = "E  Plant carrot seed"
			GameState.CropState.PLANTED: hud_action.text = "E  Water the seed"
			GameState.CropState.WATERED: hud_action.text = "Growing... %d sec" % ceili(state.crop_timers[target])
			GameState.CropState.RIPE: hud_action.text = "E  Harvest carrot"
	hud_message.text = message if message_time > 0.0 else "Green crate: buy seeds   |   Orange crate: sell harvest"

# Pixel-art primitives
func _r(x: float, y: float, w: float, h: float, tint: String) -> void:
	draw_rect(Rect2(x, y, w, h), Color(tint))

func _at(origin: Vector2, x: int, y: int, w: int, h: int, tint: String) -> void:
	_r(origin.x + x, origin.y + y, w, h, tint)

func _draw() -> void:
	_draw_land()
	_draw_cottage()
	_draw_pond()
	for i in range(PLOTS.size()):
		_draw_plot(PLOTS[i], i)
	_draw_crate(SEEDS, true)
	_draw_crate(SELL, false)
	# Draw depth-sorted trees and the player for natural canopy occlusion.
	var entities: Array[Dictionary] = []
	for tree in TREES:
		entities.append({"y": tree.y, "position": tree, "player": false})
	entities.append({"y": player.y, "position": player.round(), "player": true})
	entities.sort_custom(func(a, b): return a["y"] < b["y"])
	for entity in entities:
		if entity["player"]:
			_draw_player(entity["position"])
		else:
			_draw_tree(entity["position"])
	var target := _target()
	if target >= 0:
		var location: Vector2 = PLOTS[target] if target < 4 else (SEEDS if target == 4 else SELL)
		draw_rect(Rect2(location - Vector2(18, 18), Vector2(36, 36)), Color("#fff0ad"), false, 1.0)

func _draw_land() -> void:
	_r(0, 0, MAP.x, MAP.y, "#88ba70")
	for y in range(0, int(MAP.y), 16):
		for x in range(0, int(MAP.x), 16):
			var v := (x * 41 + y * 67 + (x * y) / 256) as int
			if posmod(v, 11) < 3:
				_r(x + 2, y + 9, 2, 3, "#71a55d")
				_r(x + 5, y + 7, 1, 4, "#71a55d")
			if posmod(v, 37) == 0:
				_r(x + 10, y + 3, 2, 2, "#f2e4a4")
	# Paths with dark edging and a light worn center.
	_r(354, 204, 38, 175, "#a9a06a")
	_r(357, 204, 32, 175, "#d9c585")
	_r(0, 374, 960, 48, "#a9a06a")
	_r(0, 378, 960, 40, "#dac78c")
	_r(518, 234, 36, 145, "#a9a06a")
	_r(522, 235, 28, 145, "#dac78c")
	for x in range(12, 960, 36):
		_r(x, 389 + (x % 19), 3, 2, "#c5b178")
	# Garden border and natural meadow patches.
	_r(392, 249, 112, 105, "#77a264")
	_r(397, 253, 102, 96, "#6e9757")
	for x in range(36, 930, 52):
		_r(x, 574 + (x % 13), 3, 4, "#f1d685")
		_r(x + 3, 578 + (x % 13), 2, 3, "#608f49")

func _draw_cottage() -> void:
	_at(HOUSE.position, -6, 7, 162, 71, "#699557")
	_at(HOUSE.position, 0, 0, 152, 72, "#885840")
	_at(HOUSE.position, 4, 28, 144, 40, "#e0bc89")
	_at(HOUSE.position, 4, 62, 144, 6, "#c08959")
	for x in range(7, 147, 16):
		_at(HOUSE.position, x, 29, 2, 31, "#cda775")
	# Broad tiled roof.
	_at(HOUSE.position, -10, -30, 172, 60, "#733c35")
	_at(HOUSE.position, -7, -27, 166, 52, "#a95a45")
	_at(HOUSE.position, -3, -25, 158, 8, "#c07452")
	for y in range(-16, 25, 9):
		_at(HOUSE.position, -7, y, 166, 2, "#88493d")
		for x in range(2, 150, 14):
			_at(HOUSE.position, x + (y % 4), y + 2, 1, 6, "#92493c")
	# Door and two windows.
	_at(HOUSE.position, 64, 40, 24, 32, "#684736")
	_at(HOUSE.position, 67, 43, 18, 29, "#986a48")
	_at(HOUSE.position, 81, 58, 3, 3, "#f2c36a")
	for x in [20, 111]:
		_at(HOUSE.position, x, 38, 21, 18, "#826b51")
		_at(HOUSE.position, x + 3, 41, 15, 12, "#9ecac5")
		_at(HOUSE.position, x + 10, 41, 2, 12, "#f0d4aa")
		_at(HOUSE.position, x + 3, 47, 15, 2, "#f0d4aa")
	_at(HOUSE.position, 112, -42, 17, 24, "#705245")
	_at(HOUSE.position, 110, -44, 21, 4, "#936b56")
	_at(HOUSE.position, 54, 73, 44, 5, "#b4a17f")

func _draw_pond() -> void:
	var p := POND.position
	_at(p, -4, -4, 192, 134, "#6c9b6e")
	_at(p, 0, 0, 184, 126, "#9ab675")
	_at(p, 6, 6, 172, 114, "#5f9cbc")
	_at(p, 11, 11, 162, 104, "#77b4c8")
	_at(p, 16, 16, 152, 94, "#85c1cd")
	for i in range(12):
		var x := 16 + ((i * 41) % 142)
		var y := 20 + ((i * 19) % 86)
		_at(p, x, y, 11, 2, "#b8d9d1")
		_at(p, x + 4, y + 3, 9, 1, "#69b0cb")
	for o in [Vector2(19, 19), Vector2(146, 89), Vector2(130, 19)]:
		_at(p + o, 0, 2, 13, 7, "#589768")
		_at(p + o, 2, 0, 9, 10, "#589768")
		_at(p + o, 6, 4, 4, 2, "#e8b9aa")
	for x in [10, 25, 158, 172]:
		_at(p, x, 3, 2, 9, "#436f49")
		_at(p, x + 3, 6, 2, 6, "#658b4b")

func _draw_plot(p: Vector2, i: int) -> void:
	_at(p, -20, -20, 40, 40, "#806649")
	_at(p, -18, -18, 36, 36, "#9d7047")
	_at(p, -16, -16, 32, 32, "#b5814d")
	if state.crop_states[i] == GameState.CropState.WATERED:
		_at(p, -16, -16, 32, 32, "#786048")
	for y in [-11, -1, 10]:
		_at(p, -15, y, 30, 2, "#946544")
	if state.crop_states[i] == GameState.CropState.PLANTED:
		_at(p, -3, -2, 6, 3, "#e3bf7c")
	elif state.crop_states[i] == GameState.CropState.WATERED:
		_at(p, -1, -9, 3, 11, "#377a4b")
		_at(p, -7, -6, 7, 4, "#9ed172")
		_at(p, 2, -11, 7, 5, "#74b05d")
	elif state.crop_states[i] == GameState.CropState.RIPE:
		for o in [Vector2(-8, 5), Vector2(7, -1)]:
			_at(p + o, -3, -6, 6, 13, "#d97c3c")
			_at(p + o, -2, -4, 2, 7, "#fac26e")
			_at(p + o, -1, -10, 3, 5, "#3d804e")
			_at(p + o, -6, -11, 6, 4, "#8dc567")
			_at(p + o, 2, -13, 6, 6, "#4f9d5e")

func _draw_crate(p: Vector2, is_seed: bool) -> void:
	_at(p, -15, -11, 31, 21, "#795b3a")
	_at(p, -13, -15, 27, 22, "#c18f5a")
	_at(p, -10, -12, 21, 8, "#604e39")
	_at(p, -11, -1, 23, 2, "#9d6c44")
	_at(p, -11, 5, 23, 2, "#9d6c44")
	var tint := "#86b866" if is_seed else "#eb9c50"
	_at(p, -8, -12, 5, 6, tint)
	_at(p, 0, -10, 6, 4, tint)
	_at(p, 6, -12, 3, 6, tint)
	# Icon sign at the top: leaf or carrot.
	_at(p, -8, -27, 16, 12, "#f8e6ac")
	_at(p, -6, -25, 12, 8, tint)
	_at(p, -1, -26, 2, 5, "#477951")

func _draw_tree(p: Vector2) -> void:
	_at(p, -14, -5, 28, 7, "#6f995c")
	_at(p, -5, -17, 10, 19, "#71513e")
	_at(p, -2, -16, 3, 17, "#a4774d")
	_at(p, -24, -37, 48, 20, "#38734a")
	_at(p, -20, -47, 40, 37, "#38734a")
	_at(p, -13, -53, 26, 40, "#38734a")
	_at(p, -21, -40, 42, 20, "#548e54")
	_at(p, -15, -49, 30, 39, "#62a65c")
	_at(p, -8, -48, 16, 14, "#77b76a")
	_at(p, -19, -27, 11, 6, "#477d4f")
	_at(p, 9, -32, 11, 4, "#87bd75")
	_at(p, -13, -40, 3, 2, "#a2ce77")

func _draw_player(p: Vector2) -> void:
	var step := roundi(sin(walk_phase) * 2.0) if walking else 0
	_at(p, -8, -3, 16, 4, "#608d51")
	_at(p, -6, -10 + step, 5, 9, "#334e55")
	_at(p, 1, -10 - step, 5, 9, "#334e55")
	_at(p, -6, -2 + step, 5, 3, "#5e483b")
	_at(p, 1, -2 - step, 5, 3, "#5e483b")
	_at(p, -8, -20, 16, 10, "#d0a74f")
	_at(p, -5, -19, 10, 11, "#3d8192")
	_at(p, -9, -16, 3, 6, "#e8b78a")
	_at(p, 6, -16, 3, 6, "#e8b78a")
	_at(p, -6, -31, 12, 12, "#e9b487")
	_at(p, -7, -32, 14, 6, "#704e39")
	_at(p, -10, -31, 20, 3, "#e1bc61")
	_at(p, -7, -36, 14, 6, "#c99a4f")
	if facing.y >= 0.0:
		_at(p, -4, -25, 2, 2, "#403731")
		_at(p, 2, -25, 2, 2, "#403731")

func _run_self_test() -> void:
	state = GameState.new()
	var ok := true
	ok = ok and _is_blocked(Vector2(700, 300))
	ok = ok and _is_blocked(Vector2(370, 170))
	ok = ok and _is_blocked(Vector2(114, 151))
	ok = ok and _is_blocked(Vector2(0, 350))
	ok = ok and _is_blocked(Vector2(200, 35))
	ok = ok and not _is_blocked(START_POSITION)
	ok = ok and _move_with_collision(Vector2(640, 300), Vector2(10, 0)).x == 640.0
	ok = ok and state.day == 1 and state.minute_of_day == 360
	# All four plots: planting alone must not grow a crop.
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		ok = ok and _target() == i
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.PLANTED
	ok = ok and state.seeds == 0
	state.tick(GameState.GROW_SECONDS * 2)
	ok = ok and state.day == 1 and state.minute_of_day > 360
	for i in range(PLOTS.size()):
		ok = ok and state.crop_states[i] == GameState.CropState.PLANTED
		player = PLOTS[i]
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.WATERED
	state.tick(GameState.GROW_SECONDS - 0.5)
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.WATERED
	ok = ok and state.carrots == 0
	state.tick(0.5)
	for i in range(PLOTS.size()):
		player = PLOTS[i]
		ok = ok and state.crop_states[i] == GameState.CropState.RIPE
		_interact()
		ok = ok and state.crop_states[i] == GameState.CropState.EMPTY
		_interact() # empty and no seeds: no duplicate harvest or negative inventory
		ok = ok and state.crop_states[i] == GameState.CropState.EMPTY and state.seeds == 0
	ok = ok and state.carrots == 4
	player = SELL
	_interact()
	ok = ok and state.coins == 80 and state.carrots == 0
	_interact()
	ok = ok and state.coins == 80
	player = SEEDS
	_interact()
	ok = ok and state.coins == 72 and state.seeds == 1
	state.coins = 0
	_interact()
	ok = ok and state.coins == 0 and state.seeds == 1
	state.perform_action(99)
	ok = ok and state.coins == 0 and state.seeds == 1

	# Real save/load helpers, isolated unique test slot; never touch the normal save.
	player = PLOTS[0]
	_interact()
	_interact()
	state.tick(1.0)
	var saved_day: int = state.day
	var saved_minute: int = state.minute_of_day
	var saved_timer: float = state.crop_timers[0]
	var test_path := "user://integration_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_msec()]
	var save_ok := _save_game(test_path)
	ok = ok and save_ok
	state.tick(5.0)
	state.coins = 31
	player = START_POSITION
	var load_ok := _load_game(test_path)
	ok = ok and load_ok
	ok = ok and player == PLOTS[0] and state.coins == 0 and state.seeds == 0
	ok = ok and state.day == saved_day and state.minute_of_day == saved_minute
	ok = ok and state.crop_states[0] == GameState.CropState.WATERED and is_equal_approx(state.crop_timers[0], saved_timer)
	# A valid save location may become obstructed after a future map edit.
	player = Vector2(700, 300)
	save_ok = _save_game(test_path)
	ok = ok and save_ok
	load_ok = _load_game(test_path)
	ok = ok and load_ok and player == START_POSITION
	for suffix in ["", ".tmp", ".bak", ".rollback"]:
		var cleanup_path: String = test_path + suffix
		if FileAccess.file_exists(cleanup_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(cleanup_path))
	if ok:
		print("LittleVillage integration self-test PASS: movement/collision, four plots, harvest/trade guards, clock progression, isolated save/load roundtrip, blocked-position fallback.")
		get_tree().quit(0)
	else:
		push_error("LittleVillage integration self-test FAILED.")
		get_tree().quit(1)
