extends SceneTree
## Exercise the live Korean mine view, including actual paint calls, input,
## time-based repeat and the return signal. No user:// storage is touched.
const State = preload("res://scripts/game_state.gd")
const MineView = preload("res://scripts/mine_view.gd")

class Probe extends MineView:
	var drawn := 0
	var overflow: Array[String] = []
	func _text(value: String, x: int, baseline: int, width: int, size_px := 12, tint := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
		drawn += 1
		var extent := _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,9)
		if x < 0 or x + width > 640 or baseline > 357 or baseline < size_px or extent.x > width:
			overflow.append(value)
		super._text(value,x,baseline,width,size_px,tint,align)

var errors: Array[String] = []
var exits := 0
var farm := State.new()
var view := Probe.new()

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, why: String) -> void:
	if not value:
		errors.append(why)

func key(code: Key, pressed := true, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	event.echo = echo
	view._input(event)

func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640,360)
	host.add_child(view)
	view.returned.connect(func(): exits += 1)
	check(not view.visible, "mine initially closed")
	view.open_mine(farm)
	await process_frame
	await process_frame
	check(view.visible and view.size == Vector2(640,360), "full 640x360 viewport")
	check(view._font.has_char("광".unicode_at(0)), "Korean font fallback")
	check(view.drawn > 0, "map drawn")
	check(farm.mine.pos == Vector2i(1,1),"spawn at first entrance")
	key(KEY_LEFT)
	check(farm.mine.pos == Vector2i(1,1),"blocked by wall")
	key(KEY_D)
	key(KEY_D,true,true)
	check(farm.mine.pos == Vector2i(2,1),"move once ignoring echo")
	check(view._hero_face==Vector2.RIGHT,"mine actor turns whole body toward movement")
	view._process(0.31)
	check(farm.mine.pos == Vector2i(3,1),"control held to walk")
	key(KEY_D,false)
	view._process(0.31)
	check(farm.mine.pos == Vector2i(3,1),"release stops repeat")
	check(view._hero_visual.distance_to(view._cell_center())<0.6,"visual interpolation settles to authoritative cell")
	key(KEY_RIGHT)
	key(KEY_RIGHT,false)
	check(view._hint().contains("구리"),"action hint")
	key(KEY_E)
	key(KEY_E)
	check(farm.item_count("copper") == 2,"claim only once")
	farm.mine.pos = Vector2i(12,6)
	key(KEY_E)
	check(view._seal_open and not farm.mine.fighting,"first interaction inspects the seal")
	key(KEY_E,true,true)
	key(KEY_1)
	key(KEY_D)
	view._process(0.35)
	check(farm.mine.pos==Vector2i(12,6) and view._seal_open and not farm.mine.fighting,"no key repeat or movement through omen")
	key(KEY_ESCAPE)
	check(view.visible and not view._seal_open and not farm.mine.fighting and exits==0,"decline and remain in mine")
	key(KEY_E)
	key(KEY_ENTER)
	check(farm.mine.fighting,"opt-in fight")
	var before_arena := view.drawn
	await process_frame
	await process_frame
	check(view.drawn > before_arena and farm.mine.turn == 1,"arena drawn, turn paused")
	key(KEY_2)
	check(farm.mine.turn == 2 and farm.mine.empowered,"guard")
	key(KEY_1)
	check(farm.mine.enemy_hp == 7 and farm.mine.hp < 30,"powered attack")
	farm.add_item("milk",1)
	key(KEY_3)
	check(farm.item_count("milk") == 0,"milk used")
	key(KEY_ESCAPE)
	check(view.visible and not farm.mine.fighting and exits == 0,"Esc flees first")
	key(KEY_E)
	key(KEY_E)
	key(KEY_4)
	check(view.visible and not farm.mine.fighting and exits == 0,"number key flees")
	key(KEY_E)
	key(KEY_E)
	key(KEY_1)
	key(KEY_2)
	key(KEY_1)
	check(farm.item_count("prism") == 1 and not farm.mine.fighting,"victory and crystal")
	for floor_no in [1,2]:
		farm.mine.floor_index = floor_no
		farm.mine.pos = Vector2i(1,1)
		view.queue_redraw()
		await process_frame
		await process_frame
		farm.mine.pos = Vector2i(1,7) if floor_no == 1 else Vector2i(13,1)
		key(KEY_E)
		await process_frame
		key(KEY_E)
		await process_frame
		check(farm.mine.fighting,"deeper floor guardian %d" % floor_no)
		if floor_no == 1:
			var mana_before: int = farm.vitals.mana
			var enemy_before: int = farm.mine.enemy_hp
			key(KEY_5)
			check(farm.vitals.mana == mana_before - 8 and farm.mine.enemy_hp == enemy_before - 11,"skill command spends mana and deals damage")
		key(KEY_4)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(not view.visible and exits == 1 and farm.mine.exited,"one return signal")
	var wounded: int = farm.vitals.health
	view.open_mine(farm)
	check(farm.mine.hp == wounded,"reentry retains wounds")
	key(KEY_E)
	check(not view.visible and exits == 2,"return from entrance")
	view.open_mine(farm)
	farm.mine.pos = Vector2i(12,6)
	# The first guardian was claimed, so no new combat can occur today.
	key(KEY_E)
	check(not farm.mine.fighting,"defeated guardian persists")
	farm.mine.floor_index = 2
	farm.mine.pos = Vector2i(13,1)
	farm.mine.hp = 1
	key(KEY_E)
	key(KEY_E)
	key(KEY_1)
	check(not view.visible and exits == 3 and farm.item_count("copper") == 2,"defeat exits with haul")
	check(view.overflow.is_empty(),"all text fits " + str(view.overflow))
	check(not view.open_mine(farm) and not view.visible,"zero HP denies entry")
	if errors.is_empty():
		print("MINE VIEW TEST PASS: three floors, Korean text bounds, repeat movement, mining, combat options, retreat, victory, safe defeat and exit.")
		quit(0)
	else:
		for why in errors:
			printerr("FAIL: ",why)
		quit(1)
