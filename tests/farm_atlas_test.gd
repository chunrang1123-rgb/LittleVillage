extends SceneTree
const Atlas = preload("res://scripts/farm_atlas.gd")
var failures := 0
var routes: Array[Vector2] = []
var cancels := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640,360)
	var previous := Button.new()
	host.add_child(previous)
	previous.grab_focus()
	var atlas := Atlas.new()
	host.add_child(atlas)
	atlas.selected.connect(func(where: Vector2, text: String):
		check(not atlas.visible and text == Atlas.LANDMARKS[atlas.choice][0], "valid hidden selection")
		routes.append(where)
	)
	atlas.cancelled.connect(func():
		check(not atlas.visible, "hidden before cancel")
		cancels += 1
	)
	check(not atlas.visible, "initially closed")
	atlas.open_map(Vector2(372,223))
	check(atlas.has_focus() and atlas.choice == 0, "focus and nearest landmark")
	_key(KEY_RIGHT)
	check(atlas.choice != 0, "arrows change waypoint")
	_key(KEY_ESCAPE)
	check(cancels == 1 and routes.is_empty() and previous.has_focus(), "cancel restores focus without selection")
	atlas.open_map(Vector2(802,100))
	_key(KEY_ENTER)
	check(routes == [Vector2(802,100)], "forest marker")
	atlas.open_map(Vector2(372,223))
	for i in range(Atlas.LANDMARKS.size()):
		check(atlas.choice == i, "tab cycle through landmarks")
		for c in atlas.get_children():
			if c is Label:
				var f: Font = c.get_theme_font("font")
				var pixels: int = c.get_theme_font_size("font_size")
				check(f.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x <= c.size.x + 1, "label fits " + c.text)
		for j in range(i):
			check(not atlas._names[i].get_rect().intersects(atlas._names[j].get_rect()), "non-overlapping map landmarks")
		_key(KEY_TAB)
	check(atlas.choice == 0, "cycle wraps")
	for i in range(Atlas.LANDMARKS.size()):
		_click(Atlas.LANDMARKS[i][2])
		check(atlas.choice == i, "select by landmark label")
		_click(atlas._project(Atlas.LANDMARKS[i][1]))
		check(atlas.choice == i, "select by marker")
	_click(Atlas.CONFIRM.get_center())
	check(routes.size() == 2 and routes.back() == Atlas.LANDMARKS.back()[1], "mouse confirm")
	atlas.open_map(Vector2.ZERO)
	_key(KEY_G)
	atlas.open_map(Vector2.ZERO)
	_click(Atlas.CANCEL.get_center())
	atlas.open_map(Vector2.ZERO)
	await process_frame
	await process_frame
	atlas.close_map()
	check(cancels == 3 and routes.size() == 2, "G and mouse cancel, no duplicate callback")
	host.queue_free()
	await process_frame
	if failures == 0:
		print("FARM ATLAS PASS: %d landmarks including shared facilities, player orientation, selection, focus restore, click targets, labels and cancellation" % Atlas.LANDMARKS.size())
	quit(0 if failures == 0 else 1)

func _key(code: int) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = true
	root.push_input(e,true)

func _click(point: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = point
	e.pressed = true
	root.push_input(e,true)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
