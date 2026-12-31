extends SceneTree
## End-to-end input and geometry for every local rig, without charging the farm.
const State = preload("res://scripts/game_state.gd")
const Cast = preload("res://scripts/creek_angling.gd")
const Stream = preload("res://scripts/stream_fishing.gd")
const LABELS := {"creek":"산골 계곡","reservoir":"호수와 댐","coast":"동해 방파제","boat":"동해 앞바다","rocks":"동해 갯바위","island":"달숨섬","pond":"산골 연못"}
var cast:=Cast.new()
var farm:=State.new()
var failures:=0
var wins:=0
var seen:={}

func _initialize()->void:
	_run.call_deferred()

func check(ok:bool,desc:String)->void:
	if not ok:
		if failures<10: printerr("FAIL ",cast.rig_id," ",desc)
		failures+=1

func key(code:Key,down:=true)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.pressed=down
	cast._input(event)

func mouse(at:Vector2,down:=true)->void:
	var event:=InputEventMouseButton.new()
	event.position=cast.get_global_transform_with_canvas()*at
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=down
	cast._input(event)

func step(dt:float)->void:
	cast._process(dt)
	var anchor:=cast._tackle()
	check(Cast.SCENE.has_point(anchor),"line end leaves scene " + str(anchor))
	for p in cast._rod.spine:
		check(Cast.SCENE.has_point(p),"rod leaves scene " + str(p))

func _visit(site:String,index:int,dt:float)->void:
	var pair:=Stream.rigs(site)
	cast.open_cast(farm,LABELS[site],site)
	check(cast.rig_id==pair[0],"default")
	key(KEY_TAB)
	check(cast.rig_id==pair[1],"Tab selects alternate")
	key(KEY_LEFT)
	check(cast.rig_id==pair[0],"left selects first")
	key(KEY_RIGHT)
	check(cast.rig_id==pair[1],"right selects alternate")
	mouse(cast.rig_slots()[index].get_center())
	mouse(cast.rig_slots()[index].get_center(),false)
	var rig:String=pair[index]
	seen[rig]=true
	check(cast.site_id==site and cast.rig_id==rig and cast._rod.rig_id==rig,"mouse equips rig")
	check(cast._species!="" and cast._species==farm.fishing.preview_catch(farm,site,rig),"preview for site")
	step(dt)
	check(cast._rod.eyes.size()==(1 if rig in ["pole","gyeonji"] else 7),"line guides")
	mouse(Cast.ACTION.get_center())
	if rig=="surf":
		for i in roundi(0.65/dt): step(dt)
		check(cast._charging and cast._cast_power>=0.8,"charge reaches power band")
	mouse(Cast.ACTION.get_center(),false)
	key(KEY_TAB)
	check(cast.stage==Cast.Stage.WAIT and not cast._charging and cast.rig_id==rig,"selection locked")
	if rig=="lure":
		for i in ceili(0.83/dt): step(dt)
		key(KEY_SPACE)
		key(KEY_SPACE,false)
		key(KEY_SPACE)
		key(KEY_SPACE,false)
		check(cast._lure_jerks==1,"debounce jiggles")
		for i in ceili(0.6/dt): step(dt)
		mouse(Cast.ACTION.get_center())
		mouse(Cast.ACTION.get_center(),false)
		check(cast._lure_jerks==2,"second lure twitch")
	var launch:=0.0
	for i in 300:
		if cast.stage!=Cast.Stage.WAIT: break
		step(dt)
		if cast.elapsed>0.7 and launch==0: launch=cast._tackle().x
	check(cast.stage==Cast.Stage.BITE,"bite active")
	for i in ceili(0.16/dt): step(dt)
	if rig=="gyeonji": check(cast._tackle().x-launch>55,"line drifts with current")
	if rig=="pole": check(cast._dip()<0,"lift bite on pole")
	if rig=="sea_float": check(cast._dip()>10,"marine float submerges")
	if rig=="rock_float": check(cast._tackle().x-launch>55,"rock float drift")
	if rig=="boat_jig": check(absf(cast._tackle().x-cast._rod.eyes[-1].x)<40,"jig drops at rail")
	if rig=="surf": check(cast._tackle().x>565,"casting reach")
	key(KEY_SPACE)
	for i in ceili(14.0/dt):
		if cast.stage!=Cast.Stage.REEL: break
		if cast.tension<0.45 and not cast.held: key(KEY_SPACE)
		if cast.tension>0.76 and cast.held: key(KEY_SPACE,false)
		step(dt)
	key(KEY_SPACE,false)
	check(cast.stage==Cast.Stage.RESULT and cast.outcome==1,"successful retrieve")
	for i in ceili(0.69/dt): step(dt)
	check(cast._tackle().y<189,"landed fish is visible")
	key(KEY_ENTER)
	check(not cast.active and cast.site_id==site and cast.rig_id==rig,"delivery context")
	cast.close_cast()

func _run()->void:
	root.add_child(cast)
	farm.day=7
	var before:=farm.snapshot()
	cast.resolved.connect(func(value:int):
		if value==1: wins+=1)
	var expected:=0
	for site in LABELS:
		for index in Stream.rigs(site).size():
			expected+=2
			_visit(site,index,1.0/60)
			_visit(site,index,1.0/12)
	check(wins==expected and seen.size()==8,"one outcome per visit")
	cast.open_cast(farm,LABELS.coast,"coast")
	key(KEY_RIGHT)
	key(KEY_SPACE)
	step(0.1)
	cast._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(cast.paused and not cast._charging and cast.stage==Cast.Stage.READY,"focus loss cancels charge")
	key(KEY_SPACE)
	key(KEY_SPACE)
	key(KEY_ESCAPE)
	check(not cast.active and wins==expected,"free cancel before launch")
	check(before==farm.snapshot(),"only the farm settles a cast")
	cast.open_cast(farm,LABELS.reservoir,"reservoir")
	key(KEY_LEFT)
	check(cast.rig_id=="lure","keyboard wraps to third choice")
	key(KEY_SPACE)
	key(KEY_SPACE,false)
	for i in 63: step(0.1)
	check(cast.outcome==-1,"idle lure does not hook")
	cast.close_cast()
	var gear:=State.new()
	cast.open_cast(gear,LABELS.creek,"creek")
	var basic:=cast.hook_time
	cast.close_cast()
	gear.fishing.rod_grade=3
	gear.fishing.bait=4
	gear.fishing.use_bait=true
	cast.open_cast(gear,LABELS.creek,"creek")
	check(is_equal_approx(cast.hook_time,basic+0.32),"grade and bait stack")
	check(cast._rod.grade==3 and cast._rod.coated and cast._gear.text.contains("4"),"ready rig visibly upgraded")
	cast.close_cast()
	cast.queue_free()
	await process_frame
	if failures==0: print("LOCAL TACKLE PASS: 8 rigs, 7 waters, 12/60 fps, geometry and input")
	else: printerr(failures," checks failed")
	quit(int(failures>0))
