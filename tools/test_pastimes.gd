extends SceneTree
## Run via godot --headless --path . --script tools/test_pastimes.gd
## Independent day fixtures: compare a first-day beginner with a ten-year
## specialist. Use real venue event handlers, with rendering / audio disabled.
const Farm=preload("res://scripts/game_state.gd")
const Culture=preload("res://scripts/leisure.gd")
const Court=preload("res://scripts/court_games.gd")
const Club=preload("res://scripts/club_games.gd")
const Omok=preload("res://scripts/board_game.gd")
const Park=preload("res://scripts/park.gd")
const Challenge=preload("res://scripts/work_challenge.gd")
var checks:=0
var failed:=0
var venues:=0
var shifts:=0
var competitions:=0
var activities:=0
var gym:=Park.new()
var exercise
var work:=Challenge.new()
var bonus:=false
var scores:={}
var trials:={}
var pay:={}
class Visitor:
	var avatar:=Vector2.ZERO
	var _farm
	var id:="village"
	var transport:={"kind":"walk"}

func _initialize()->void:
	run.call_deferred()

func expect(ok:bool,label:String)->void:
	checks+=1
	if ok:return
	failed+=1
	if failed<=15:printerr("FAIL ",label)

func fixture(day:int)->Farm:
	var f:=Farm.new()
	f.start_farm()
	f.day=day
	f.minute_of_day=600
	f.vitals.stamina=53
	return f

