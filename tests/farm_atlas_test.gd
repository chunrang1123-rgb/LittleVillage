extends SceneTree
const Atlas = preload("res://scripts/farm_atlas.gd")
const Farm = preload("res://scripts/game_state.gd")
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
		check(not atlas.visible and text == atlas.points[atlas.choice][0], "valid hidden selection")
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
	var farm := Farm.new()
	farm.start_farm()
	farm.companion.adopt("dog")
	atlas.open_map(Vector2(-92,25),farm)
	check(atlas._player == Vector2(-92,25) and atlas.choice == 18, "signed player in compost corner")
	check(atlas._project(Vector2(-265,-164)) == Atlas.MAP.position and atlas._project(Vector2(1460,640)) == Atlas.MAP.end, "expanded projection")
	check(atlas.points.size() == 20, "stones hidden in year one")
	check(atlas.points[0][1] == Vector2(372,165) and atlas.points[7][1] == Vector2(-85,286), "house and sheltered coop")
	check(atlas.points[2][1] == Vector2(230,257) and atlas.points[1][1] == Vector2(458,247), "well and garden")
	check(atlas.points[3][1] == Vector2(164,164) and atlas.points[17][1] == Vector2(239,169), "walkable orchard targets")
	check(atlas.points[14][1] == Vector2(-222,66) and atlas.points[19][1] == Vector2(-215,153), "both western forage sites")
	_check_frontier(atlas)
	await process_frame
	_click(atlas.points[7][2])
	check("안전" in atlas._title.text, "sheltered yard")
	_key(KEY_ENTER)
	check(routes.back() == Vector2(-85,286), "negative waypoint emitted intact")
	farm.day = 113
	farm._housing.levels["coop"] = 2
	farm.fields.beds.append(Vector2(123,498))
	atlas.open_map(Vector2(515,-115),farm)
	check(atlas.points.size() == 24 and atlas.points[atlas.choice][0] == "현무" and atlas.points[21][1] == Vector2(-218,245), "guardian locations after year one")
	check(atlas.points[7][1] == Vector2(1020,292), "upgraded coop moves east")
	_check_frontier(atlas)
	await process_frame
	_click(atlas.points[7][2])
	check("울타리 밖" in atlas._title.text, "open pasture")
	_key(KEY_ESCAPE)
	atlas.open_map(Vector2(372,223))
	check(atlas.points == Atlas.LANDMARKS and not atlas._names.back().visible, "expanded labels cleared on legacy map")
	atlas.close_map()
	host.queue_free()
	await process_frame
	if failures == 0:
		print("FARM ATLAS PASS: %d landmarks including shared facilities, player orientation, selection, focus restore, click targets, labels and cancellation" % Atlas.LANDMARKS.size())
	quit(0 if failures == 0 else 1)

func _check_frontier(atlas) -> void:
	for i in atlas.points.size():
		var entry: Array = atlas.points[i]
		var bounds: Rect2 = atlas._names[i].get_rect()
		check(Atlas.MAP.encloses(bounds), "on map " + entry[0])
		for j in i:
			check(not bounds.intersects(atlas._names[j].get_rect()), "separate label " + entry[0])
		check(not bounds.has_point(atlas._project(atlas._player)), "player visible " + entry[0])
		_click(entry[2])
		check(atlas.choice == i, "select label " + entry[0])
		_click(atlas._project(entry[1]))
		check(atlas.choice == i, "select marker " + entry[0])
		for c in [atlas._names[i],atlas._hint,atlas._title]:
			var f: Font = c.get_theme_font("font")
			var pixels: int = c.get_theme_font_size("font_size")
			check(f.get_string_size(c.text,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x <= c.size.x + 1, "fits " + c.text)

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
