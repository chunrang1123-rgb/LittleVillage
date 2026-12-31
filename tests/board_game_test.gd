extends SceneTree
## Exercise the board through the viewport. Small fixtures set up tactical
## positions, while a full unseeded game checks alternating live input and AI.
const Farm=preload("res://scripts/game_state.gd")
const Omok=preload("res://scripts/board_game.gd")
var room:=Omok.new()
var farm:=Farm.new()
var checks:=0
var failures:=0
var closes:=0

func _initialize()->void: run.call_deferred()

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

func point(p:Vector2,press:=true)->void:
	var world:=room.get_global_transform_with_canvas()*p
	var motion:=InputEventMouseMotion.new()
	motion.position=world
	root.push_input(motion,true)
	if not press: return
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.position=world
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		root.push_input(e,true)

func controls()->void:
	var before:=farm.snapshot()
	room.open_view(farm,9,false)
	check(not room.visible,"reject wrong site")
	room.open_view(farm,10,true)
	check(room.visible and room.mode=="ready" and room.progress==0,"ready")
	point(room.PLAY.get_center())
	check(room.mode=="play" and room.cursor==Vector2i(5,5),"start by mouse")
	tap(KEY_A)
	tap(KEY_DOWN)
	check(room.cursor==Vector2i(4,6),"WASD and arrows")
	tap(KEY_SPACE)
	check(room.last==Vector2i(4,6) and room._at(room.last)==1 and room.waiting>0,"black moves first")
	var board:=room.board.duplicate()
	point(room._pos(Vector2i(7,9)))
	tap(KEY_ENTER)
	check(room.progress==1 and room.board==board,"input blocked while white thinks")
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	room._process(1.2)
	check(room.progress==1 and room.waiting>0,"unfocused clock frozen")
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	room._process(0.30)
	check(room.progress==1,"AI delay")
	room._process(0.24)
	check(room.progress==2 and room.waiting==0 and room._at(room.last)==2,"one white reply")
	board=room.board.duplicate()
	point(room._pos(Vector2i(4,6)))
	point(room._pos(room.last))
	point(room._pos(Vector2i(-1,0)))
	room._process(1.0)
	check(room.progress==2 and room.board==board,"reject occupied and off-board")
	point(room._pos(Vector2i(0,0)),false)
	tap(KEY_UP)
	tap(KEY_LEFT)
	check(room.cursor==Vector2i.ZERO,"upper bound")
	point(room._pos(Vector2i(10,10)),false)
	tap(KEY_S)
	tap(KEY_D)
	check(room.cursor==Vector2i(10,10),"lower bound")
	point(room._pos(room.cursor)+Vector2(4,-3))
	check(room.progress==3 and room._at(Vector2i(10,10))==1,"click snaps to intersection")
	tap(KEY_ESCAPE)
	room._process(1.0)
	check(not room.visible and closes==1 and farm.snapshot()==before,"abort pending AI at no cost")

func put(p:Vector2i,stone:int)->void:
	room.board[p.y*room.N+p.x]=stone
	room.progress+=1

func wins()->void:
	room.open_view(farm,10,true)
	for i in 4:
		tap(KEY_ENTER)
		var start:=Vector2i(0,10) if i==3 else Vector2i.ZERO
		var axis:Vector2i=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i(1,1),Vector2i(1,-1)][i]
		for k in [0,1,3,4]: put(start+axis*k,1)
		for p in [Vector2i(6,6),Vector2i(8,6),Vector2i(8,8),Vector2i(5,8)]: put(p,2)
		var middle:=start+axis*2
		var minute:int=farm.minute_of_day
		var energy:int=farm.vitals.stamina
		check(room.reply()==middle,"AI blocks broken four on axis "+str(i))
		point(room._pos(middle))
		check(room.mode=="done" and room.result.contains("내가") and room.progress==9,"black wins on axis "+str(i))
		check(room.streak.size()==2 and room.streak.has(room._pos(start)) and room.streak.has(room._pos(start+axis*4)),"highlight endpoints")
		check(farm.minute_of_day==minute+20 and farm.vitals.stamina==energy+(6 if i==0 else 0),"one daily recovery")
		var done:=farm.snapshot()
		point(room._pos(Vector2i(9,9)))
		room._finish()
		check(room.progress==9 and farm.snapshot()==done,"completed round immutable")
		tap(KEY_R)
		check(room.mode=="ready" and room.progress==0 and room.streak.is_empty() and room.board.count(0)==121 and room.result=="" and room.waiting==0,"replay clears state")
	point(room.EXIT.get_center())
	check(not room.visible and closes==2,"mouse exit")

func white_win()->void:
	room.open_view(farm,10,true)
	tap(KEY_ENTER)
	for x in 4:
		put(Vector2i(x,2),1)
		put(Vector2i(x,7),2)
	point(room._pos(Vector2i(7,6)))
	check(room.reply()==Vector2i(4,7),"AI takes win before blocking")
	var minute:int=farm.minute_of_day
	room._process(0.6)
	check(room.mode=="done" and room.result.contains("이웃") and room.last==Vector2i(4,7),"white wins")
	check(farm.minute_of_day==minute+20 and room.recovery==0,"AI win also completes activity")
	tap(KEY_ENTER)
	check(not room.visible,"Enter returns")

func live_game()->void:
	room.open_view(farm,10,true)
	tap(KEY_ENTER)
	var minute:int=farm.minute_of_day
	for turn in 61:
		if room.mode!="play": break
		var empty:=room.board.find(0)
		if empty<0: break
		point(room._pos(Vector2i(empty%Omok.N,empty/Omok.N)))
		check(room.progress==turn*2+1 and room.board[empty]==1,"live placement")
		if room.mode=="play":
			room._process(0.52)
			check(room.progress==turn*2+2 and room._at(room.last)==2,"live white move")
	check(room.mode=="done" and room.result!="" and farm.minute_of_day==minute+20,"complete live round")
	tap(KEY_ESCAPE)

func late()->void:
	farm.minute_of_day=100
	var before:=farm.snapshot()
	room.open_view(farm,10,true)
	check(room.mode=="late","bedtime boundary")
	tap(KEY_ENTER)
	check(not room.visible and farm.snapshot()==before,"no overnight charge")
	farm.minute_of_day=99
	room.open_view(farm,10,true)
	check(room.mode=="ready","one minute remains after activity")
	tap(KEY_ENTER)
	for x in 4:
		put(Vector2i(x,0),1)
		put(Vector2i(x,8),2)
	point(room._pos(Vector2i(4,0)))
	check(room.mode=="done" and farm.minute_of_day==119,"last valid finish")
	tap(KEY_R)
	check(room.mode=="late" and room.progress==0,"late replay denied")
	tap(KEY_ESCAPE)

func run()->void:
	root.add_child(room)
	room.closed.connect(func(): closes+=1)
	await process_frame
	room.set_process(false)
	farm.vitals.stamina=11
	controls()
	wins()
	white_win()
	live_game()
	late()
	room.queue_free()
	await process_frame
	print("BOARD GAME ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
