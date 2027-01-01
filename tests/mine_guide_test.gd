extends SceneTree
const View=preload("res://scripts/mine_view.gd")
const State=preload("res://scripts/game_state.gd")
const Paths=preload("res://tests/cave_walk_test.gd")
var failures:=0
func _initialize()->void:run.call_deferred()
func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	for down in [true,false]:
		e.pressed=down
		root.push_input(e,true)

func check(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func run()->void:
	var v:=View.new()
	var f:=State.new()
	f.start_farm()
	f.guardians.choose("hyeonmu",1)
	f.companion.adopt("cat")
	root.add_child(v)
	v.set_toolbelt(preload("res://scripts/toolbelt.gd").new())
	check(v.open_mine(f),"enter")
	tap(KEY_V)
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(v.guide and v.lift_target==8 and f.mine.floor_index==0,"no lift skip")
	tap(KEY_ESCAPE)
	for repeat in 2:
		for i in 3:
			tap(KEY_V)
			check(v.guide and not v._belt_view.visible,"map guide")
			tap(KEY_1+i)
			check(v.sightseeing and not v.guide and v.cave.index==i,"trail")
			for n in 3:
				for d in Paths.ROUTES[i][n]:
					tap({"U":KEY_UP,"D":KEY_DOWN,"L":KEY_LEFT,"R":KEY_RIGHT}[d])
				tap(KEY_E)
				tap(KEY_E)
				var snapshot:=f.snapshot()
				var clone:=State.new()
				check(clone.restore(JSON.parse_string(JSON.stringify(snapshot))) and clone.mine.survey==f.mine.survey,"mid-walk save")
			tap(KEY_ESCAPE)
			check(not v.sightseeing and not v.guide and v.visible and v._belt_view.visible,"resume")
		check(f.mine.survey==511 and f.progress.xp("explore")==9 and f.vitals.health==30 and f.vitals.stamina==100,"no renewal on repeat")
	f.sleep_until_morning()
	v.force_exit()
	check(v.open_mine(f) and f.mine.survey==511,"permanent observations")
	var raw=State.new()
	raw.mine.begin(raw)
	raw.mine._enter_floor(3,"S")
	f.mine._enter_floor(3,"S")
	check(f.mine.mining_cost(f)+1==raw.mine.mining_cost(raw),"survey discount")
	for i in 3:tap(KEY_RIGHT)
	tap(KEY_E)
	check(v.sightseeing and v.cave.complete,"side entry")
	v.force_exit()
	check(not v.visible and not v.sightseeing and f.mine.exited,"safe auto exit")
	v.queue_free()
	await process_frame
	View.Minhwa.clear_cache()
	print("MINE GUIDE ",failures," failures")
	quit(int(failures>0))
