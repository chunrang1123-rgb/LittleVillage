extends SceneTree
const State = preload("res://scripts/game_state.gd")
const Book = preload("res://scripts/farm_book.gd")
const Belt = preload("res://scripts/toolbelt.gd")
const Pack = preload("res://scripts/pack_view.gd")
var checks := 0
var failures := 0
var changes: Array[String] = []
var exits := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func key(code: int, echo := false) -> void:
	for down in [true,false]:
		var press := InputEventKey.new()
		press.keycode = code
		press.physical_keycode = code
		press.pressed = down
		press.echo = down and echo
		root.push_input(press,true)

func click(p: Vector2, double := false) -> void:
	for down in [true,false]:
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.position = p
		press.pressed = down
		press.double_click = double
		root.push_input(press,true)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var view := Pack.new()
	var farm := State.new()
	var belt := Belt.new()
	var book := Book.new()
	var path := "user://pack_probe_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	root.add_child(book)
	root.add_child(view)
	view.closed.connect(func(): exits+=1)
	view.changed.connect(func(note): changes.append(note))
	var original := farm.snapshot()
	view.open_pack(farm,belt,book,path)
	await process_frame
	check(view.visible and view.tab==0 and view.selected==0 and view._ids.size()==original.inventory.size(),"all initial stock")
	check(original==farm.snapshot() and changes.is_empty() and not FileAccess.file_exists(path),"no automatic action")
	key(KEY_TAB)
	check(view.tab==1 and not view._ids.has("rice_ball") and not view._ids.has("carrot_seed"),"basket filters")
	click(view._tab_rect(2).get_center())
	check(view.tab==2 and view._ids.size()==Belt.TOOL_IDS.size()-1 and not view._ids.has(""),"tools without empty slot")
	key(KEY_E)
	check(view._page()==1,"forward page")
	click(Pack.PREV.get_center())
	check(view.selected==0,"mouse page")
	key(KEY_RIGHT)
	key(KEY_DOWN)
	check(view.selected==1+Pack.COLS,"keyboard navigation")
	click(view._cell(view._ids.find("axe")).get_center())
	key(KEY_0)
	check(view._id()=="axe" and belt.selected_index==9,"slot and tool independently selected")
	key(KEY_ENTER)
	var restored := Belt.new()
	restored.select(9)
	check(restored.load_layout(path) and restored.selected_tool()=="axe" and changes.size()==1,"persists assignment")
	key(KEY_ENTER)
	check(changes.size()==1 and farm.snapshot()==original,"equipment costs no stock")
	view._select(view._ids.find("saw"))
	key(KEY_ENTER)
	check(belt.selected_tool()=="axe" and changes.size()==1,"saw requires crafting")
	farm.add_item("saw",1)
	click(Pack.USE.get_center())
	check(belt.selected_tool()=="saw" and farm.item_count("saw")==1,"crafted saw usable")
	key(KEY_I)
	check(not view.visible and exits==1,"I closes")
	farm.add_item("corn_seed",3)
	farm.add_item("shiitake",2)
	farm.add_item("truffle",1)
	farm.add_item("fish_dark_chub",1)
	farm.add_item("goat_milk",2)
	farm.add_item("rainroot",1)
	farm.add_item("iron",7)
	view.open_pack(farm,belt,book,path)
	view._select(view._ids.find("corn_seed"))
	key(KEY_ENTER)
	check(farm.selected_crop=="corn" and farm.item_count("corn_seed")==3 and not farm.can_plant("corn"),"selecting summer seed in spring consumes none")
	view._select(view._ids.find("rice_ball"))
	key(KEY_ENTER)
	check(view._pending.is_empty() and farm.item_count("rice_ball")==2,"cannot eat at full health")
	farm.vitals.stamina=10
	key(KEY_ENTER)
	key(KEY_ENTER,true)
	check(view._pending=="rice_ball" and farm.item_count("rice_ball")==2,"eating needs confirmation, ignores repeat")
	key(KEY_ESCAPE)
	check(view.visible and view._pending.is_empty(),"Esc cancels")
	click(Pack.USE.get_center())
	click(Pack.CONFIRM.get_center(),true)
	check(farm.item_count("rice_ball")==2,"double click ignored")
	click(Pack.CONFIRM.get_center())
	check(farm.item_count("rice_ball")==1 and farm.vitals.stamina==35,"eating once")
	key(KEY_ENTER)
	farm.remove_item("rice_ball",1)
	key(KEY_ENTER)
	check(farm.vitals.stamina==35 and not view._ids.has("rice_ball"),"stale request discarded")
	key(KEY_TAB)
	for item in ["shiitake","truffle","fish_dark_chub","goat_milk","rainroot"]:
		check(item in view._ids,"basket "+item)
	check(not view._ids.has("iron") and not view._ids.has("corn_seed"),"no seeds or ore in basket")
	key(KEY_ESCAPE)
	check(not view.visible and exits==2,"Esc closes")
	view.open_pack(farm,belt,book,"user://no_pack_%d/invalid.json" % OS.get_process_id())
	view._switch(2)
	view._select(view._ids.find("water"))
	key(KEY_ENTER)
	check(belt.selected_tool()=="saw" and view._notice.contains("저장하지 못해"),"rollback on write error")
	click(Pack.CLOSE.get_center())
	var empty := State.new()
	for id in empty.snapshot().inventory: empty.remove_item(id,empty.item_count(id))
	view.open_pack(empty,belt,book,path)
	key(KEY_RIGHT)
	key(KEY_E)
	key(KEY_ENTER)
	check(view._ids.is_empty() and view.selected==0 and view._pages()==1,"empty pack guarded")
	await process_frame
	view.close_view()
	for i in range(State.MAX_ITEM_TYPES): empty.add_item("test_item_%d" % i,State.MAX_ITEM_COUNT)
	view.open_pack(empty,belt,book,path)
	key(KEY_Q)
	key(KEY_DOWN)
	check(view.selected==127 and view._id()=="test_item_127","last partial page and unknown items")
	view.close_view()
	view.queue_free()
	book.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("PACK VIEW ",checks," checks, ",failures," failures")
	quit(int(failures>0))
