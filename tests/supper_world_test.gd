extends SceneTree
## Take a seat through actual world input, with disposable save slots.
const Scene := preload("res://scenes/main.tscn")
const State := preload("res://scripts/game_state.gd")
const Art := preload("res://scripts/minhwa_art.gd")
const Night := preload("res://scripts/night_save.gd")
const RICE := "cook_shiitake_rice"
var w
var porch
var farm: State
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",detail)

func tap(code: int, echo := false) -> void:
	for down in [true,false]:
		var key := InputEventKey.new()
		key.pressed=down
		key.keycode=code
		key.physical_keycode=code
		key.echo=down and echo
		root.push_input(key,true)

func run() -> void:
	w=Scene.instantiate()
	var base := "user://qa_supper_%d_%d_" % [OS.get_process_id(),Time.get_ticks_usec()]
	w.options_path=base+"options.cfg"
	w.manual_path=base+"manual.json"
	w.night_path=base+"morning.json"
	root.add_child(w)
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	farm=w.state
	porch=w.porch
	w.player=w.SLEEP
	check(not w._modal_open() and w._target()==19,"ready at home")
	farm.add_item("shiitake",1)
	tap(KEY_Y)
	check(porch.visible and porch.phase==porch.REST and not w.toolbelt_view.visible,"Y sits on porch")
	await process_frame
	var before := farm.snapshot()
	tap(KEY_F)
	check(porch.phase==porch.CHOOSE and porch.dish==RICE,"F offers fresh mushroom rice")
	tap(KEY_RIGHT)
	check(porch.dish=="rice_ball","ready food also selectable")
	tap(KEY_LEFT)
	tap(KEY_SPACE)
	check(porch.phase==porch.CUT and farm.snapshot()==before,"cutting spends nothing")
	tap(KEY_ESCAPE)
	check(porch.visible and porch.phase==porch.REST and farm.snapshot()==before,"cancel prep to porch")
	tap(KEY_F)
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	check(porch.phase==porch.SIMMER and farm.snapshot()==before,"lighting fire spends nothing")
	tap(KEY_SPACE)
	check(porch.phase==porch.SIMMER and farm.snapshot()==before,"early serving prevented")
	for code in [KEY_N,KEY_I,KEY_E,KEY_TAB,KEY_RIGHT]:
		tap(code)
	check(not w.outing.visible and not w.pack.visible and porch.dish==RICE and farm.snapshot()==before,"cooking captures world and dish controls")
	w._physics_process(1.6)
	await process_frame
	check(farm.minute_of_day>before.minute_of_day and porch.phase==porch.SIMMER,"world clock runs while simmering")
	check(farm.snapshot().inventory==before.inventory and farm.kitchen.discovered().is_empty(),"elapsed time alone cannot cook")
	tap(KEY_SPACE)
	check(porch.phase==porch.SERVED and farm.item_count(RICE)==1 and farm.item_count("rice_ball")==1 and farm.item_count("shiitake")==0,"explicit serving spends each ingredient once")
	check(farm.kitchen.discovered()==[RICE],"cooking records discovery")
	await process_frame
	tap(KEY_SPACE)
	check(porch.phase==porch.SERVED and farm.item_count(RICE)==1,"full vitals preserve portion")
	tap(KEY_ESCAPE)
	check(porch.phase==porch.REST and farm.item_count(RICE)==1,"leaving table packs cooked meal")
	tap(KEY_F)
	tap(KEY_SPACE)
	check(porch.phase==porch.SERVED and porch.dish==RICE,"stored meal bypasses cooking")
	farm.vitals.stamina=10
	tap(KEY_SPACE,true)
	check(farm.vitals.stamina==10 and farm.item_count(RICE)==1,"key repeat never eats")
	tap(KEY_SPACE)
	check(porch.phase==porch.FULL and farm.item_count(RICE)==0 and farm.vitals.stamina==51,"deliberate bite restores stamina")
	tap(KEY_Y)
	check(not w._modal_open() and w.toolbelt_view.visible and w.player==w.SLEEP,"Y leaves table and restores farm")
	tap(KEY_Y)
	tap(KEY_F)
	tap(KEY_SPACE)
	check(porch.phase==porch.SERVED and porch.dish=="rice_ball" and farm.item_count("rice_ball")==1,"setting down a rice ball is free")
	tap(KEY_SPACE)
	check(porch.phase==porch.FULL and farm.vitals.stamina==76 and farm.item_count("rice_ball")==0,"rice ball eaten once")
	tap(KEY_SPACE)
	check(porch.phase==porch.REST and farm.vitals.stamina==76,"finish without extra recovery")
	before=farm.snapshot()
	tap(KEY_F)
	check(porch.phase==porch.CHOOSE and porch.dishes.is_empty() and porch.dish.is_empty(),"no food available")
	await process_frame
	tap(KEY_LEFT)
	tap(KEY_SPACE)
	check(porch.phase==porch.REST and farm.snapshot()==before,"empty meal safely returns")
	farm.add_item("lettuce",1)
	tap(KEY_F)
	tap(KEY_SPACE)
	check(porch.phase==porch.CUT and farm.item_count("lettuce")==1,"salad needs chopping")
	tap(KEY_SPACE)
	check(porch.phase==porch.SERVED and farm.item_count("lettuce")==0 and farm.item_count("cook_lettuce_salad")==1,"cold dish skips fire")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(not w._modal_open(),"two Esc presses leave table then porch")
	forced_sleep()
	for path in [w.options_path,w.manual_path,w.night_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	porch=null
	farm=null
	Art.clear_cache()
	print("SUPPER WORLD ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func forced_sleep() -> void:
	farm.add_item("rice_ball",1)
	farm.add_item("shiitake",1)
	farm.minute_of_day=119
	tap(KEY_Y)
	tap(KEY_F)
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	check(porch.dish==RICE and porch.phase==porch.SIMMER,"late-night prep underway")
	w._physics_process(1.0)
	check(not porch.visible and porch.phase==porch.REST and not w._modal_open() and w.toolbelt_view.visible,"automatic sleep closes cooking")
	check(w.player==w.SLEEP and farm.day==2 and farm.minute_of_day==360,"wakes next morning")
	check(farm.item_count(RICE)==0 and farm.item_count("rice_ball")==1 and farm.item_count("shiitake")==1,"interrupted meal preserves ingredients")
	var morning := State.new()
	check(Night.load_game(morning,w.night_path).ok and morning.item_count(RICE)==0 and morning.item_count("rice_ball")==1 and morning.item_count("shiitake")==1,"morning save also preserves ingredients")
	tap(KEY_Y)
	tap(KEY_F)
	check(porch.phase==porch.CHOOSE and porch.dish==RICE,"fresh choice on waking")
	tap(KEY_Y)
