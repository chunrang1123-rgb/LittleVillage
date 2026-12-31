extends SceneTree
const Court=preload("res://scripts/court_games.gd")
const Farm=preload("res://scripts/game_state.gd")
var court:=Court.new()
var farm:=Farm.new()
var checks:=0
var failures:=0
var exits:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	failures+=1
	if failures<=12: printerr("FAIL ",note)
func key(k:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=pressed
	root.push_input(e,true)
func tap(k:int)->void:
	key(k,true)
	key(k,false)
func click(p:Vector2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=court.get_global_transform_with_canvas()*p
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)
func move_mouse(p:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.position=court.get_global_transform_with_canvas()*p
	root.push_input(e,true)

func compete(win:bool,mouse:bool,dt:float)->void:
	var saved:=farm.snapshot()
	var can_drop:=false
	var can_clear:=false
	var step:=0
	while court.mode!="done" and step<2500:
		step+=1
		if court.mode in ["ready","point"]:
			if mouse: click(court.PLAY.get_center())
			else: tap(KEY_ENTER)
			check(court.mode=="play" and court.rally==1 and court.receiving==1,"player serves")
			check(farm.snapshot()==saved,"no payment before match point")
		if win and court.receiving==0:
			var diff:=court._goal-float(court._runner[0])
			var left:bool=court._runner[1]>0
			if mouse:
				if court.site==6:
					move_mouse(Vector2(320+151*court._goal,170 if left else 270))
				else:
					click(Vector2(320+151*court._goal,267))
					click((court.CLEAR_BOX if court.rally==2 else court.DROP_BOX).get_center())
			else:
				key(KEY_LEFT,diff< -0.085)
				key(KEY_RIGHT,diff>0.085)
				if court.site==6:tap(KEY_UP if left else KEY_DOWN)
				else:tap(KEY_Z if court.rally==2 else KEY_X)
		if court.receiving==1 and court.site==7 and court.rally>1:
			can_drop=can_drop or court._drop
			can_clear=can_clear or not court._drop
		court._process(dt)
		check(court._ball(court.progress).is_finite(),"bounded flight")
	check(court.mode=="done" and court.score[0 if win else 1]==3,"match completed "+str([court.site,court.mode,court.score,mouse,dt]))
	if win and court.site==7:check(can_drop and can_clear,"mix clears and drops")
func run()->void:
	root.add_child(court)
	court.set_process(false)
	court.closed.connect(func():exits+=1)
	for site in [6,7]:
		farm=Farm.new()
		farm.vitals.stamina=41
		farm.minute_of_day=641
		var original:=farm.snapshot()
		court.open_view(farm,site,false)
		check(court.mode=="ready" and court.site==site,"right venue")
		tap(KEY_E)
		while court.receiving==1 and court.mode=="play": court._process(0.10)
		var old:float=court._runner[0]
		court._process(0.15)
		tap(KEY_SPACE)
		check(court.receiving==0 and court._runner[0]==old and court._shot==court.NONE,"no automatic footwork or generic hit")
		var p:=court.progress
		court._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		court._process(0.1)
		check(court.progress==p,"paused on focus loss")
		court._notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_IN)
		if site==6:
			var x:=320+151*court._goal
			move_mouse(Vector2(x,170))
			check(court._angle()< -0.40 and court._ready_to_hit(),"tilted left")
			move_mouse(Vector2(x,270))
			check(court._angle()>0.40 and court._ready_to_hit(),"tilted right")
			tap(KEY_Z)
			check(court._shot==court.NONE,"badminton shot ignored")
			while court.mode=="play" and court.receiving==0:court._process(0.10)
			check(court.rally==3 and court.receiving==1,"no tap for return")
		else:
			tap(KEY_Z)
			check(court._shot==court.CLEAR,"queue clear")
			tap(KEY_X)
			check(court._shot==court.DROP,"change to drop")
			while court.mode=="play" and court.receiving==0:court._process(0.10)
			check(court.score[1]==1 and court.rally==2,"shot without reach misses")
			tap(KEY_ENTER)
			while court.mode=="play" and court.receiving==1:court._process(0.10)
			click(Vector2(320+151*court._goal,240))
			while court.mode=="play" and court.receiving==0:court._process(0.10)
			check(court.score[1]==2 and court._ready_to_hit(),"walk without selecting a shot misses")
		tap(KEY_ESCAPE)
		check(not court.visible and farm.snapshot()==original,"leave early")
		court.open_view(farm,site,false)
		compete(true,site==7,1.0/30)
		check(farm.vitals.stamina==47 and farm.travel.leisure_day==farm.day and farm.minute_of_day==661,"one leisure reward")
		court._finish()
		check(farm.minute_of_day==661,"idempotent receipt")
		tap(KEY_R)
		compete(false,false,1.0/15)
		check(farm.vitals.stamina==47 and farm.minute_of_day==681 and court.recovery==0,"repeat spends twenty minutes only")
		tap(KEY_R)
		compete(true,site==6,1.0/15)
		check(farm.minute_of_day==701 and court.recovery==0,"second input method")
		click(court.EXIT.get_center())
		court.close_view()
		farm.minute_of_day=110
		var before:=farm.snapshot()
		court.open_view(farm,site,false)
		check(court.mode=="late","insufficient time")
		tap(KEY_ENTER)
		check(farm.snapshot()==before and not court.visible,"no forced sleep from game")
	check(exits==6,"close emits once")
	court.queue_free()
	await process_frame
	print("COURT GAMES ",checks," checks, ",failures," failures")
	quit(int(failures>0))