func press(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	if exercise!=null:gym.input_event(exercise,e)
	else:root.push_input(e,true)

func tap(k:int)->void:
	press(k,true)
	press(k,false)

func step(room,seconds:float,hz:int)->void:
	while seconds>0.00001:
		var dt:=minf(seconds,1.0/hz)
		room._process(dt)
		seconds-=dt

func play(room,site:int,mistakes:bool,hz:int)->void:
	tap(KEY_ENTER)
	match site:
		0:
			if mistakes:tap(KEY_ENTER)
			tap(KEY_RIGHT)
			tap(KEY_ENTER)
			for j in 3:tap(KEY_1+j)
		1:
			step(room,3.8,hz)
			for n in room._pattern():
				if mistakes:tap(KEY_1+(n+1)%3)
				tap(KEY_1+n)
		2:
			if mistakes:tap(KEY_1)
			step(room,4.2,hz)
			tap(KEY_2)
			step(room,5.1,hz)
		3:
			var game=room.pastimes
			for n in 12:
				var miss:=mistakes and n%3==1
				step(room,game.beat(room,n)-room.elapsed+0.12,hz)
				var k:int=game.KEYS[(game.LANES[n]+int(miss))%3]
				press(k,true)
				if n%3==2:step(room,0.55,hz)
				press(k,false)
			step(room,0.8,hz)
			expect(room.points==(8 if mistakes else 12),"karaoke")
		4:
			for n in 10:
				step(room,Culture.TURN*n-room.elapsed+0.26,hz)
				var target:int=room.pastimes.hole(room,n)
				if mistakes and n%2==0:tap(KEY_1+(target+4)%9)
				tap(KEY_1+target)
			step(room,1,hz)
			expect(room.points==(5 if mistakes else 10),"arcade")
		5:
			tap(KEY_3 if mistakes else KEY_1)
			for j in 3:tap(KEY_ENTER)
		6,7:
			for frame in 100*hz:
				if room.mode=="done":break
				if room.mode=="point":tap(KEY_ENTER)
				if room.receiving==0:
					var diff:float=room._goal-float(room._runner[0])
					var miss:bool=mistakes and room.score[1]==0
					press(KEY_LEFT,not miss and diff< -0.085)
					press(KEY_RIGHT,not miss and diff>0.085)
					if site==6:tap(KEY_UP if room._runner[1]>0 else KEY_DOWN)
					else:tap(KEY_Z if room.rally==2 else KEY_X)
				room._process(1.0/hz)
			expect(room.score[0]==3 and room.score[1]==int(mistakes),"racket "+str(room.score))
		8,9:
			for j in 6:
				if room.mode=="done":break
				if site==9 and not mistakes:
					tap(KEY_RIGHT if room.bodies[1].y>room.bodies[0].y else KEY_LEFT)
				elif mistakes:
					for i in (12 if site==9 else 1):tap(KEY_RIGHT)
				if site==8 and not mistakes:
					for n in roundi(absf(room.lane_x)/6):tap(KEY_Z if room.lane_x>0 else KEY_X)
				tap(KEY_SPACE)
				step(room,5.2,hz)
			var maximum:=30 if site==8 else 5
			expect(room.points<maximum if mistakes else room.points==maximum,"precision "+str(room.points))
		10:
			for j in Omok.N*Omok.N:
				if room.mode=="done":break
				room.cursor=Vector2i(j%Omok.N,j/Omok.N)
				if mistakes:room.cursor=Vector2i(room.cursor.y,room.cursor.x)
				tap(KEY_ENTER)
				step(room,0.52,hz)
	if site in [3,4,6,7,8,9]:
		var k:="%d/%s"%[site,"slips" if mistakes else "aimed"]
		scores[k]=scores.get(k,0)+room.points
		trials[k]=trials.get(k,0)+1

func venue(f,site:int,mistakes:bool,hz:int)->void:
	var room=Culture.new() if site<=5 else Court.new() if site<=7 else Club.new() if site<=9 else Omok.new()
	root.add_child(room)
	room.open_view(f,site,false)
	room.set_process(false)
	var old:int=f.coins
	var minute:int=f.minute_of_day
	var energy:int=f.vitals.stamina
	var award:=6 if f.travel.leisure_day!=f.day else 0
	play(room,site,mistakes,hz)
	venues+=1
	var label:="venue %d, %d Hz, errors %s"%[site,hz,mistakes]
	expect(room.mode=="done",label+" completed")
	room._finish()
	expect(f.minute_of_day==minute+20 and f.coins==old,label+" settlement")
	expect(f.vitals.stamina==energy+award,label+" shared recovery")
	room.close_view()
	room.free()

func no_reward(day:int,site:int,idle:bool)->void:
	var f:=fixture(day)
	if not idle:f.vitals.stamina=f.vitals.max_stamina
	var room=Culture.new() if site<=5 else Court.new()
	root.add_child(room)
	room.open_view(f,site,false)
	if idle:
		tap(KEY_ENTER)
		step(room,13,30)
	else:play(room,site,false,30)
	expect(room.mode=="done" and f.minute_of_day==620,"finish with no award")
	expect(room.recovery==0 and f.travel.leisure_day!=day,"retain credit when idle or full "+str(site))
	if idle:
		tap(KEY_R)
		tap(KEY_ENTER)
		tap(KEY_A if site==3 else KEY_2)
		step(room,13,30)
		expect(room.mode=="done" and room.points==0 and room.recovery==6,"zero-score attempt counts")
		expect(f.travel.leisure_day==day and f.minute_of_day==640,"second game settles")
		venues+=1
	room.close_view()
	room.free()
	venues+=1

func jobs(day:int,site:int,miss:bool)->void:
	var f:=fixture(day)
	var jobs=f.jobs
	var field:String=jobs.SITES[site][1]
	if day>112:
		for prior in range(1,101):f.career.train(field,2,prior)
		f.vitals.apply_level(f.career.level())
	var xp:int=f.career.xp(field)
	var before:int=f.coins
	var energy:int=f.vitals.stamina
	for hour in range(6,22):
		f.minute_of_day=hour*60
		if jobs.offer(f,site).enabled:break
	var minute:int=f.minute_of_day
	expect(jobs.begin(f,site),"job open "+str(site))
	if not jobs.active():return
	for j in 3:
		var n:int=jobs.card().choices.find(jobs._case()[2])
		if miss:
			var answer:Dictionary=jobs.answer(f,(n+1)%3)
			expect(not answer.correct and f.coins==before and f.minute_of_day==minute,"no pay for mistake")
		var result:Dictionary=jobs.answer(f,n)
		expect(result.correct and result.done==(j==2),"shift stages")
	var wage:int=jobs.SITES[site][2]
	expect(f.coins==before+wage and f.minute_of_day==minute+60 and f.vitals.stamina==energy-4,"net wage")
	expect(not jobs.begin(f,site) and jobs.answer(f,0).wage==0,"cannot repeat")
	expect(f.career.xp(field)==mini(200,xp+1),"class cap")
	pay[day]=pay.get(day,0)+wage
	shifts+=1

func sports(day:int,which:int,miss:bool,hz:int)->void:
	var v:=Visitor.new()
	v._farm=fixture(day)
	v.avatar=[Park.ENTRY,Park.BARS,Park.STEPPER,Park.COURT.get_center()][which]
	exercise=v
	gym.reset()
	expect(gym.interact(v),"start exercise")
	match which:
		0:
			if miss:
				v.avatar=Park.TRACK[3]
				gym.advance(v,0.1)
			else:
				for dest in Park.TRACK:
					while v.avatar.distance_to(dest)>0.1:
						v.avatar=v.avatar.move_toward(dest,90.0/hz)
						gym.advance(v,1.0/hz)
		1:
			for j in 3:
				if miss:tap(KEY_RIGHT if j%2==0 else KEY_LEFT)
				for i in 4:tap(KEY_LEFT if (j+i)%2==0 else KEY_RIGHT)
				gym.advance(v,0.7)
		2:
			press(KEY_UP,true)
			for j in 12*hz:
				if gym.finished:break
				if not miss:
					if gym.cadence>0.63:press(KEY_UP,false)
					elif gym.cadence<0.44:press(KEY_UP,true)
				gym.advance(v,1.0/hz)
		3:
			for j in 3:
				var p:Vector2=Park.START
				for down in [true,false]:
					var e:=InputEventMouseButton.new()
					e.pressed=down
					e.position=p if down else p+(Vector2(68,-62) if miss else gym.assist())
					e.button_index=MOUSE_BUTTON_LEFT
					gym.input_event(v,e)
				gym.advance(v,1.45)
	var success:=not miss or which==1
	expect(v._farm.vitals.stamina==53+7*int(success),"exercise "+str(which))
	if success:
		gym._reward(v)
		expect(v._farm.vitals.stamina==60,"no duplicate recovery")
	exercise=null
	activities+=1

func chores(kind:String,errors:int,hz:int)->void:
	work.start_challenge(kind)
	bonus=false
	for i in work.round_count():
		var miss:=i<errors
		if kind=="crop":
			tap(KEY_1+posmod(work.prompt_number-1+int(miss),3))
		else:
			var zone:=work.target_band()
			var aim:=0.04 if miss else 0.5*(zone.x+zone.y)
			if kind=="animal":press(KEY_SPACE,true)
			step(work,aim/(work.HOLD_SPEED if kind=="animal" else work.MARKER_SPEED),hz)
			if kind=="animal":press(KEY_SPACE,false)
			else:tap(KEY_SPACE)
	expect(bonus==(errors<2) and not work._active,"work tolerance "+kind)
	competitions+=1

func run()->void:
	root.add_child(work)
	work.completed.connect(func(ok):bonus=ok)
	for day in [1,1009]:
		for site in 17:
			for miss in [true,false]:jobs(day,site,miss)
		for site in [3,4]:no_reward(day,site,true)
		for site in [5,6]:no_reward(day,site,false)
		var rested:=Visitor.new()
		rested._farm=fixture(day)
		rested._farm.vitals.stamina=rested._farm.vitals.max_stamina
		gym._reward(rested)
		expect(rested._farm.travel.sport_day!=day,"full park visit")
		for hz in [15,60]:
			for miss in [false,true]:
				for i in 11:venue(fixture(day),i,miss,hz)
				for i in 4:sports(day,i,miss,hz)
				for kind in ["crop","animal","forest"]:chores(kind,2 if miss else 1,hz)
		var shared:=fixture(day)
		for site in [5,6,8,10]:venue(shared,site,false,30)
	work.free()
	print("PASTIMES matches=",venues," jobs=",shifts," park=",activities," work=",competitions," checks=",checks," failed=",failed)
	for k in scores:scores[k]=float(scores[k])/trials[k]
	print("Mean points ",scores,". Wage totals per day fixture ",pay)
	quit(int(failed>0))
