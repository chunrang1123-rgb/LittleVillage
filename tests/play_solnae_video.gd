extends SceneTree
## Godot QA reel at 20 fps. A fresh in-memory game, no access to save files.
## --farm after the -- separator selects the crop reel. The farm ledger uses
## actual planting, dawn, jobs, price changes, sales and investment. Restore
## snapshots for each filmed milestone. The location, hour and resources
## of the other outdoor walks are staged for seasonal and interaction QA.
## Interaction and movement always pass through the region input handlers.
const Game=preload("res://scripts/game_state.gd")
const Area=preload("res://scripts/region_map.gd")
const FPS:=20.0
var a
var f
var frame:=0
var failures:=0
var sound:AudioStreamPlayer
func _initialize():run.call_deferred()
func mark(s):
	print("AT ",snappedf(frame/FPS,.05)," ",s,"   ",a.avatar," ",a.hint()," : ",a.message)
func check(ok:bool,s:String):
	if not ok:
		print("FAIL ",s)
		failures+=1
func wait_s(n:float):
	for j in roundi(FPS*n):
		if a.visible and not a.suspended and a.chat.turn==0:f.tick(1/FPS)
		frame+=1
		await process_frame
func key(k,down):
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)
func tap(k):
	key(k,true)
	key(k,false)
func take(id:String,day:int,time:int,x:int,y:int,lens:float):
	a.close_region()
	f.day=day
	f.minute_of_day=time
	f.vitals.stamina=29
	f.vitals.health=17
	f.vitals.mana=11
	f.coins=600
	a.open_region(f,id)
	a.listen(true)
	a.avatar=Vector2(x,y)
	a.pet_position=a.avatar+Vector2(-25,10)
	a.message=""
	a.lens=lens
	a.queue_redraw()
	mark("CUT "+id)
	check(not a.blocked(a.avatar),"start")
	await wait_s(.7)
func walk(x:int,y:int):
	var goal:=Vector2(x,y)
	var last:=Vector2.ZERO
	var idle:=0
	for j in 320:
		var v:Vector2=goal-a.avatar
		if v.length()<4:break
		var d:=Vector2(signf(v.x) if absf(v.x)>2.5 else 0.,signf(v.y) if absf(v.y)>2.5 else 0.)
		if d!=last:
			for k in [KEY_A,KEY_D,KEY_W,KEY_S]:key(k,false)
			if d.x:key(KEY_D if d.x>0 else KEY_A,true)
			if d.y:key(KEY_S if d.y>0 else KEY_W,true)
			last=d
		var old:Vector2=a.avatar
		await wait_s(.05)
		idle=idle+1 if old.distance_to(a.avatar)<.1 else 0
		if idle>8:break
	for k in [KEY_A,KEY_D,KEY_W,KEY_S]:key(k,false)
	check(a.avatar.distance_to(goal)<6,"walk "+str(goal)+" got "+str(a.avatar))
func stop(t:=2.35):
	await wait_s(.42)
	tap(KEY_E)
	mark("E")
	await wait_s(t)
func meal(i:int):
	await stop(1.25)
	check(a.street_room.visible,"open "+str(i))
	tap(KEY_T)
	await wait_s(1.55)
	tap(KEY_E)
	await wait_s(1.75)
	tap(KEY_E)
	await wait_s(1.65)
	tap(KEY_E)
	mark(a.street_room.result)
	check(a.street_room.phase==2,"paid")
	await wait_s(1.55)
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	await wait_s(.55)
func run():
	if "--arrival" in OS.get_cmdline_user_args():
		await arrival()
		return
	if "--farm" in OS.get_cmdline_user_args():
		await film_enterprise()
		return
	await film_streets()

