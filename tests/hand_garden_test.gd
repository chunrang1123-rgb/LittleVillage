extends SceneTree
const Game=preload("res://scripts/game_state.gd")
var failures:=0
func check(ok:bool,label:String):
	if not ok:
		printerr("FAIL "+label)
		failures+=1
func _initialize():run.call_deferred()
func tap(k:int):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
func run():
	var w=load("res://scenes/main.tscn").instantiate()
	root.add_child(w)
	await process_frame
	w.title_screen.hide()
	var f=w.state
	f.start_farm()
	w._refresh_land()
	w.player=w._ranch_marker(0)
	f.fields.fill(f)
	if not f.tilled[0]:f.perform_action(0)
	var before=f.snapshot()
	tap(KEY_SPACE)
	check(w.garden_task.visible and w.garden_task.hands.mode=="sow","sow input")
	tap(KEY_ESCAPE)
	check(not w.garden_task.visible and before==f.snapshot(),"no resources on escape")
	tap(KEY_SPACE)
	w.garden_task._finish(32)
	check(f.crop_ids[0]=="carrot" and f.crop_care.plots[0].get("hand")==32,"sow committed")
	var backup=f.snapshot()
	var other=Game.new()
	check(other.restore(backup) and other.snapshot()==backup,"hand score persists")
	backup.crop_care[0].hand=99
	check(not other.restore(backup),"reject fake score")
	tap(KEY_SPACE)
	check(w.garden_task.visible and w.garden_task.hands.mode=="water","water input")
	w.garden_task._finish(18)
	check(f.fields.water==5 and f.crop_care.plots[0].get("hand")==50,"one water charge")
	for i in 4:
		if not f.harvest_ready(0):f.sleep_until_morning()
	check(f.harvest_ready(0),"maturity")
	tap(KEY_SPACE)
	check(w.garden_task.visible and w.garden_task.hands.mode=="harvest","harvest input")
	var fruit=f.item_count("carrot")
	w.garden_task._finish(32)
	print("result ",w.message)
	check(f.item_count("carrot")>=fruit+3 and w.message.contains("특품"),"picked quality")
	var post=f.snapshot()
	w._garden_finish(32)
	check(post==f.snapshot() and other.restore(post),"one award")
	w.queue_free()
	await process_frame
	quit(int(failures>0))
