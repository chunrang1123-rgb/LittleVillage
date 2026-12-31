extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Venue=preload("res://scripts/leisure.gd")
var room:=Venue.new()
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

func hold(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=down
	root.push_input(e,true)

func click(rect:Rect2)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=room.get_global_transform_with_canvas()*rect.get_center()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func step(seconds:float)->void:
	while seconds>0.0001:
		room._process(minf(0.05,seconds))
		seconds-=0.05

func complete(i:int,variant:int)->void:
	room.open_view(farm,i,false)
	var before:=farm.snapshot()
	var minute:=farm.minute_of_day
	var money:=farm.coins
	var energy:=farm.vitals.stamina
	var bonus:=0 if farm.travel.leisure_day==farm.day else Venue.BONUS
	check(room.visible and room.mode=="ready","active "+str(i))
	click(room.PLAY)
	check(room.mode=="play" and farm.snapshot()==before,"enter")
	match i:
		0:
			tap(KEY_ENTER)
			check(not room.pastimes.glazed,"no automatic pottery")
			tap(KEY_RIGHT)
			tap(KEY_UP)
			click(Rect2(387,124,6,2))
			check(room.pastimes.clay[3]==70 and room.pastimes.clay[4]==43,"clay shaping")
			tap(KEY_ENTER)
			for n in 3: click(room._slot((n+variant)%3))
			check(room._choice[0]==variant,"glaze")
		1:
			tap(KEY_1)
			check(room.progress==0,"listen first")
			step(3.8)
			tap(KEY_1+(room._pattern()[0]+1)%3)
			check(room.progress==0,"wrong beat retriable")
			for n in room._pattern(): tap(KEY_1+n)
			check(room.points==6,"echoed six beats")
		2:
			step(4.7)
			check(room.elapsed==4.0 and room.mode=="play","film waits on fork")
			tap(KEY_1+variant)
			step(5.2)
			check(room._target==[0,1,3][variant],"film choice")
		3:
			var game:=room.pastimes
			for n in 12:
				step(game.beat(room,n)-room.elapsed)
				var key:int=game.KEYS[game.LANES[n]]
				if n%3==2:
					hold(key,true)
					step(0.64)
					hold(key,false)
				else:
					if variant==1:click(Rect2(175,122+47*game.LANES[n],6,4))
					else:tap(key)
					tap(key)
				check(room.points==n+1,"one successful note per syllable")
			step(0.71)
			check(room.points==12,"all syllables")
		4:
			var game:=room.pastimes
			step(0.20)
			for n in 10:
				var choice:=game.hole(room,n)
				if variant==2:tap(KEY_1+choice)
				else:click(Rect2(game.center(choice),Vector2.ONE))
				tap(KEY_1+choice)
				step(Venue.TURN)
			step(0.10)
			check(room.points==10,"one hit per hole")
		5:
			tap(KEY_1+variant)
			check(room._book==variant,"story choice")
			for n in 3: tap(KEY_ENTER)
	check(room.mode=="done","finish "+str(i))
	check(farm.coins==money and farm.minute_of_day==minute+Venue.COST,"20 minutes, no pay")
	check(farm.vitals.stamina==energy+bonus and farm.travel.leisure_day==farm.day,"once per day")
	var after:=farm.snapshot()
	room._finish()
	check(farm.snapshot()==after,"idempotent finish")
	tap(KEY_R)
	check(room.mode=="ready" and room.progress==0,"replay")
	tap(KEY_ESCAPE)
	check(not room.visible and farm.snapshot()==after,"replay cancel")

func run()->void:
	root.add_child(room)
	room.set_process(false)
	room.closed.connect(func():closes+=1)
	farm.vitals.spend(42)
	for variant in 3:
		if variant>0:
			farm.sleep_until_morning()
			farm.vitals.spend(42)
		for i in 6:
			var start:=farm.snapshot()
			room.open_view(farm,i,false)
			tap(KEY_ENTER)
			step(0.4)
			room._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
			var held:=room.elapsed
			step(1.0)
			check(room.elapsed==held,"unfocused")
			room._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
			tap(KEY_ESCAPE)
			check(farm.snapshot()==start,"no fee for cancelling")
			complete((i+variant)%6,variant)
			var copy:=Farm.new()
			check(copy.restore(farm.snapshot()) and copy.travel.leisure_day==farm.day,"saved recovery")
	check(closes==36,"exactly one signal per close")
	room.open_view(farm,3,false)
	tap(KEY_ENTER)
	step(room.pastimes.beat(room,2))
	tap(KEY_D)
	step(0.7)
	check(room.points==0,"short tap cannot resolve sustained note")
	step(room.pastimes.beat(room,5)-room.elapsed)
	hold(KEY_S,true)
	room._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	room._notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	step(0.7)
	check(room.points==0 and room.pastimes.held<0,"focus clears hold")
	room.close_view()
	room.open_view(farm,4,false)
	tap(KEY_ENTER)
	step(Venue.TURN*2+0.15)
	var hole:=room.pastimes.hole(room,2)
	tap(KEY_1+(hole+4)%9)
	tap(KEY_1+hole)
	check(room.points==0 and room._note.contains("다람쥐"),"chipmunk consumes attempt")
	room.close_view()
	farm.minute_of_day=100
	room.open_view(farm,1,false)
	check(room.mode=="late","finish before 02:00")
	room.close_view()
	farm.minute_of_day=99
	room.open_view(farm,0,false)
	check(room.mode=="ready","one minute left")
	tap(KEY_ENTER)
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	farm.tick(3.0)
	for i in 3: tap(KEY_1)
	check(room.mode=="late" and farm.minute_of_day==102,"stale activity cannot settle")
	room.close_view()
	room.queue_free()
	await process_frame
	print("LEISURE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
