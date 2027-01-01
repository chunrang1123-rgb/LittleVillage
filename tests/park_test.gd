extends SceneTree
const Park=preload("res://scripts/park.gd")
const Farm=preload("res://scripts/game_state.gd")
const Travel=preload("res://scripts/local_travel.gd")
class Context:
	var id:="village"
	var avatar:=Vector2.ZERO
	var transport:={"kind":"walk"}
	var _farm=Farm.new()
var c:=Context.new()
var park:=Park.new()
var checks:=0
var failures:=0

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<10: printerr("FAIL ",note)
		failures+=1

func press(k:int,down:=true,echo:=false)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.pressed=down
	e.echo=echo
	park.input_event(c,e)

func tap(k:int)->void:
	press(k)
	press(k,false)

func mouse(p:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=p
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	park.input_event(c,e)

func drag(p:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.position=p
	park.input_event(c,e)

func basket(wins:int)->void:
	c.avatar=Vector2(6482,1149)
	check(park.interact(c) and park.playing and park.sport=="basket","start basketball")
	mouse(Vector2.ZERO,true)
	check(not park.dragging,"outside ball")
	mouse(Park.START,true)
	drag(Park.START+park.assist())
	check(park.dragging and absf(park._error(park.aim*3))<0.01,"exact preview")
	park.cancel_input()
	mouse(Park.START+park.assist(),false)
	check(not park.dragging and park._flight==0.0,"focus cancellation")
	mouse(Park.START,true)
	mouse(Park.START,false)
	check(park._flight==0.0,"tap cannot launch a stray ball")
	for i in 3:
		mouse(Park.START,true)
		var goal:=Park.START+(park.assist() if i<wins else Vector2(69,-62))
		drag(goal)
		check(absf(park._error(park.aim*3))<=Park.REACH if i<wins else absf(park._error(park.aim*3))>Park.REACH,"aim indicator")
		mouse(goal,false)
		tap(KEY_SPACE)
		check(park._flight>0 and park.tries==i,"only one throw in flight")
		park.advance(c,1.4)
		check(park.tries==i+1 and park.score==mini(i+1,wins),"score basketball")
	check(park.finished and park.playing,"receipt basketball")
	tap(KEY_ENTER)
	check(not park.playing,"leave basketball")

func bars()->void:
	c.avatar=Park.BARS+Vector2(0,18)
	check(not Park.blocked(c.avatar),"accessible bars")
	check(park.interact(c) and park.sport=="bars","start bars")
	tap(KEY_SPACE)
	check(park._grips==0,"no timing shortcut")
	tap(KEY_RIGHT)
	check(park._grips==0 and park._slips==1,"wrong hand")
	for i in 3:
		for j in 4:
			var side:=(i+j)%2
			if j%2==0:
				var k:=KEY_LEFT if side==0 else KEY_RIGHT
				press(k)
				press(k,true,true)
				press(k)
				press(k,false)
			else:
				mouse(Park.HANDS[side].get_center(),true)
				mouse(Park.HANDS[side].get_center(),false)
			park.advance(c,0.1)
			check(park._grips==j+1,"one grip at a time")
		park.advance(c,0.6)
		check(park.tries==i+1 and park.score==i+1,"bars complete round")
	check(park.finished and park._slips==1,"only real slip")
	mouse(Park.NEXT.get_center(),true)
	check(not park.playing,"click receipt")

func step()->void:
	c.avatar=Park.STEPPER+Vector2(0,18)
	check(not Park.blocked(c.avatar),"accessible stepper")
	check(park.interact(c) and park.sport=="step","start stepper")
	park.advance(c,15.0)
	check(not park.finished and park._timer==0.0,"time waits for first drive")
	press(KEY_UP)
	park.advance(c,1.2)
	check(park.cadence>0.71 and park._good>0,"speed and credit")
	park.cancel_input()
	park.advance(c,2)
	check(park.cadence==0,"focus clears hold")
	park.advance(c,15)
	check(park.finished and not park._success and park.score<3,"held key alone cannot win")
	tap(KEY_ENTER)
	for hz in [15,60,7]:
		park.interact(c)
		var foot:=Vector2(200,177)
		mouse(foot,true)
		for j in 10*hz:
			if park.finished:break
			if park.cadence>=0.64:mouse(foot,false)
			elif park.cadence<=0.46:mouse(foot,true)
			park.advance(c,1.0/hz)
		check(park.finished and park.score==3 and park._good>=Park.EFFORT,"pedal and coast at %d Hz"%hz)
		tap(KEY_ENTER)

func run_lap()->void:
	c.avatar=Park.ENTRY
	check(park.interact(c) and park.laps==1,"start lap")
	for j in range(1,Park.TRACK.size()):
		var p:Vector2=Park.TRACK[j]
		while c.avatar.distance_to(p)>0.5:
			c.avatar=c.avatar.move_toward(p,8.0)
			check(not Park.blocked(c.avatar),"unobstructed track")
			park.advance(c,0.05)
		if j<Park.TRACK.size()-1: check(park.laps==j+1,"next checkpoint "+str(j))
	check(park.laps==-1 and "완주" in park.hint(c),"finish lap")

func _initialize()->void:
	c._farm.vitals.stamina=58
	var old:=c._farm.snapshot()
	c.id="farm"
	c.avatar=Park.ENTRY
	check(park.hint(c)=="" and not park.interact(c),"only village")
	c.id="village"
	c.transport.kind="bike"
	check(park.interact(c) and park.laps<0 and not park.playing,"dismount")
	c.transport.kind="walk"
	park.interact(c)
	c.avatar=Park.TRACK[3]
	park.advance(c,0.03)
	check(park.laps<0,"no shortcuts by teleport")
	c.avatar=Park.ENTRY
	park.interact(c)
	c._farm.rider.mounted=true
	park.advance(c,0.03)
	check(park.laps<0,"abandon when mounting")
	c._farm.rider.mounted=false
	c.avatar=Vector2(6482,1149)
	park.interact(c)
	for j in 5: tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(park._success and park._flight>0,"keyboard-only aim and shoot")
	tap(KEY_ESCAPE)
	park.advance(c,2)
	check(not park.playing and c._farm.snapshot()==old,"cancelled exercise leaves farm unchanged")
	basket(1)
	check(c._farm.snapshot()==old,"practice misses never cost resources")
	basket(2)
	check(c._farm.vitals.stamina==65 and c._farm.travel.sport_day==1,"earned recovery")
	var paid:=c._farm.snapshot()
	bars()
	step()
	run_lap()
	check(c._farm.snapshot()==paid,"one recovery shared by all activities")
	park.reset()
	var restored:=Travel.new()
	check(restored.restore(c._farm.travel.snapshot(),1) and restored.sport_day==1,"saved completion")
	c._farm.day+=1
	run_lap()
	check(c._farm.vitals.stamina==72 and c._farm.travel.sport_day==2,"new day new lap recovery")
	park.reset()
	check(not park.playing and park.laps<0 and not park.finished,"reset")
	print("PARK ",checks," checks, ",failures," failures")
	quit(int(failures>0))