func film_streets():
	f=Game.new()
	f.start_farm()
	f.companion.adopt("dog")
	a=Area.new()
	root.add_child(a)
	sound=AudioStreamPlayer.new()
	sound.volume_db=-16
	sound.stream=load("res://assets/audio/countryside_morning.ogg")
	root.add_child(sound)
	# Fast headless input checks have no soundtrack sink.
	if DisplayServer.get_name()!="headless":
		sound.finished.connect(sound.play)
		sound.play()
	await take("village",1,983,1035,718,1.12)
	await walk(1227,713)
	await walk(1365,696)
	await meal(2)
	await walk(1591,715)
	await take("village",1,998,2490,1230,1.06)
	await walk(2080,1233)
	await walk(2074,1418)
	var friend
	for p in a.residents():
		if p.id=="lane_10":friend=p
	if friend!=null:
		for j in 90:
			for p in a.residents():
				if p.id=="lane_10":friend=p
			if a.avatar.distance_to(friend.pos)<20:break
			var k:int=KEY_D if friend.pos.x>a.avatar.x else KEY_A
			key(k,true)
			await wait_s(.05)
			key(k,false)
		tap(KEY_T)
		mark("소리 "+a.chat.name_tag)
		await wait_s(2.75)
		if a.chat.name_tag!="":
			tap(KEY_1)
			await wait_s(1.45)
			tap(KEY_ENTER)
			await wait_s(2.7)
			tap(KEY_ENTER)
	await walk(2210,1401)
	await stop(1.1)
	tap(KEY_E)
	await wait_s(2.15)
	tap(KEY_E)
	await wait_s(1.3)
	for k in [KEY_1,KEY_3,KEY_2,KEY_4,KEY_5]:
		tap(k)
		await wait_s(.56)
	check(a.street_room.phase==2,"piano")
	await wait_s(1.6)
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	await take("village",2,1156,1704,718,1.02)
	await walk(1486,706)
	await walk(1168,722)
	await take("backmountain",1,522,317,269,.95)
	await walk(318,190)
	await walk(175,180)
	await stop(2.25)
	await walk(99,180)
	await stop()
	await walk(109,208)
	await stop()
	await take("backmountain",58,1035,363,528,.93)
	await walk(404,584)
	await walk(405,648)
	await walk(320,635)
	await stop(3.0)
	await walk(482,647)
	await stop()
	await take("backmountain",85,812,1269,697,.97)
	await walk(1316,743)
	await walk(1309,801)
	await walk(1254,830)
	await walk(1230,825)
	await stop()
	await take("range",58,640,320,275,1.0)
	await walk(324,174)
	await walk(139,166)
	await stop()
	await walk(324,174)
	await walk(324,101)
	await stop()
	await take("range",58,738,1467,336,.91)
	await walk(1562,336)
	await walk(1612,275)
	await walk(1580,177)
	await walk(1599,145)
	await stop(3.25)
	await take("creek",29,832,320,139,1.0)
	await walk(525,137)
	await stop(1.6)
	await stop(2.15)
	await walk(320,139)
	await walk(182,119)
	await stop(1.35)
	await stop(1.75)
	await walk(320,145)
	await walk(320,283)
	await walk(166,282)
	await stop(2.65)
	await take("creek",85,802,204,135,1.0)
	await walk(319,157)
	await walk(319,257)
	await wait_s(1.7)
	print("END ",frame/FPS," s  failures=",failures)
	if sound.finished.is_connected(sound.play):sound.finished.disconnect(sound.play)
	sound.stop()
	sound.stream=null
	sound.queue_free()
	a.listen(false)
	a.close_region()
	a.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

var saves:={}
func catalog():
	seed(24)
	var g=Game.new()
	g.start_farm()
	g.companion.adopt("dog")
	var t=g.enterprise
	var route:=[]
	for year in range(1,13):
		for day in 112:
			if g.day==1:
				g.fields.fill(g)
				g.perform_action(0)
				g.perform_action(0)
			if g.day==4:g.perform_action(0)
			if g.day==113:g.pathways.choose(g,"farm")
			if (year==1 and day%7<5) or (year in [2,3] and day%7<2):
				g.coop.act(g,0)
				g.coop.act(g,1)
			if g.day==24:saves["first"]=g.snapshot()
			if t.ready(g):
				if t.cycles==0:saves["sale"]=g.snapshot()
				if year==12 and not saves.has("last"):saves["last"]=g.snapshot()
				t.act(g,"",true)
			if t.crop=="":
				var plan=t.info(g)
				if plan.upgrade_reason=="" and g.coins>=plan.next_price+t.SIZE[t.tier+1]*(280 if t.tier==0 else 400):
					saves[t.tier+1]=g.snapshot()
					t.upgrade(g)
					route.append(g.day)
			if not t.empty():
				if t.crop=="":
					var id:String="tomato" if "tomato" in t.choices(g) else "carrot"
					if t.info(g,id).cost>g.coins:id="carrot"
					t.act(g,id)
				elif t.info(g).reason=="":t.act(g)

			g.sleep_until_morning()
	print("DAYS ",route," Y12 ",g.coins," cuts ",t.cycles)
func show_stage(idx):
	a.close_region()
	f=Game.new()
	if not f.restore(saves[idx]):
		push_error("Could not load test snapshot "+str(idx))
		quit(1)
		return
	a.open_region(f,"westfield")
	a.listen(true)
	a.avatar=Vector2(459,160)
	a.pet_position=Vector2(434,172)
	a.message=""
	a.lens=.98
	a.queue_redraw()
	mark("CUT "+str(idx)+" DAY "+str(f.day)+" yr "+str(1+(f.day-1)/112))
	await wait_s(.22)
	tap(KEY_E)
	check(a.enterprise_view.visible,"farm open")
	await wait_s(1.5)
func upgrade(i):
	await show_stage(i)
	tap(KEY_U)
	await wait_s(1.4 if i in [1,2,6] else 1.05)
	tap(KEY_ENTER)
	check(f.enterprise.tier==i,"upgrade "+str(i))
	mark(a.enterprise_view._notice)
	await wait_s(1.8)
