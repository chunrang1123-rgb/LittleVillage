extends SceneTree
const Workplace=preload("res://scripts/workplace.gd")
const Farm=preload("res://scripts/game_state.gd")
var room:=Workplace.new()
var farm:=Farm.new()
var checks:=0
var failures:=0
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<12: printerr("FAIL ",what)

func _initialize()->void:
	run.call_deferred()

func tap(code:int)->void:
	for held in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=code
		e.pressed=held
		root.push_input(e,true)

func click(point:Vector2)->void:
	for held in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=room.get_global_transform_with_canvas()*point
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=held
		root.push_input(e,true)
	for n in 90:
		room._process(0.025)
		check(room._plan.free_at(room.foot),"walkable point "+str(room.foot))
		if room._route.is_empty(): break

func explore(level:int)->void:
	var plan=room._plan
	check(plan.storey==level and room.mode=="walk","enter floor "+str(level))
	for place in ["left","talk","right"]:
		click(plan.places[place])
		check(room.mode=="visit" and room._note.size()==3,"read "+str(level)+place)
		check(not farm.jobs.active(),"no accidental shift")
		tap(KEY_E)
		check(room.mode=="walk","resume")
	room.foot=plan.places.talk
	tap(KEY_T)
	check(room.mode=="visit","chat upstairs")
	tap(KEY_ESCAPE)
	room.foot=Vector2(320,301)
	room._keys[KEY_S]=true
	room._process(0.07)
	room._keys.clear()
	check(room.visible and plan.storey==level,"no upstairs street exit")

func run()->void:
	root.add_child(room)
	room.set_process(false)
	for site in [0,5]:
		for day in [1,2,29,57,85]:
			farm.day=day
			room.open_view(farm,site,false)
			var original:=farm.snapshot()
			var plan=room._plan
			check(plan.storey==1,"restored lobby")
			click(plan.places.up)
			explore(2)
			if site==5:
				click(plan.places.up)
				explore(3)
				click(plan.places.down)
				check(plan.storey==2,"hospital return to 2F")
			click(plan.places.down)
			check(plan.storey==1,"return to lobby")
			room.foot=plan.places.up
			tap(KEY_E)
			check(plan.storey==2,"walk-on stairway")
			tap(KEY_ESCAPE)
			check(room.visible and plan.storey==1,"Esc back one floor")
			tap(KEY_E)
			for n in 50: room._process(0.03)
			check(room.mode=="offer","first floor paid job accessible")
			tap(KEY_ESCAPE)
			check(not room.visible and farm.snapshot()==original,"visit has no clock or inventory side effects")
	room.queue_free()
	await process_frame
	print("UPPER ROOMS ",checks," checks, ",failures," failures")
	quit(int(failures>0))
