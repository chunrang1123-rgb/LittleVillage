extends SceneTree
const Game=preload("res://scenes/main.tscn")
const State=preload("res://scripts/game_state.gd")
const Plan=preload("res://scripts/house_plan.gd")
const Saves=preload("res://scripts/save_store.gd")
var checks:=0
var failures:=0
var w
var r
func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func press(key:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=key
	e.physical_keycode=key
	e.pressed=down
	root.push_input(e,true)

func tap(key:int)->void:
	press(key,true)
	press(key,false)

func go(p:Vector2)->bool:
	r.route=r.plan.route(r.feet,p)
	if r.route.is_empty():return false
	var goal:Vector2=r.route[-1]
	for i in 700:
		r.advance(1.0/30.0)
		if r.route.is_empty():break
	return r.feet.distance_to(goal)<0.1 and r.plan.walkable(r.feet)

func paths(f)->void:
	var data:Dictionary=f.snapshot()
	w.home_view.walk_in(f)
	var level:int=r.plan.tier
	for floor_id in [-1,0,1]:
		var open:bool=r.plan.build(f,floor_id)
		check(open==(floor_id==0 or (floor_id==-1 and level>=3) or (floor_id==1 and level>=4)),"unlock %d, floor %d"%[level,floor_id])
		if not open:continue
		var start:=Plan.THRESHOLD if floor_id==0 else Vector2(299*floor_id,73)
		check(r.plan.walkable(start),"safe return")
		for id in r.plan.rooms:
			r._arrive(start,Vector2.UP)
			var landing:Vector2=r.plan.landing(id)
			check(r.plan.walkable(landing) and go(landing) and r.choice==id,"walk through doorway %s"%id)
		for piece in r.plan.pieces:
			if piece.action.is_empty():continue
			r._arrive(start,Vector2.UP)
			check(go(piece.box.get_center()) and r.plan.near(r.feet).get("action")==piece.action,"reachable %s tier %d"%[piece.kind,level])
	w.home_view.close_view()
	check(f.snapshot()==data,"no move or layout charges")

func run()->void:
	w=Game.instantiate()
	var prefix:="user://walk_%d_"%OS.get_process_id()
	w.manual_path=prefix+"manual.json"
	w.options_path=prefix+"options.cfg"
	w.night_path=prefix+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_1)
	tap(KEY_ENTER)
	r=w.home_view._rooms
	var f=w.state
	w.player=w.SLEEP
	tap(KEY_ENTER)
	check(r.visible and r.quick_entry and r.feet==Plan.THRESHOLD and f.day==1,"direct entry")
	if not r.visible:
		quit(1)
		return
	press(KEY_W,true)
	for i in 80:w._physics_process(1.0/60.0)
	press(KEY_W,false)
	check(r.choice==0 and r.walking and w.player==w.SLEEP,"keyboard enters bedroom")
	var at:Vector2=r.feet
	w._physics_process(1.0)
	check(r.feet==at and not r.walking,"key release")
	check(r.plan.slide(Vector2(53,53),Vector2.UP*200).y>=9,"wall and substeps")
	check(r.plan.slide(Vector2(90,53),Vector2.UP*70).y>=36,"stove collision")
	tap(KEY_M)
	var target:Vector2=(Vector2(-90,11)-r.camera)*r.zoom+r.VIEW
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.position=target
		root.push_input(event,true)
	for i in 180:r.advance(1.0/60.0)
	tap(KEY_E)
	check(r.tv.visible and not r.cooking.visible,"mouse to screen from bedroom")
	var before:Dictionary=f.snapshot()
	tap(KEY_2)
	tap(KEY_DOWN)
	w._physics_process(80)
	check(r.tv.channel==1 and f.snapshot()==before,"broadcast keys do not move or advance date")
	tap(KEY_ESCAPE)
	check(r.exploring() and go(Vector2(90,10)),"return and walk to kitchen")
	tap(KEY_E)
	check(r.cooking.visible,"gas range usable on day one")
	tap(KEY_ESCAPE)
	tap(KEY_M)
	check(go(Vector2(0,125)),"return to hall")
	tap(KEY_E)
	check(not w._modal_open() and w.player==w.SLEEP and f.day==1,"step back outside")
	for i in range(1,7):
		var basic:=State.new()
		basic.start_farm()
		basic.home_level=mini(i,3)
		if i>3:basic.improvements.levels.house=i-3
		basic.interior.enter(basic)
		paths(basic)
	var villa:=State.new()
	check(Saves._restore_file(villa,"res://assets/solnae_summer.json").ok,"existing villa save")
	paths(villa)
	villa.interior.change_layout()
	paths(villa)
	villa.interior.change_layout()
	w.home_view.walk_in(villa)
	var stored:Dictionary=villa.snapshot()
	for floor_id in [-1,1]:
		check(go(Vector2(299*floor_id,30)),"approach stairs")
		tap(KEY_E)
		check(r.plan.storey==floor_id and r.exploring() and r.plan.walkable(r.feet),"change floors")
		var landing:Vector2=r.feet
		tap(KEY_I)
		tap(KEY_ESCAPE)
		check(r.plan.storey==floor_id and r.feet==landing,"editing keeps original hall and floor")
		var place:=Vector2(84,25) if floor_id==-1 else Vector2(-81,27)
		check(go(place),"locate useful object")
		tap(KEY_E)
		check(r.message.contains("독" if floor_id==-1 else "일지"),"connected ledger")
		check(go(Vector2(299*floor_id,30)),"approach return")
		tap(KEY_E)
		check(r.plan.storey==0 and r.plan.walkable(r.feet),"stairs back")
	tap(KEY_5)
	tap(KEY_I)
	tap(KEY_B)
	tap(KEY_ESCAPE)
	check(r.plan.storey==1 and r.choice==4 and r.plan.walkable(r.feet),"rebuild collision after alternate layout")
	tap(KEY_I)
	tap(KEY_B)
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(villa.snapshot()==stored and not w._modal_open(),"interior and savings unchanged")
	tap(KEY_ENTER)
	check(go(Vector2(-98,-94)),"blanket")
	tap(KEY_E)
	check(r.retiring and f.day==1,"bed asks first")
	tap(KEY_ESCAPE)
	check(r.exploring() and f.day==1,"cancel sleep")
	tap(KEY_E)
	tap(KEY_ENTER)
	check(not w._modal_open() and f.day==2 and FileAccess.file_exists(w.night_path),"bed and morning save")
	f.minute_of_day=119
	tap(KEY_ENTER)
	w._physics_process(1)
	check(f.day==3 and not w._modal_open() and w.player==w.SLEEP and f.minute_of_day==360,"forced sleep inside")
	for file in [w.manual_path,w.options_path,w.night_path]:
		for suffix in ["",".bak",".rollback",".tmp"]:
			if FileAccess.file_exists(file+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print("HOME WALK ",checks," checks, ",failures," failures")
	w.queue_free()
	await process_frame
	quit(int(failures>0))
