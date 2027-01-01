extends SceneTree
## Use viewport input through the real town and room. Only the player's
## starting point and the time of the visit are set directly.
const Scene=preload("res://scenes/main.tscn")
const D=preload("res://scripts/district.gd")
const Jobs=preload("res://scripts/neighbor_jobs.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
var game
var town
var room
var farm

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

func click(where:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=room.get_global_transform_with_canvas()*where
		root.push_input(e,true)

func door(i:int)->Vector2:
	if i<6: return D.entrance(D.public_foot(i))
	if i<12: return D.entrance(D.DINERS[i-6])
	if i<15: return town.SHOPS[i-12][1]
	return D.entrance(D.SCHOOL_FEET[i-15])

func safe_path(start:Vector2)->bool:
	var plan=room._plan
	if not plan.free_at(start): return false
	var previous:=start
	# Inspect each segment, including the few pixels from a fractional
	# starting point to the nearest traversable pathfinding cell.
	for waypoint in plan.route(start,plan.service_point()):
		var steps:=maxi(1,ceili(previous.distance_to(waypoint)))
		for k in range(1,steps+1):
			if not plan.free_at(previous.lerp(waypoint,float(k)/steps)): return false
		previous=waypoint
	return previous.is_equal_approx(plan.service_point())

func side_rooms(i:int)->void:
	var plan=room._plan
	var entry:Vector2=room.foot
	room.foot=plan.guest-Vector2(0,22)
	tap(KEY_T)
	check(room.mode=="chat" and plan.talked and not farm.jobs.active(),"optional visit "+str(i))
	tap(KEY_ESCAPE)
	check(room.mode=="walk","return from chat")
	room.foot=entry
	# No navigable pockets hidden behind the plants beside the staff desk.
	for x in range(plan.left+16,plan.right-15,8):
		check(not plan.free_at(Vector2(x,102)),"behind reception %d %d"%[i,x])
	for p in [Vector2(94,211),Vector2(554,211),Vector2(24,96),Vector2(616,96),Vector2(24,304),Vector2(616,304)]:
		check(safe_path(p),"side room to reception %d %s"%[i,p])
	check(plan.hint(Vector2(94,211))!=plan.hint(Vector2(554,211)),"two areas to explore "+str(i))
	for obj in plan.furniture:
		var base:=Vector2(obj[1],obj[2]-7)
		check(not plan.free_at(base),"solid furniture %d %s"%[i,base])
		# A point just outside the base can be inside an adjacent prop.
		# Any unblocked points must still lead out to the shared hall.
		var radius:float=obj[3]*0.44+7.0
		for offset in [Vector2(-radius,0),Vector2(radius,0),Vector2(0,-14),Vector2(0,14)]:
			var edge:Vector2=base+offset
			if plan.free_at(edge): check(safe_path(edge),"furniture edge %d %s"%[i,edge])

func approach(i:int,mouse:bool)->void:
	town.avatar=door(i)
	var place:String=Jobs.SITES[i][0]
	check(not town.blocked(town.avatar) and town._job_site()==i,"reachable "+place)
	check(town.hint().contains("F"),"entry hint "+place)
	tap(KEY_F)
	check(room.visible and room.site==i and room.mode=="walk" and town.suspended and town.browsing(),"enter "+place)
	check(room.foot==Vector2(320,282) and not room.labels,"start at lobby "+place)
	side_rooms(i)
	var initial:Vector2=room.foot
	var stop:Vector2=room._plan.service_point()
	var desk:Rect2=room._plan.desk_rect()
	check(room._plan.service_hit(desk.get_center()),"counter responds "+place)
	check(room._plan.service_hit(room._plan.clerk_position()-Vector2(0,30)),"clerk responds "+place)
	check(absf(stop.x-room._plan.clerk_position().x)<=2 and stop.y>desk.end.y,"visitor is in front of clerk "+place)
	check(room._plan.free_at(stop),"clear approach "+place)
	if i<6:
		check((stop.x<205 if i in [0,3] else stop.x>410 if i in [1,4] else absf(stop.x-320)<70),"office layout "+place)
	tap(KEY_V)
	check(room.labels and room.mode=="walk","floor labels "+place)
	tap(KEY_V)
	check(not room.labels and room.foot==initial,"hide floor labels "+place)
	key(KEY_D,true)
	room._process(0.05)
	town._process(0.05)
	key(KEY_D,false)
	check(room.foot.x>initial.x and town.avatar==door(i),"walk only indoors "+place)
	if mouse: click(room.ACTION.get_center())
	else: tap(KEY_E)
	var clear:=true
	for j in 30:
		room._process(0.05)
		if not room._plan.free_at(room.foot): clear=false
	check(clear,"desk path avoids furniture "+place)
	check(room.mode=="offer" and room.foot.distance_to(room._plan.service_point())<1.0,"approach desk "+place)

func outside(i:int)->void:
	check(town.visible and not town.suspended and not town.browsing() and not room.visible,"left room "+str(i))
	check(not farm.jobs.active() and town.avatar==door(i),"same threshold "+str(i))

func all_doors()->void:
	for i in 17:
		# Evening pub and food cart have their own opening hours.
		farm.minute_of_day=970 if i in [7,8] else 690
		var before:Dictionary=farm.snapshot()
		approach(i,i%2==1)
		tap(KEY_M)
		tap(KEY_O)
		game._physics_process(90.0)
		check(not town.guide.visible and not game.skills_view.visible and farm.snapshot()==before,"modal freezes clock "+str(i))
		if i%2==0: click(room.ACTION.get_center())
		else: tap(KEY_ENTER)
		check(room.mode=="card" and farm.jobs.site==i,"accepted correct role "+str(i))
		var prompt:Dictionary=farm.jobs.card()
		tap(KEY_ESCAPE)
		check(room.mode=="cancel" and town.suspended,"confirm withdrawal")
		tap(KEY_N)
		check(room.mode=="card" and farm.jobs.card()==prompt,"return to same request")
		tap(KEY_ESCAPE)
		tap(KEY_Y)
		outside(i)
		check(farm.snapshot()==before,"no cost on withdrawal "+str(i))
		if room.visible or not town.visible: return

func guest_visits()->void:
	var previous:={}
	var desks:={}
	for minute in [675,960]:
		farm.minute_of_day=minute
		for i in 17:
			room.open_view(farm,i,false)
			var plan=room._plan
			var seat:Vector2=plan.guest
			if previous.has(i):
				check(seat.distance_to(previous[i])>40,"distinct second stop "+str(i))
			previous[i]=seat
			if i>=6:desks[plan.clerk_position().x]=true
			check(plan.free_at(plan.service_point()),"no guest over till "+str(i))
			check(safe_path(room.foot),"reachable counter "+str(i))
			click(seat-Vector2(0,62))
			for k in 70:
				if room.mode!="walk":break
				room._process(.05)
				check(plan.free_at(room.foot),"safe visitor approach "+str(i))
			check(room.mode=="chat" and room.foot.distance_to(seat)<77 and not farm.jobs.active(),"click bubble "+str(i))
			tap(KEY_ESCAPE)
			check(room.mode=="walk","close visitor "+str(i))
			room.close_view()
	check(desks.size()==11,"distinct desk across food, shops and schools")
	farm.minute_of_day=690

func explore()->void:
	var before:Dictionary=farm.snapshot()
	town.avatar=door(Jobs.POLICE)
	tap(KEY_F)
	click(Vector2(320,105))
	check(room._route.is_empty(),"old central spot is not the police desk")
	click(room._plan.clerk_position()-Vector2(0,26))
	room._process(0.08)
	check(room.mode=="walk" and room.foot.x>320,"click desk starts walking")
	key(KEY_S,true)
	room._process(0.05)
	key(KEY_S,false)
	var stopped:Vector2=room.foot
	for j in 30: room._process(0.05)
	check(room.mode=="walk" and room.foot==stopped,"manual movement cancels route")
	key(KEY_S,true)
	for j in 8:
		if not room.visible: break
		room._process(0.05)
	key(KEY_S,false)
	outside(Jobs.POLICE)
	check(farm.snapshot()==before,"walk through exit without a shift")
	town.avatar=door(15)
	tap(KEY_E)
	check(room.visible and room.site==15 and room.mode=="walk","school door also supports E")
	tap(KEY_ESCAPE)
	outside(15)

func complete(i:int)->void:
	var amount:int=farm.coins
	var stamina:int=farm.vitals.stamina
	var minute:int=farm.minute_of_day
	var field:String=Jobs.SITES[i][1]
	var practice:int=farm.career.xp(field)
	var before:Dictionary=farm.snapshot()
	approach(i,false)
	tap(KEY_ENTER)
	for k in Jobs.ROUNDS:
		var card:Dictionary=farm.jobs.card()
		check(room.mode=="card" and card.get("round")==k+1,"round "+str(k+1))
		if card.is_empty(): return
		var choice:int=card.choices.find(Jobs.REQUESTS[i][k][2])
		check(choice>=0,"request has a solution")
		if k==0:
			tap(KEY_1+(choice+1)%3)
			check(room.mode=="result" and farm.snapshot()==before,"wrong answer gives a clue at no cost")
			tap(KEY_ENTER)
			check(room.mode=="card" and farm.jobs.card()==card,"retry same visitor")
		if i==Jobs.POLICE: tap(KEY_1+choice)
		else: click(room._choice(choice).get_center())
		if k<Jobs.ROUNDS-1:
			check(room.mode=="result" and farm.snapshot()==before,"no partial pay")
			tap(KEY_ENTER)
	check(room.mode=="finished" and not farm.jobs.active(),"shift complete")
	check(farm.coins==amount+Jobs.SITES[i][2] and farm.career.xp(field)==practice+1,"pay and practice "+field)
	check(farm.vitals.stamina==stamina-Jobs.COST and farm.minute_of_day==minute+Jobs.MINUTES,"one paid hour")
	var paid:Dictionary=farm.snapshot()
	tap(KEY_ESCAPE)
	outside(i)
	check(farm.snapshot()==paid,"leaving receipt cannot pay again")

func run()->void:
	game=Scene.instantiate()
	game.options_path="user://qa_workplace.cfg"
	root.add_child(game)
	game.title_screen.hide()
	game.unfocused=false
	town=game.regions
	farm=game.state
	room=town.workplace
	town.open_region(farm,"village")
	town.listen(false)
	town.avatar=town.SHOPS[3][1]
	check(town._job_site()==-1,"outdoor market keeps its own F action")
	all_doors()
	guest_visits()
	if failures==0:
		explore()
		approach(Jobs.POLICE,true)
		tap(KEY_ESCAPE)
		outside(Jobs.POLICE)
		complete(Jobs.POLICE)
	if failures==0:
		var once:Dictionary=farm.snapshot()
		approach(Jobs.POLICE,false)
		tap(KEY_ENTER)
		check(room.mode=="walk" and not farm.jobs.active() and farm.snapshot()==once,"no second police wage")
		tap(KEY_ESCAPE)
		outside(Jobs.POLICE)
		complete(12)
		check(not farm.jobs.offer(farm,2).enabled,"daily limit after two indoor shifts")
		var resumed:int=farm.minute_of_day
		game._physics_process(1.0/farm.GAME_MINUTES_PER_SECOND)
		check(farm.minute_of_day==resumed+1,"clock resumes outside")
	town.close_region()
	game.queue_free()
	await process_frame
	Art.clear_cache()
	print("WORKPLACE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