func film_enterprise():
	catalog()
	f=Game.new()
	f.start_farm()
	f.companion.adopt("dog")
	a=Area.new()
	root.add_child(a)
	sound=AudioStreamPlayer.new()
	sound.volume_db=-13
	sound.stream=load("res://assets/audio/porch_day.ogg")
	root.add_child(sound)
	# Fast headless input checks have no soundtrack sink.
	if DisplayServer.get_name()!="headless":
		sound.finished.connect(sound.play)
		sound.play()
	await take("village",1,531,85,180,.89)
	await walk(363,180)
	await walk(363,233)
	await walk(338,233)
	await walk(338,373)
	await wait_s(1.55)
	await take("village",29,753,338,373,.9)
	await walk(618,373)
	await wait_s(1.3)
	await take("westfield",58,633,564,181,.91)
	await walk(314,180)
	await walk(314,295)
	await wait_s(.9)
	await upgrade(1)
	for j in 9:
		if a.enterprise_view._pick=="carrot":break
		tap(KEY_RIGHT)
		await wait_s(.56)
	tap(KEY_SPACE)
	await wait_s(1.5)
	tap(KEY_ENTER)
	mark("sow")
	await handle_task(a.enterprise_view._task,"sow")
	check(f.enterprise.crop=="carrot" and f.enterprise.touch==32,"plant")
	await wait_s(1.05)
	# Same crop from planting through sale. Sleep between visits.
	for night in 8:
		if a.enterprise_view.visible:tap(KEY_ESCAPE)
		f.sleep_until_morning()
		if f.enterprise.ready(f):break
		if f.enterprise.info(f).reason!="":
			continue
		tap(KEY_E)
		await wait_s(.95)
		tap(KEY_SPACE)
		mark("water")
		await handle_task(a.enterprise_view._task,"water")
		await wait_s(1.25)
	tap(KEY_F10)
	check(a.enterprise_view.visible and a.enterprise_view._row.ready,"open ready crop")
	await wait_s(1.25)
	tap(KEY_F)
	await wait_s(1.55)
	tap(KEY_ENTER)
	mark("pick")
	await handle_task(a.enterprise_view._task,"harvest")
	mark(a.enterprise_view._notice)
	check(f.enterprise.cycles==1 and "특품" in a.enterprise_view._notice,"first quality sale")
	await wait_s(2.1)
	for i in [2,4,6]:
		await upgrade(i)
		tap(KEY_ESCAPE)
		await wait_s(1.1)
		await walk(364,168)
	await wait_s(.85)
	print("END ",frame/FPS," s  failures=",failures)
	if sound.finished.is_connected(sound.play):sound.finished.disconnect(sound.play)
	sound.stop()
	sound.stream=null
	sound.queue_free()
	a.listen(false)
	a.close_region()
	a.queue_free()
	await process_frame
	await process_frame
	quit(int(failures>0))

func handle_task(task,mode:String):
	check(task.visible and task.hands.mode==mode,"task "+mode)
	if mode=="sow":
		await wait_s(.70)
		for j in 4:
			tap(KEY_SPACE)
			await wait_s(.9)
	elif mode=="water":
		for j in 3:
			await wait_s(.55)
			key(KEY_SPACE,true)
			await wait_s(.70)
			key(KEY_SPACE,false)
		await wait_s(.85)
	elif mode=="harvest":
		for j in 4:
			await wait_s(.82)
			tap([KEY_LEFT,KEY_UP,KEY_RIGHT,KEY_DOWN][task.hands.target()])
		await wait_s(.85)

func pause_here(s:float):
	for j in roundi(FPS*s):
		frame+=1
		await process_frame

func arrival():
	# Isolated from the player's save slots. Start at the real title.
	var w=load("res://scenes/main.tscn").instantiate()
	w.options_path="user://shoot54.cfg"
	w.night_path="user://shoot54_night.json"
	w.manual_path="user://shoot54_manual.json"
	root.add_child(w)
	w._present_title()
	await pause_here(1.4)
	tap(KEY_ENTER)
	await pause_here(22.6)
	check(w.guardians_view.visible,"adoption")
	tap(KEY_ENTER)
	await pause_here(2.8)
	check(w.state.frontier and w.state.companion.kind=="dog","arrival")
	tap(KEY_HOME)
	print("AT ",frame/FPS," notice")
	await pause_here(4.8)
	check(w.bills_view.visible,"ledger")
	tap(KEY_HOME)
	# The same farm on its first payday. Simulate a regular work week.
	for i in 28:
		if i%7<5:
			w.state.coop.act(w.state,0)
			w.state.coop.act(w.state,1)
		w.state.sleep_until_morning()
	w._update_hud()
	tap(KEY_HOME)
	tap(KEY_LEFT)
	check(w.bills_view.index==1 and w.state.bills.total_paid==800,"receipt")
	await pause_here(3.7)
	tap(KEY_HOME)
	w.queue_free()
	await process_frame
	print("END ",frame/FPS," s  failures=",failures)
	quit(int(failures>0))
