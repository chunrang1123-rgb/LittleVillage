extends "res://tests/shore_access_test.gd"
const Size=preload("res://scripts/fish_lengths.gd")
const Game=preload("res://scripts/game_state.gd")

func measure()->void:
	for id in Size.SCALE:
		var spec:Array=Size.SCALE[id]
		if spec[3]>0:
			check(Size.release(id,spec[3]) and not Size.release(id,spec[3]+1),"inclusive boundary "+id)
		var various:={}
		for d in range(1,113):
			var base:int=Size.measure(id,d,0)
			var boost:int=Size.measure(id,d,0,3,true,true)
			check(spec[0]<=base and base<=boost and boost<=spec[2],"graded size "+id)
			various[base]=true
		check(various.size()>40,"size range "+id)

func hook()->void:
	tap(KEY_SPACE)
	for i in 100:
		if cast.stage!=cast.Stage.WAIT:break
		cast._process(.05)
	check(cast.stage==cast.Stage.BITE,"bite")
	cast._press()
	var countered:=false
	for i in 350:
		if cast.stage!=cast.Stage.REEL:break
		if cast.dart>0:
			tap(KEY_LEFT if cast.side<0 else KEY_RIGHT)
			countered=countered or cast.counter>0
		if cast.tension>.75:cast._release_input()
		elif cast.tension<.39:cast._press()
		cast._process(.05)
	check(cast.outcome==1 and countered,"land and brace")
	tap(KEY_ENTER)

func run()->void:
	measure()
	world=Main.instantiate()
	var prefix:="user://timeout_%d_"%OS.get_process_id()
	world.options_path=prefix+"prefs.cfg"
	world.manual_path=prefix+"manual.json"
	world.night_path=prefix+"night.json"
	root.add_child(world)
	world.title_screen.hide()
	world.music.stop()
	town=world.regions
	town.listen(false)
	cast=world.angling
	farm=world.state
	farm.start_farm()
	farm.guardians.choose("hyeonmu",1)
	farm.companion.adopt("cat")
	farm.coins=1800
	farm.minute_of_day=436
	world._refresh_land()
	var book=farm.fishing.logbook
	check(town.open_region(farm,"reservoir"),"lake")
	town.avatar=town.FISHING.reservoir
	tap(KEY_F9)
	tap(KEY_RIGHT)
	check(cast.rig_id=="float","choose rig")
	hook()
	check(book.paid_casts==1 and book.seconds>0 and book.seconds<36 and cast.active and cast.stage==0,"repeat")
	hook()
	check(book.paid_casts==2 and book.tickets==1 and farm.coins==1520 and cast.rig_id=="float","one payment")
	cast._process(37.0)
	check(not cast.active and not town.suspended and book.spot=="" and farm.fishing.remaining(1)==3,"expiry")
	tap(KEY_F9)
	tap(KEY_SPACE)
	cast._process(37.0)
	check(cast.stage==cast.Stage.RESULT and cast.outcome==-1,"timeout mid-cast")
	tap(KEY_ENTER)
	check(not cast.active and book.paid_casts==3 and book.tickets==2 and farm.coins==1240,"timeout settled once")
	town.close_region()
	var saved:Dictionary=JSON.parse_string(JSON.stringify(farm.snapshot()))
	var copy:=Game.new()
	check(copy.restore(saved) and copy.fishing.logbook.snapshot()==book.snapshot(),"paid-only save")
	var original:Dictionary=copy.snapshot()
	saved.fishing.lengths.records["fish_carp"]=19000
	check(not copy.restore(saved) and original==copy.snapshot(),"invalid length rejected atomically")
	for i in 4:farm.sleep_until_morning()
	farm.minute_of_day=436
	town.open_region(farm,"coast")
	town.avatar=town.FISHING.coast
	tap(KEY_F5)
	check(cast._species=="fish_mackerel" and cast.length_mm==201,"short mackerel")
	var released:int=book.freed
	hook()
	check(book.freed==released+1 and farm.item_count("fish_mackerel")==0 and book.records.get("fish_mackerel")==201,"log and release")
	check(copy.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and copy.fishing.logbook.snapshot()==book.snapshot(),"released catch saves")
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("TIMED FISHING ",checks," checks, ",errors," failures")
	quit(int(errors>0))
