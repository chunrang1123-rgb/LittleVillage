extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Room=preload("res://scripts/hill_rooms.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var farm:=Farm.new()
var room:=Room.new()
var n:=0
var bad:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	n+=1
	if not ok:
		bad+=1
		printerr("FAIL ",what)

func key(k:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=pressed
	root.push_input(e,true)

func tap(k:int)->void:
	key(k,true)
	key(k,false)

func mouse(pt:Vector2,pressed:=true)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=pt
	e.pressed=pressed
	root.push_input(e,true)

func start(which:int)->void:
	room.open_view(farm,which,false)
	tap(KEY_E)
	for i in 32:room._process(1.0/15)
	tap(KEY_E)
	check(room.phase==1 and room.bench.stage==0 and room._near(),"open at desk")

func tea()->void:
	var bench=room.bench
	for leaf in 3:
		start(3)
		var before:=farm.snapshot()
		mouse(Vector2(161+157*leaf,180))
		mouse(Vector2(161+157*leaf,180),false)
		check(bench.stage==1 and bench.kind==leaf,"select leaves")
		mouse(Vector2(355,193))
		room._process(.6)
		room.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
		check(bench.held==0 and bench.level==0,"focus loss clears hold")
		key(KEY_SPACE,true)
		room._process(.35)
		key(KEY_SPACE,false)
		check(bench.level>0 and bench.stage==1,"underfilled kettle")
		key(KEY_SPACE,true)
		room._process(1.65)
		key(KEY_SPACE,false)
		check(bench.level==0 and bench.stage==1,"overflow reset")
		mouse(Vector2(320,200))
		room._process(1.2)
		mouse(Vector2(320,200),false)
		check(bench.stage==2 and not bench.ready(),"release advances to brewing")
		tap(KEY_SPACE)
		check(bench.stage==2,"too early")
		room._process(6.0)
		tap(KEY_SPACE)
		check(bench.stage==2 and bench.elapsed==0,"retry too strong")
		room._process(2.5)
		mouse(Vector2(320,180))
		check(bench.stage==3 and room.phase==1,"sip stage")
		tap(KEY_SPACE)
		tap(KEY_SPACE)
		check(bench.steps==1,"sip cooldown")
		room._process(.8)
		tap(KEY_ENTER)
		check(bench.steps==2 and room.phase==1 and farm.snapshot()==before,"partial activity grants nothing")
		room._process(.8)
		tap(KEY_SPACE)
		check(bench.finished and room.phase==2 and farm.hills.done(farm.day,3),"three sips finish")
		if leaf>0:check(farm.snapshot()==before,"no repeat bonus")
		room.close_view()

func mill()->void:
	start(1)
	var bench=room.bench
	var before:=farm.snapshot()
	for i in 5:
		mouse(Vector2(200 if bench.right_grain() else 410,180))
		check(bench.stage==0 and bench.steps==i,"reject wrong grain")
		mouse(Vector2(410 if bench.right_grain() else 200,180))
	check(bench.stage==1,"grain complete")
	for i in 8:mouse(Vector2(145 if i%2==0 else 460,184))
	tap(KEY_DOWN)
	check(bench.stage==2 and bench.steps==0,"sieve lift first")
	for i in 5:tap(KEY_UP if i%2==0 else KEY_DOWN)
	check(room.phase==1 and farm.snapshot()==before,"sifting still incomplete")
	tap(KEY_ESCAPE)
	check(room.phase==0 and farm.snapshot()==before,"cancel returns to floor without reward")
	tap(KEY_E)
	check(bench.stage==0 and bench.steps==0,"start over")
	for i in 5:tap(KEY_RIGHT if bench.right_grain() else KEY_LEFT)
	for i in 8:tap(KEY_LEFT if i%2==0 else KEY_RIGHT)
	for i in 6:tap(KEY_W if i%2==0 else KEY_S)
	check(room.phase==2 and farm.item_count("buckwheat_seed")==1 and farm.hills.total()==2,"sifting reward")
	room.close_view()

func run()->void:
	farm.start_farm()
	root.add_child(room)
	tea()
	mill()
	room.free()
	Art.clear_cache()
	print("HILL WORKBENCH ",n," checks, ",bad," failures")
	quit(int(bad>0))
