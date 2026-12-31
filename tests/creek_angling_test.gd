extends SceneTree
const GameState = preload("res://scripts/game_state.gd")
const Cast = preload("res://scripts/creek_angling.gd")
var failures:=0
var results:Array[int]=[]
var cancels:=0
var cast
func _initialize()->void:
	run.call_deferred()

func check(ok:bool,msg:String)->void:
	if not ok:
		failures+=1
		printerr("FAIL ",msg)

func step(seconds:float)->void:
	for i in range(ceili(seconds/0.05)):
		cast._process(0.05)

func key(code:Key,pressed:=true)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	cast._input(event)

func run()->void:
	var farm:=GameState.new()
	var before:=farm.snapshot()
	cast=Cast.new()
	root.add_child(cast)
	cast.resolved.connect(func(outcome:int):
		check(not cast.visible,"result hides before emission")
		results.append(outcome)
	)
	cast.cancelled.connect(func():
		check(not cast.visible,"cancel hides before emission")
		cancels+=1
	)
	cast.open_cast(farm)
	check(cast.active and cast.stage==Cast.Stage.READY,"prepare cast")
	key(KEY_ESCAPE)
	check(cancels==1 and results.is_empty(),"free cancel only in preparation")
	cast.open_cast(farm)
	key(KEY_SPACE)
	check(cast.stage==Cast.Stage.WAIT,"cast")
	cast._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	step(8)
	check(cast.stage==Cast.Stage.WAIT and cast.elapsed==0 and cast.paused,"focus pause")
	key(KEY_SPACE)
	check(not cast.paused and not cast.held,"resume without false hook")
	step(cast.wait_time+0.05)
	check(cast.stage==Cast.Stage.BITE,"timed bite")
	check(cast._range.text.contains("입질 반응 시간"),"bite window visible")
	key(KEY_SPACE)
	check(cast.stage==Cast.Stage.REEL and cast.held,"set hook")
	key(KEY_SPACE,false)
	check(not cast.held,"release")
	for i in range(600):
		if cast.stage!=Cast.Stage.REEL: break
		if cast.tension<0.37: key(KEY_SPACE)
		elif cast.tension>0.74: key(KEY_SPACE,false)
		cast._process(0.05)
	check(cast.stage==Cast.Stage.RESULT and cast.outcome==1,"reel and release skilled win")
	step(2)
	check(results==[1] and not cast.visible,"win dispatched once")
	cast._deliver()
	check(results==[1],"no duplicate")
	cast.open_cast(farm)
	key(KEY_SPACE)
	key(KEY_ESCAPE)
	check(cast.stage==Cast.Stage.RESULT and cast.outcome==-1,"cancel after cast loses attempt")
	step(2)
	check(results==[1,-1] and cancels==1,"loss signal and no free cancel")
	cast.open_cast(farm)
	key(KEY_SPACE)
	step(cast.wait_time+0.05)
	step(cast.hook_time+0.08)
	check(cast.stage==Cast.Stage.RESULT and cast.outcome==-1,"missed hook")
	step(2)
	cast.open_cast(farm)
	key(KEY_SPACE)
	step(cast.wait_time+0.05)
	key(KEY_SPACE)
	step(5)
	check(cast.stage==Cast.Stage.RESULT and cast.outcome==-1,"uncontrolled tension loses")
	step(2)
	cast.open_cast(farm)
	key(KEY_S)
	check(cast.slow,"slower mode")
	key(KEY_SPACE)
	step(cast.wait_time)
	check(cast.stage==Cast.Stage.WAIT,"slower time gives more response")
	cast.close_cast()
	check(before==farm.snapshot(),"modal never mutates economic state")
	var unblessed_window:float=cast.hook_time
	check(farm.guardians.choose("cheongryong"),"choose fishing guardian")
	cast.open_cast(farm)
	check(cast.support>0 and cast.hook_time>unblessed_window,"guardian actually widens bite window")
	cast.close_cast()
	cast.queue_free()
	await process_frame
	if failures==0: print("CREEK ANGLING PASS: cast, bite, reel, release, cancellation, failure, focus and slower mode")
	quit(0 if failures==0 else 1)
