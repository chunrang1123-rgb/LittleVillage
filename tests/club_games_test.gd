extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Club=preload("res://scripts/club_games.gd")
var room:=Club.new()
var farm:=Farm.new()
var checks:=0
var failures:=0
var closes:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func click(p:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=room.get_global_transform_with_canvas()*p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func roll()->void:
	check(room.rolling,"shot launched")
	var velocity:=room.velocity.duplicate()
	tap(KEY_SPACE)
	tap(KEY_LEFT)
	check(velocity==room.velocity,"cannot change shot after delivery")
	for n in 200:
		room._process(0.04)
		if not room.rolling: break
	check(not room.rolling,"motion settles")
	for p in room.bodies:
		check(p.is_finite(),"finite simulation")
		if room.site==Club.CAROM:
			check(Club.CLOTH.grow(-Club.BALL+0.1).has_point(p),"ball stays on cloth")

func bowling()->void:
	room.open_view(farm,8,false)
	var minute:=farm.minute_of_day
	var before:=farm.snapshot()
	var energy:int=farm.vitals.stamina
	click(room.PLAY.get_center())
	check(room.mode=="play" and room.bodies.size()==11,"ten pins")
	tap(KEY_UP)
	tap(KEY_RIGHT)
	check(room.lane_x<0 and room.heading>0,"aim by keyboard")
	tap(KEY_DOWN)
	tap(KEY_LEFT)
	tap(KEY_SPACE)
	roll()
	check(room.progress==1 and room.points==10,"center strike")
	check(room.lane_x!=0,"second frame starts at another mark")
	click(Vector2(152,145))
	roll()
	check(room._turn==1 and room.points==10 and room.bodies.size()==11,"gutter carries rack")
	check(farm.snapshot()==before,"no charge before last frame")
	click(room._project(Vector2(0,120)))
	roll()
	check(room.progress==2 and room._turn==0 and room.points>=10,"second throw wraps")
	tap(KEY_SPACE)
	roll()
	if room.mode=="play":
		check(room._turn==1 and room.bodies.size()<=11,"only standing pins carried over")
		tap(KEY_SPACE)
		roll()
	check(room.mode=="done" and room.scorecard.size()==3 and room.points<=30,"three frames, raw pin count")
	check(farm.minute_of_day==minute+20 and farm.vitals.stamina==energy+6,"first activity reward")
	room._finish()
	check(farm.minute_of_day==minute+20,"finish once")
	tap(KEY_R)
	check(room.mode=="ready" and room.points==0 and room.progress==0,"replay resets")
	tap(KEY_ESCAPE)

func carom()->void:
	var minute:=farm.minute_of_day
	var energy:int=farm.vitals.stamina
	room.open_view(farm,9,false)
	tap(KEY_ENTER)
	tap(KEY_UP)
	tap(KEY_UP)
	check(room.heading<0,"fine aim")
	tap(KEY_SPACE)
	roll()
	check(room.points==1 and room.progress==1,"cue ball contacts both targets")
	for j in 4:
		click(Vector2(82,151))
		roll()
		if j<3: check(farm.minute_of_day==minute,"wait for final shot")
	check(room.mode=="done" and room.scorecard.size()==5 and room.points<=5,"five attempts")
	check(farm.minute_of_day==minute+20 and farm.vitals.stamina==energy and room.recovery==0,"shared leisure cap")
	tap(KEY_ENTER)

func run()->void:
	root.add_child(room)
	room.closed.connect(func(): closes+=1)
	await process_frame
	room.set_process(false)
	farm.vitals.stamina=10
	room.open_view(farm,1,false)
	check(not room.visible,"reject invalid site")
	for game in [8,9]:
		room.open_view(farm,game,false)
		var before:=farm.snapshot()
		tap(KEY_SPACE)
		tap(KEY_SPACE)
		room._process(0.10)
		var pose:=room.bodies.duplicate()
		room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		room._process(0.10)
		check(room.bodies==pose,"focus out freezes motion")
		room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		tap(KEY_ESCAPE)
		check(farm.snapshot()==before and not room.visible,"abort mid-shot")
	bowling()
	carom()
	check(closes==4,"one signal per close")
	farm.minute_of_day=100
	room.open_view(farm,9,false)
	check(room.mode=="late","bedtime guard")
	tap(KEY_ENTER)
	check(not room.visible and farm.minute_of_day==100,"no overtime")
	farm.minute_of_day=460
	room.open_view(farm,8,false)
	tap(KEY_SPACE)
	farm.minute_of_day=500
	room._finish()
	check(room.mode=="late" and farm.minute_of_day==500,"stale start guard")
	room.close_view()
	room.queue_free()
	await process_frame
	print("CLUB GAMES ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
