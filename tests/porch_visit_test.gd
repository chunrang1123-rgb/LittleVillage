extends SceneTree
## Visit all non-workplace interiors through the main scene's input routing,
## including the market where F remains the outdoor sales shortcut.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const Stories=preload("res://scripts/porch_stories.gd")
const MARKET:=15
const Tools=preload("res://scripts/household_tools.gd")
var checks:=0
var failures:=0
var game
var farm
var town
var room

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if ok: return
	failures+=1
	printerr("FAIL ",what)

func key(code:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	root.push_input(e,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func click_host()->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=room.get_global_transform_with_canvas()*(room._plan.guest-Vector2(0,28))
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func clear_path(start:Vector2)->bool:
	var plan=room._plan
	if not plan.free_at(start): return false
	var previous:=start
	for waypoint in plan.route(start,room._plan.service_point()):
		var steps:=maxi(1,ceili(previous.distance_to(waypoint)))
		for k in range(1,steps+1):
			if not plan.free_at(previous.lerp(waypoint,float(k)/steps)): return false
		previous=waypoint
	return previous.is_equal_approx(room._plan.service_point())

func year_at_the_gate(i:int)->void:
	var first_day:int=farm.day
	var lot:int=room.Villas[i] if i<11 else (21 if i==11 else 20)
	var front:Vector2=room.door(town,i)
	var initial:String=town.District.House.age_caption(lot,0)
	var later:String=town.District.House.age_caption(lot,9)
	town.avatar=front
	farm.day=1
	check(town.hint().contains(initial),"original finish "+str(i))
	farm.day=farm.DAYS_PER_YEAR*9+1
	check(town.hint().contains(later) and initial!=later,"tenth year "+str(i))
	check(town._porch_site()==i and not town.blocked(front),"door in year ten "+str(i))
	farm.day=first_day

func visit(i:int)->void:
	var at:Vector2=room.door(town,i)
	var story:Array=Stories.ROOMS[i]
	var id:String=story[0]
	var before:Dictionary=farm.snapshot()
	town.avatar=at
	check(Art.source_box("neighbors",story[2]).has_area(),"host portrait "+id)
	check(story[3]!=story[4] and story[5]!=story[6] and story[7]!=story[8],"distinct dialogue and room details "+id)
	check(not town.blocked(at) and town._porch_site()==i,"walkable door "+id)
	check(town._job_site()==-1,"separate from workplaces "+id)
	check(town.hint().contains("R" if i==MARKET else "F"),"posted key "+id)
	tap(KEY_R if i==MARKET else KEY_F)
	check(room.visible and room.site==i and room.mode=="walk" and town.suspended and town.browsing(),"entered "+id)
	if not room.visible: return
	check(not town.workplace.visible and not game.stall.visible,"only one interior "+id)
	check(room.foot==Vector2(320,282) and not room.labels,"initial floor position "+id)
	check(not room._plan.talked and not room._plan.free_at(room._plan.guest),"host waiting "+id)
	var plan=room._plan
	check(plan.free_at(plan.service_point()) and clear_path(room.foot),"approach from doorway "+id)
	check(plan.service_hit(plan.guest-Vector2(0,29)) and not plan.service_hit(Vector2(320,67)),"new click target "+id)
	for side in 2:
		var p:=Vector2(95 if side==0 else 545,211)
		check(room._plan.hint(p)==story[7+side],"matching side area "+id)
		check(clear_path(p),"clear route from "+story[5+side])
	if i>=13:
		check(clear_path(Vector2(320,100)),"walk around the host "+id)
	for prop in room._plan.furniture:
		if prop[0]<0: continue
		if prop[0]>=Tools.RICE:
			check(prop[0]<=Tools.CUPBOARD,"indoor preparation station "+id)
		else:
			check(Art.source_box("homely",prop[0]).has_area(),"furniture art "+id)
		check(prop[0]!=7,"no outdoor firebox indoors "+id)
		check(not room._plan.free_at(Vector2(prop[1],prop[2]-6)),"furniture base "+id)
	tap(KEY_V)
	check(room.labels and room.mode=="walk","show floor labels "+id)
	tap(KEY_V)
	check(not room.labels,"hide labels "+id)
	var start:Vector2=room.foot
	key(KEY_D,true)
	room._process(0.05)
	town._process(0.05)
	key(KEY_D,false)
	check(room.foot.x>start.x and town.avatar==at,"walk indoors "+id)
	var initial:Vector2=room.foot
	tap(KEY_T if i%2==0 else KEY_E)
	for j in 60:
		if room.mode=="chat": break
		room._process(0.05)
	check(room.mode=="chat" and room._plan.talked and room.foot==room._plan.service_point() and room.foot!=initial,"approach host "+id)
	tap(KEY_M)
	tap(KEY_O)
	game._physics_process(60.0)
	check(room.mode=="chat" and not town.guide.visible and not game.skills_view.visible,"chat consumes shortcuts "+id)
	check(farm.snapshot()==before and not farm.jobs.active(),"visiting pauses time without starting a shift "+id)
	tap(KEY_ESCAPE)
	check(room.visible and room.mode=="walk" and town.suspended,"leave chat only "+id)
	room.foot=room.START
	click_host()
	for j in 60:
		if room.mode=="chat": break
		room._process(.05)
	check(room.mode=="chat" and room.foot==plan.service_point(),"click actual speaker "+id)
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	check(not room.visible and town.visible and not town.suspended and not town.browsing(),"leave house "+id)
	check(town.avatar==at and farm.snapshot()==before,"return to same street position "+id)

func market()->void:
	town.avatar=town.SHOPS[3][1]
	check(room.door(town,MARKET)==town.avatar and town._porch_site()==MARKET,"market entrance")
	tap(KEY_F)
	check(not game.stall.visible and not room.visible and not town.suspended,"F on ordinary day")
	farm.day=5
	var before:Dictionary=farm.snapshot()
	tap(KEY_F)
	check(game.stall.visible and town.suspended and not room.visible,"market day F opens selling")
	tap(KEY_ESCAPE)
	check(not game.stall.visible and not town.suspended and farm.snapshot()==before,"close sale without trading")
	visit(MARKET)

func run()->void:
	game=Scene.instantiate()
	game.options_path="user://qa_porch_visit.cfg"
	root.add_child(game)
	game.title_screen.hide()
	game.unfocused=false
	town=game.regions
	farm=game.state
	farm.minute_of_day=690
	room=town.porch_visit
	town.open_region(farm,"village")
	town.listen(false)
	town.avatar=town.SHOPS[0][1]
	check(town._porch_site()==-1 and town._job_site()==12,"mart still reserved for paid work")
	check(Stories.ROOMS.size()==16,"one story per building")
	var points:={}
	var hosts:={}
	var positions:={}
	for i in 16:
		var entry:Vector2=room.door(town,i)
		var host:String=Stories.ROOMS[i][1]
		check(not points.has(entry),"unique door "+str(i))
		check(not hosts.has(host),"local host "+host)
		points[entry]=i
		hosts[host]=i
		if i<13:year_at_the_gate(i)
		visit(i)
		check(not positions.has(room._plan.guest),"host at own station "+host)
		positions[room._plan.guest]=i
		if room.visible or not town.visible: break
	if failures==0:
		market()
		var minute:int=farm.minute_of_day
		game._physics_process(1.0/farm.GAME_MINUTES_PER_SECOND)
		check(farm.minute_of_day==minute+1,"clock resumes on street")
	town.close_region()
	game.queue_free()
	await process_frame
	Art.clear_cache()
	print("PORCH VISIT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
