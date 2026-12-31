extends SceneTree

const Belt = preload("res://scripts/toolbelt.gd")
const View = preload("res://scripts/toolbelt_view.gd")
var _errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		_errors.append(message)

func _run() -> void:
	var path := "user://toolbelt_test_%d.json" % OS.get_process_id()
	var belt := Belt.new()
	_check(belt.row_slots(0).size() == 10 and belt.row_slots(1).size() == 10, "two sets of ten slots")
	_check(belt.selected_tool() == "hand", "default first slot")
	_check(belt.select(9) and belt.selected_tool() == "pickaxe", "number zero slot")
	belt.swap()
	_check(belt.active_row == 1 and belt.selected_index == 9 and belt.selected_tool() == "", "swap retains slot index")
	belt.swap()
	_check(belt.selected_tool() == "pickaxe", "swap back")
	_check(not belt.select(-1) and not belt.select(10) and belt.selected_index == 9, "invalid index rejected")
	_check(not belt.assign(-1, 1, "axe") and not belt.assign(0, 10, "axe") and not belt.assign(0, 0, "missing"), "invalid assignment rejected")
	var slots := belt.row_slots(0)
	slots[9] = "axe"
	_check(belt.selected_tool() == "pickaxe", "detached row data")
	belt.assign(0, 9, "axe")
	_check(belt.save_layout(path), "save layout")
	var restored := Belt.new()
	_check(restored.load_layout(path) and restored.row_slots(0)[9] == "axe", "restore custom assignment")
	_check(restored.assign(0, 9, "water") and restored.save_layout(path), "atomic overwrite")
	_check(belt.load_layout(path) and belt.selected_tool() == "water", "read replacement")
	var bad := FileAccess.open(path, FileAccess.WRITE)
	bad.store_string('{"version":1,"rows":[["unknown"]]}')
	bad.close()
	_check(not belt.load_layout(path) and belt.selected_tool() == "water", "corrupt config preserves layout")
	var view := View.new()
	root.add_child(view)
	view.setup(belt, path)
	_check(view.handle_key(KEY_0) and belt.selected_index == 9, "hotkey 0 selects last slot")
	_check(view.handle_key(KEY_KP_1) and belt.selected_index == 0, "keypad supported")
	_check(view.handle_key(KEY_TAB) and belt.active_row == 1, "tab swaps set")
	_check(view.handle_key(KEY_B) and view.editor_open, "editor opened")
	_check(view.handle_key(KEY_E), "editor prevents farm actions")
	_check(view.handle_click(Vector2(145, 100)) and belt.active_row == 1, "mouse set B")
	_check(view.handle_click(Vector2(75 + 2 * 49 + 15, 274)) and belt.selected_index == 2, "mouse slot 3")
	_check(view.handle_click(view._palette_rect(Belt.TOOL_IDS.find("axe")).get_center()) and belt.selected_tool() == "axe", "click assigns axe")
	_check(restored.load_layout(path) and restored.row_slots(1)[2] == "axe", "editor persisted")
	_check(view.handle_click(view._palette_rect(Belt.TOOL_IDS.find("")).get_center()) and belt.selected_tool() == "", "clear selected slot")
	_check(view.handle_key(KEY_ESCAPE) and not view.editor_open, "escape closes editor")
	_check(not view.handle_key(KEY_E) and not view.handle_click(Vector2(100,160)), "rest of world receives actions")
	_check(view.handle_click(Vector2(35,276)) and belt.active_row == 0, "mouse swap")
	view.hide()
	_check(not view.handle_key(KEY_1) and not view.handle_click(Vector2(90,270)), "hidden view consumes nothing")
	view.show()
	var original_area := view.bar_bounds().get_area()
	view.set_compact(true)
	var compact_area := view.bar_bounds()
	_check(compact_area.get_area() < original_area * 0.55, "compact strip covers less than 55% of wide area")
	_check(not compact_area.intersects(Rect2(450,300,180,52)), "compact strip leaves lower-right space free")
	for index in range(Belt.SLOT_COUNT):
		var slot := view._slot_rect(index)
		_check(compact_area.encloses(slot), "compact slot fully inside strip")
		_check(view.handle_click(slot.get_center()) and belt.selected_index == index, "compact slot click")
		if index > 0:
			_check(not view._slot_rect(index-1).intersects(slot), "compact adjacent hitboxes stay separate")
	_check(not view.handle_click(Vector2(550,330)), "vitals area does not act as a slot")
	_check(view.handle_click(view._set_bounds().get_center()) and belt.active_row == 1, "compact set button")
	_check(view.handle_click(view._edit_bounds().get_center()) and view.editor_open, "compact edit button")
	_check(view.bar_bounds().get_area() == original_area, "editor temporarily expands toolbar")
	_check(view.handle_click(view._slot_rect(4).get_center()) and belt.selected_index == 4, "expanded editor selects slot")
	_check(view.handle_click(view._palette_rect(Belt.TOOL_IDS.find("axe")).get_center()) and belt.selected_tool() == "axe", "compact editor assigns tool")
	_check(view.handle_key(KEY_ESCAPE) and view.bar_bounds() == compact_area, "editor close restores compact toolbar")
	await process_frame
	view.handle_key(KEY_B)
	# Let a rendered frame execute drawing, including the Korean text and icons.
	await process_frame
	await process_frame
	view.close_editor()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	if _errors.is_empty():
		print("TOOLBELT TEST PASSED")
	else:
		for error in _errors:
			push_error(error)
	quit(0 if _errors.is_empty() else 1)
