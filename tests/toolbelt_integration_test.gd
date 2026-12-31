extends SceneTree
const MainScene = preload("res://scenes/main.tscn")
var failures: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)

func key(world, code: Key, repeat := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	e.echo = repeat
	world._input(e)
	world._unhandled_key_input(e)

func click(world, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at
	world._input(e)

func _run() -> void:
	var world = MainScene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	var path := "user://belt_integration_%d.json" % OS.get_process_id()
	world.toolbelt_view.setup(world.toolbelt, path)
	world.player = world.PLOTS[0]
	world.camera.position = world.player
	await process_frame
	key(world, KEY_2)
	check(world.toolbelt.selected_tool() == "seed", "2 selects seed")
	key(world, KEY_R)
	check(world.state.crop_states[0] == 1 and world.state.seeds == 3, "R plants")
	check(world.impact.remaining > 0 and world.impact.tool == "seed", "successful tool triggers impact")
	world.impact.advance(1.0)
	var before: Dictionary = world.state.snapshot()
	key(world, KEY_R)
	check(world.state.snapshot() == before and world.impact.remaining == 0, "wrong state has no cost or false impact")
	key(world, KEY_3)
	key(world, KEY_R)
	check(world.state.crop_states[0] == 2, "water with selected tool")
	key(world, KEY_TAB)
	check(world.toolbelt.active_row == 1 and world.toolbelt.selected_index == 2, "Tab keeps selected index")
	key(world, KEY_TAB)
	key(world, KEY_B)
	check(world.toolbelt_view.editor_open, "B opens editor")
	before = world.state.snapshot()
	key(world, KEY_E)
	key(world, KEY_R)
	check(world.state.snapshot() == before, "editor blocks underlying actions")
	click(world, Vector2(75 + 4 * 49 + 10, 280))
	click(world, world.toolbelt_view._palette_rect(world.toolbelt.TOOL_IDS.find("axe")).get_center())
	check(world.toolbelt.row_slots(0)[4] == "axe", "click palette reassigns selected slot")
	check(FileAccess.file_exists(path), "layout persisted independently")
	key(world, KEY_ESCAPE)
	check(not world.toolbelt_view.editor_open, "Esc closes editor")
	key(world, KEY_0)
	check(world.toolbelt.selected_tool() == "pickaxe", "0 selects tenth slot")
	key(world, KEY_TAB, true)
	check(world.toolbelt.active_row == 0, "echo doesn't switch row")
	for i in range(20):
		world._adjust_zoom(1)
	check(is_equal_approx(world.zoom_target, 1.6), "max zoom clamp")
	for i in range(20):
		world._adjust_zoom(-1)
	check(is_equal_approx(world.zoom_target, 0.85), "min zoom clamp")
	world.title_screen.show()
	before = world.state.snapshot()
	key(world, KEY_E)
	check(world.state.snapshot() == before, "title blocks work")
	world._start_from_title(false)
	check(world.book.visible and not world.title_screen.visible, "new start opens orientation")
	world._close_book()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: toolbelt world integration, impact, editor, title, zoom.")
		quit(0)
	else:
		for f in failures:
			printerr("FAIL: ", f)
		quit(1)
