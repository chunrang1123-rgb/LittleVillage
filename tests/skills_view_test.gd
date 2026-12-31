extends SceneTree
const View = preload("res://scripts/skills_view.gd")
const Farm = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var view := View.new()
var checks := 0
var errors := 0
var closes := 0
var notices: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, why: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL ",why)

func key(code: Key, echo:=false) -> void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.echo=echo
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(box: Rect2, button:=MOUSE_BUTTON_LEFT, twice:=false) -> void:
	var e:=InputEventMouseButton.new()
	e.button_index=button
	e.double_click=twice
	e.position=view.get_global_transform_with_canvas()*box.get_center()
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run() -> void:
	var farm:=Farm.new()
	var cash:=farm.coins
	var items:=farm._inventory.duplicate()
	var vitals:=farm.vitals.snapshot()
	root.add_child(view)
	view.closed.connect(func(): closes+=1)
	view.changed.connect(func(note: String): notices.append(note))
	key(KEY_3)
	click(View.USE)
	check(not view.visible and view.selected==0 and notices.is_empty(),"hidden controls ignore input")
	view.open_view(farm)
	await process_frame
	check(view.visible and view._rows.size()==4,"all four professions shown")
	for row in view._rows:
		check(not row.unlocked and row.value==1 and row.id in View.ILLUSTRATIONS and not row.teacher.is_empty() and not row.food.is_empty(),"locked skill has portrait and food hints")
	key(KEY_UP)
	check(view.selected==3,"previous wraps")
	key(KEY_DOWN)
	check(view.selected==0,"next wraps")
	key(KEY_2)
	key(KEY_3,true)
	check(view.selected==1,"number selection ignores key repeat")
	key(KEY_KP_4)
	check(view.selected==3,"keypad selection")
	key(KEY_ENTER)
	click(View.USE)
	check(farm.life.active=="" and not view._notice.is_empty() and notices.is_empty(),"locked action gives advice without applying")
	click(view._row_box(0))
	check(view.selected==0 and view._notice.is_empty(),"click selects and clears advice")
	key(KEY_O)
	view.close_view()
	check(closes==1 and not view.visible,"O closes once")
	var original:=farm.life.snapshot()
	farm.life.record("farm",4)
	farm.life.lesson("ranch")
	farm.life.taste("cook_shiitake_rice")
	farm.progress.record("explore",20)
	view.open_view(farm)
	await process_frame
	for row in view._rows:
		check(row.value==2 and row.unlocked,"practical, lesson, meal and mastery unlocks")
	check(view._rows[1].lesson and view._rows[2].tasted,"earned bonuses shown")
	key(KEY_ENTER)
	key(KEY_ENTER,true)
	check(farm.life.active=="farm" and view._rows[0].active and notices.size()==1,"one activation despite repeat")
	click(view._row_box(1))
	click(View.USE)
	click(View.USE,MOUSE_BUTTON_LEFT,true)
	check(farm.life.active=="ranch" and not view._rows[0].active and view._rows[1].active and notices.size()==2,"switch and ignore duplicate click")
	click(View.USE,MOUSE_BUTTON_WHEEL_DOWN)
	check(view.selected==2 and farm.life.active=="ranch","wheel previews next")
	key(KEY_KP_ENTER)
	check(farm.life.active=="forest" and view._notice==notices.back(),"keypad activates and shows result")
	key(KEY_ESCAPE)
	check(closes==2 and not view.visible,"escape closes")
	view.open_view(farm)
	check(view.selected==2,"reopens at active skill")
	click(View.USE)
	check(farm.life.active=="" and notices.size()==4,"free deactivation")
	check(farm.coins==cash and farm.vitals.snapshot()==vitals and farm._inventory==items,"no spending or inventory changes")
	check(farm.life.restore(original,farm.progress),"reset for stale view")
	key(KEY_ENTER)
	check(farm.life.active=="" and notices.size()==4 and not view._rows[2].unlocked,"recheck lock at activation")
	key(KEY_4)
	key(KEY_ENTER)
	check(farm.life.active=="explore" and notices.size()==5,"mastery-only skill works")
	click(View.CLOSE)
	check(closes==3 and not view.visible,"mouse close")
	view.queue_free()
	await process_frame
	Art.clear_cache()
	print("Skills view tests: ",checks-errors,"/",checks)
	quit(1 if errors else 0)
