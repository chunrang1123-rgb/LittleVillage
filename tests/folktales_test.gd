extends SceneTree
const Region=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var count:=0
var failures:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,why:String)->void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL "+why)
func key(code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.physical_keycode=code
		e.pressed=down
		root.push_input(e,true)
func run()->void:
	var a:=Region.new()
	var f:=Farm.new()
	root.add_child(a)
	await process_frame
	a.open_region(f,"backmountain")
	a.set_process(false)
	a.avatar=Vector2(194,185)
	check(not a.blocked(a.avatar) and a.hint().contains("깨비"),"friend is accessible")
	var start:=f.snapshot()
	key(KEY_J)
	check(a.tales.visible and a.tales.page==3 and a.browsing(),"book opens on neighbour")
	for i in 4:
		key(KEY_RIGHT)
		key(KEY_SPACE)
		key(KEY_T)
		key(KEY_E)
		check(a.tales.page==i and Art.source_box("legends",i).has_area(),"page "+str(i))
	key(KEY_LEFT)
	check(a.tales.page==2 and f.snapshot()==start,"harmless browsing")
	key(KEY_ESCAPE)
	check(a.visible and not a.suspended and not a.tales.visible,"return to forest")
	key(KEY_SPACE)
	check(not a.wild.active and f.snapshot()==start,"friend cannot be attacked")
	for i in 3:
		key(KEY_E)
		check(f.goblin.visits==i+1 and a.message.begins_with("깨비"),"daily talk")
		key(KEY_T)
		check(f.goblin.visits==i+1,"no double trust")
		f.sleep_until_morning()
	check(f.item_count("quartz")==1 and f.goblin.gift_claimed,"third day's secret")
	a.avatar=Vector2(390,194)
	key(KEY_SPACE)
	key(KEY_J)
	check(a.wild.active and not a.tales.visible,"cannot open book during charge")
	a._process(0.86)
	check(a.wild.gaze>0.95,"direct gaze grows shadow")
	a._process(0.51)
	check(f.vitals.health==23,"full gaze amplifies hit")
	key(KEY_X)
	check(not a.wild.active and a.wild.gaze==0.0,"retreat resets gaze")
	key(KEY_SPACE)
	a._process(0.45)
	a.facing=Vector2.UP
	a._process(0.4)
	check(a.wild.gaze==0.0,"looking away shrinks it")
	a._process(0.55)
	check(f.vitals.health==19,"no bonus damage")
	key(KEY_X)
	a.open_region(f,"range")
	key(KEY_J)
	check(a.tales.visible and a.tales.page==2,"mountain opens on tiger")
	a.close_region()
	check(not a.tales.visible and not a.browsing(),"closed on departure")
	a.queue_free()
	await process_frame
	Art.clear_cache()
	print("FOLKTALES ",count," checks, ",failures," failures")
	quit(int(failures>0))
