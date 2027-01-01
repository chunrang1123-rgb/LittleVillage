extends SceneTree
## Earlier wins are seeded through the same result API as a completed match.
## Each final itself uses the real controls, physics and settlement.
const Farm=preload("res://scripts/game_state.gd")
const Court=preload("res://scripts/court_games.gd")
const Club=preload("res://scripts/club_games.gd")
const Omok=preload("res://scripts/board_game.gd")
const Park=preload("res://scripts/park.gd")
const Art=preload("res://scripts/minhwa_art.gd")
class Visitor:
	var _farm
	var id:="village"
	var transport:={"kind":"walk"}
	var avatar:=Vector2.ZERO

var checks:=0
var fails:=0
var outside:=false
var visitor:=Visitor.new()
var gym:=Park.new()
var f:=Farm.new()

func _initialize()->void:run.call_deferred()

func check(ok:bool,where:String)->void:
	checks+=1
	if not ok:
		fails+=1
		if fails<10:printerr("FAIL ",where)

func input_event(e:InputEvent)->void:
	if outside:gym.input_event(visitor,e)
	else:root.push_input(e,true)

func tap(k:int)->void:
	for b in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=b
		input_event(e)

func point(g,p:Vector2,b:=-1)->void:
	var e:InputEventMouse
	if b<0:e=InputEventMouseMotion.new()
	else:
		var btn:=InputEventMouseButton.new()
		btn.button_index=MOUSE_BUTTON_LEFT
		btn.pressed=bool(b)
		e=btn
	e.position=p if outside else g.get_global_transform_with_canvas()*p
	input_event(e)

func season()->void:
	f.start_farm()
	for d in 9:
		for id in range(6,14):
			for i in (2 if d==8 else 4):
				var rank:=f.sports.rank(id)
				var playing:=f.sports.eligible(id)
				if playing:rank=f.sports.QUALIFY[f.sports.row(id)[3]]
				f.sports.finish(id,f.day,rank,playing,true)
		if d!=8:f.sleep_until_morning()
	for id in range(6,14):check(f.sports.title(id)=="전국 대회 결승","qualify "+str(id))

func compete(g,id:int)->void:
	tap(KEY_L)
	check(g.league.menu,"open panel "+str(id))
	tap(KEY_2)
	check(g.league.level==1 and not g.league.cup,"free choice")
	tap(KEY_C)
	tap(KEY_ENTER)
	check(not g.league.menu and g.league.level==4 and g.league.cup,"confirm cup")
	if not outside:tap(KEY_ENTER)

func racket(g,id:int)->void:
	for i in 4200:
		if g.mode=="done":break
		if g.mode=="point":tap(KEY_ENTER)
		if g.receiving==0:
			var x:float=320+151*g._goal
			if id==6:point(g,Vector2(x,170 if g._runner[1]>0 else 270))
			else:
				point(g,Vector2(x,270),1)
				point(g,Vector2(x,270),0)
				tap(KEY_Z if g.rally%4==2 else KEY_X)
		g._process(1.0/30)
	print("racket ",id," ",g.score)
	check(g.points==3,"racket win "+str(id))

func club(g,id:int)->void:
	for k in 6:
		if g.mode=="done":break
		if id==8:
			for i in roundi(absf(g.lane_x)/6):tap(KEY_Z if g.lane_x>0 else KEY_X)
			tap(KEY_SPACE)
		else:
			tap(KEY_V)
			var tr:Transform2D=g.table_camera()
			var angle:float=g.bodies[0].angle_to_point(g.bodies[1])
			var flip:=1 if (f.day+g.points)%2 else -1
			var direction:=Vector2.from_angle(angle-atan2(16.0,150.0)*flip)
			var head:Vector2=g.bodies[0]+direction*200
			point(g,tr*head,1)
			point(g,tr*(head-direction*80))
			point(g,tr*(head-direction*80),0)
			check(g.rolling,"camera stroke")
		for tick in 150:
			if not g.rolling:break
			g._process(1.0/30)
	print("club ",id," ",g.points)
	check(g.points>=g.league.target,"club win "+str(id))

func board(g)->void:
	for n in 61:
		if g.mode=="done":break
		var best:=-500
		var pick:=Vector2i.ZERO
		for j in 121:
			var pos:=Vector2i(j%11,j/11)
			if g._at(pos)!=0:continue
			var val:int=g._value(pos,1)*11+g._value(pos,2)*9-absi(pos.x-5)-absi(pos.y-5)
			if val>best:
				best=val
				pick=pos
		if n==0:pick=Vector2i(4,0)
		point(g,g._pos(pick),1)
		point(g,g._pos(pick),0)
		g._process(0.53)
	print("omok ",g.result," ",g.mode," ",g.progress," ",g.last," ",g.waiting)
	check(g.mode=="done" and g.result=="내가 이겼어요!","board win")

func indoor(id:int)->void:
	var g= Court.new() if id<8 else Club.new() if id<10 else Omok.new()
	root.add_child(g)
	g.set_process(false)
	g.open_view(f,id,false)
	compete(g,id)
	if id<8:racket(g,id)
	elif id<10:club(g,id)
	else:board(g)
	check(g.mode=="done" and not g.league.receipt.is_empty(),"completion")
	tap(KEY_R)
	check(g.league.gear,"earned equipment "+str(id))
	g.close_view()
	g.free()

func park(id:int)->void:
	outside=true
	visitor._farm=f
	visitor.avatar=[Park.COURT.get_center(),Park.BARS,Park.STEPPER][id-11]
	gym.reset()
	check(gym.interact(visitor),"park enter")
	compete(gym,id)
	if id==13:
		var pressing:=false
		for k in 300:
			if gym.finished:break
			if (pressing and gym.cadence>=0.65) or (not pressing and gym.cadence<=0.41):
				pressing=not pressing
				var e:=InputEventKey.new()
				e.keycode=KEY_UP
				e.pressed=pressing
				input_event(e)
			gym.advance(visitor,1.0/20)
	else:
		for n in 3:
			if id==11:
				point(null,Park.START,1)
				point(null,Park.START+gym.assist(),0)
			else:
				for i in 4:tap(KEY_LEFT if (i+n)%2==0 else KEY_RIGHT)
			gym.advance(visitor,1.4)
	check(gym.finished and f.sports.golden(id),"park final "+str(id))
	tap(KEY_ESCAPE)
	outside=false

func run()->void:
	season()
	for id in range(6,11):indoor(id)
	for id in range(11,14):park(id)
	var loaded:=Farm.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"reopen after finals")
	for id in range(6,14):check(loaded.sports.golden(id),"gold after restore "+str(id))
	Art.clear_cache()
	print("SPORTS MATCHES ",checks," checks, ",fails," errors")
	quit(int(fails>0))
