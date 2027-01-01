extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Marsh=preload("res://scripts/marsh.gd")
const View=preload("res://scripts/paddy_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var bad:=0
var plot
var v
var f
var logbook

func _initialize()->void:run.call_deferred()

func check(ok:bool,task:String)->void:
	checks+=1
	if not ok and bad<12:printerr("FAIL marsh ",task)
	if not ok:bad+=1

func tap(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		root.push_input(e,true)

func mouse(x:float,y:float,pressed:bool)->void:
	var e:=InputEventMouseButton.new()
	e.position=v.get_global_transform_with_canvas()*Vector2(x,y)
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	root.push_input(e,true)

func click(x:float,y:float)->void:
	mouse(x,y,true)
	mouse(x,y,false)

func advance(n:int)->void:
	for i in n:v._process(.05)

func roundtrip()->void:
	var g:=Farm.new()
	check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and g.paddy.snapshot()==f.paddy.snapshot(),"save on day "+str(f.day))

func start()->void:
	f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.guardians.choose("hyeonmu",1)
	logbook=f.paddy.marsh
	plot.open_view(f,false)
	tap(KEY_M)
	check(v.visible and plot.visible and v.mode==v.PICK,"M bank")

func frog()->void:
	tap(KEY_1)
	tap(KEY_SPACE)
	var k:Array=[KEY_LEFT,KEY_UP,KEY_RIGHT]
	tap(k[(v.target_pad()+1)%3])
	check(v.hops==0 and v.ttl>0,"wrong leaf")
	for j in 3:
		click(v.PADS[v.target_pad()],208)
		tap(k[v.target_pad()])
		check(v.hops==j+1,"skip repeated input while jumping")
		advance(13)
	check(v.mode==v.CAUGHT,"caught frog")

func walks()->void:
	start()
	var before:Dictionary=f.snapshot()
	tap(KEY_3)
	click(300,340)
	check(v.mode==v.PICK,"lock offseason")
	frog()
	advance(6)
	tap(KEY_ESCAPE)
	check(v.mode==v.PICK and f.snapshot()==before,"cancel before releasing")
	frog()
	advance(10)
	click(320,340)
	check(v.mode==v.FREE and logbook.first==[1,0,0],"stamp after release")
	before=f.snapshot()
	logbook.release(f,0)
	check(before==f.snapshot(),"no repeat reward")
	roundtrip()
	tap(KEY_ESCAPE)
	tap(KEY_M)
	check(not v.visible and plot.visible,"back to paddy")
	for j in 28:f.sleep_until_morning()
	tap(KEY_M)
	tap(KEY_2)
	tap(KEY_SPACE)
	tap(KEY_SPACE)
	check(v.mode==v.PLAY and not v.band,"premature net lift")
	for j in 90:
		var e:=InputEventMouseMotion.new()
		e.position=v.get_global_transform_with_canvas()*v.fish()
		root.push_input(e,true)
		advance(1)
		if v.band:break
	check(v.band,"mouse tracking")
	click(320,330)
	advance(12)
	click(320,330)
	check(logbook.first==[1,29,0] and v.mode==v.FREE,"record loach")
	roundtrip()
	plot.close_view()
	check(not v.visible,"paddy closes child")
	for j in 28:f.sleep_until_morning()
	f.vitals.spend(25)
	var prev:int=f.vitals.stamina
	plot.open_view(f,false)
	click(520,336)
	check(v.visible and v.idx==2,"click encounter")
	click(523,140)
	mouse(340,330,true)
	advance(8)
	mouse(340,330,false)
	check(v.mode==v.PLAY and v.focus==0,"hopper miss")
	mouse(330,340,true)
	v._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not v.hold,"release input on focus loss")
	mouse(330,340,true)
	advance(23)
	mouse(330,340,false)
	check(v.mode==v.CAUGHT,"hopper airborne")
	advance(8)
	tap(KEY_SPACE)
	check(logbook.first==[1,29,57] and logbook.total()==3 and f.vitals.stamina==prev+15,"all three")
	roundtrip()
	plot.close_view()
	for j in 28:f.sleep_until_morning()
	plot.open_view(f,false)
	tap(KEY_M)
	for j in 3:
		tap(KEY_1+j)
		tap(KEY_SPACE)
		check(v.mode==v.PICK and not v.available(),"winter journal")
	tap(KEY_ESCAPE)
	plot.close_view()
	for j in 28:f.sleep_until_morning()
	f.vitals.spend(20)
	prev=f.vitals.stamina
	logbook.release(f,0)
	check(logbook.first==[1,29,57] and logbook.last==[113,29,57] and f.vitals.stamina==prev+3,"repeat next year")
	roundtrip()
	before=f.snapshot()
	var d:Dictionary=before.duplicate(true)
	for failure in [[0,29,57],[1,29,41],[1,29,85],[1,29,999],[1,29,57.1],[1,29,false],[],null]:
		d.paddy.marsh.first=failure
		check(not f.restore(d) and f.snapshot()==before,"reject invalid first")
	d=before.duplicate(true)
	for failure in [[0,29,57],[1,15,57],[1,29,999],[1,29,58.5],["1",29,57],[],true]:
		d.paddy.marsh.last=failure
		check(not f.restore(d) and f.snapshot()==before,"reject invalid last")

func tending(method:int)->void:
	start()
	tap(KEY_ESCAPE)
	for j in 3:f.paddy.perform(f,0)
	for j in 8:f.sleep_until_morning()
	f.paddy.perform(f,0)
	for j in 4:f.sleep_until_morning()
	f.paddy.tend(f,method)
	tap(KEY_M)
	check(f.paddy.care==1 and f.paddy.ducks==(method==1),"method applied")
	for j in 3:
		check(v.available()==(method==1),"duck access, spray rest")
		if method==2:check(logbook.release(f,0)=="" and logbook.total()==0,"cannot bypass closure")
		f.sleep_until_morning()
	check(v.available(),"bank reopens")
	logbook.release(f,0)
	roundtrip()
	plot.close_view()

func run()->void:
	plot=View.new()
	root.add_child(plot)
	v=plot.marsh
	for j in range(1,1121):
		var d:=(j-1)%112+1
		check(Marsh.in_season(j,0)==(d<=56) and Marsh.in_season(j,1)==(d>=9 and d<=84) and Marsh.in_season(j,2)==(d>=43 and d<=84),"calendar")
	walks()
	tending(1)
	tending(2)
	plot.queue_free()
	await process_frame
	Art.clear_cache()
	print("MARSH ",checks," checks, ",bad," failures")
	quit(int(bad>0))
