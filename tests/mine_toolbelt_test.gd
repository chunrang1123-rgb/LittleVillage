extends SceneTree

const State = preload("res://scripts/game_state.gd")
const Belt = preload("res://scripts/toolbelt.gd")
const MineView = preload("res://scripts/mine_view.gd")
var view := MineView.new()
var farm := State.new()
var belt := Belt.new()
var errors: Array[String] = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, why: String) -> void:
	if not ok:
		errors.append(why)

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	view._input(event)
	event.pressed = false
	view._input(event)

func click(point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = view.get_global_transform_with_canvas() * point
	event.pressed = true
	view._input(event)

func _run() -> void:
	var path := "user://mine_toolbelt_test_%s.json" % Time.get_ticks_usec()
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640,360)
	host.add_child(view)
	view.set_toolbelt(belt,path)
	view.open_mine(farm)
	_check(view._belt_view.visible, "mine exploration has a mirrored toolbar")
	key(KEY_0)
	key(KEY_R)
	_check(view.visible and not farm.mine.exited, "pickaxe on entrance does not exit")
	for i in range(3):
		key(KEY_D)
	key(KEY_2)
	key(KEY_R)
	_check(farm.item_count("copper") == 0, "wrong tool cannot mine")
	key(KEY_B)
	key(KEY_D)
	key(KEY_E)
	key(KEY_R)
	_check(view._editing() and farm.mine.pos == Vector2i(4,1) and farm.item_count("copper")==0,"modal editor suppresses mining/movement")
	click(view._belt_view._palette_rect(Belt.TOOL_IDS.find("pickaxe")).get_center())
	var replay := Belt.new()
	replay.select(1)
	_check(replay.load_layout(path) and replay.selected_tool() == "pickaxe", "mine layout edit persisted")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	key(KEY_ESCAPE)
	_check(view.visible and not view._editing(),"escape editor first")
	key(KEY_R)
	_check(farm.item_count("copper") == 2 and view._impacts.size() == 1, "R pick mining creates feedback")
	key(KEY_R)
	_check(farm.item_count("copper") == 2 and view._impacts.size() == 1,"stale press creates no false impact")
	await process_frame
	await process_frame
	view._process(0.9)
	_check(view._impacts.is_empty(),"transient mining effects cleared")
	farm.mine.pos = Vector2i(12,1)
	key(KEY_TAB)
	click(view._belt_view._slot_rect(3).get_center())
	_check(belt.active_row == 1 and belt.selected_tool() == "pickaxe" and farm.item_count("iron")==0,"shared slot click selects tool only")
	click(view._cell_center())
	_check(farm.item_count("iron")==2, "map click mines occupied vein")
	farm.mine.pos = Vector2i(12,6)
	key(KEY_R)
	_check(not farm.mine.fighting, "pick cannot initiate fight")
	key(KEY_5)
	key(KEY_R)
	_check(view._seal_open and not farm.mine.fighting and not view._belt_view.visible,"empty hand offers a choice")
	click(view.SEAL_NO.get_center())
	_check(not view._seal_open and not farm.mine.fighting and view._belt_view.visible,"mouse decline safely returns to map")
	click(view._cell_center())
	click(view.SEAL_YES.get_center())
	_check(farm.mine.fighting and not view._belt_view.visible and view._impacts.is_empty(), "hand interaction starts fight, hides toolbar and resets effects")
	key(KEY_TAB)
	key(KEY_B)
	key(KEY_1)
	_check(belt.active_row == 1 and belt.selected_index == 4 and not view._editing(), "combat never changes belt selection")
	_check(farm.mine.enemy_hp == 13 and view._impacts.size() == 2, "combat HP and hit numbers")
	await process_frame
	await process_frame
	key(KEY_2)
	_check(farm.mine.empowered and view._impacts.size() >= 2, "guard feedback")
	click(view._button_rect(0).get_center())
	_check(not farm.mine.fighting and farm.item_count("prism")==1 and view._belt_view.visible,"combat click wins and restores belt")
	_check(view._impacts.size()==1 and view._impacts[0].label.contains("+1"),"victory feedback")
	key(KEY_ESCAPE)
	_check(not view.visible and not view._belt_view.visible and view._impacts.is_empty(), "exit resets toolbar and transient feedback")
	if errors.is_empty():
		print("MINE TOOLBELT TEST PASS: isolated layout edit/reload, hand/pick keyboard and clicks, feedback expiry, editor suppression and battle hotkey isolation.")
	else:
		for why in errors:
			printerr("FAIL: ",why)
	quit(0 if errors.is_empty() else 1)
