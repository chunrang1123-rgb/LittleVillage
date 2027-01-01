extends "res://tests/shore_access_test.gd"
const Game=preload("res://scripts/game_state.gd")
var s
var log_

func aim_at(p:Vector2)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=cast.get_global_transform_with_canvas()*p
	root.push_input(motion,true)

func click_at(p:Vector2)->void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.position=cast.get_global_transform_with_canvas()*p
		event.pressed=down
		event.button_index=MOUSE_BUTTON_LEFT
		root.push_input(event,true)

func until_bite(index:int)->bool:
	click_at(s.where(index,.48))
	if cast.rig_id=="lure":
		for i in 16:cast._process(.05)
		tap(KEY_SPACE)
		for i in 11:cast._process(.05)
		tap(KEY_SPACE)
	for i in 75:
		if cast.stage!=cast.Stage.WAIT:break
		cast._process(.05)
	check(cast.stage==cast.Stage.BITE and s.target==index,"clicked moving fish %d got %d"%[index,s.target])
	return cast.stage==cast.Stage.BITE and s.target==index

func catch_one(index:int)->void:
	var target:Dictionary=s.roster[index].duplicate()
	var stock:int=farm.item_count(target.id)
	var before:int=log_.paid_casts
	if not until_bite(index):return
	check(cast._species==target.id and cast.length_mm==target.mm,"preview on hook")
	cast._press()
	for i in 360:
		if cast.stage!=cast.Stage.REEL:break
		if cast.dart>0:tap(KEY_LEFT if cast.side<0 else KEY_RIGHT)
		if cast.tension>.73 or (cast.rig_id=="pole" and cast._lift>.84):cast._release_input()
		elif cast.tension<.4:cast._press()
		cast._process(.05)
	check(cast.stage==cast.Stage.RESULT and cast.outcome==1,"land")
	check(log_.paid_casts==before,"defer until result")
	tap(KEY_ENTER)
	var kept:=int(not cast.Scale.release(target.id,target.mm))
	check(farm.item_count(target.id)==stock+kept and log_.records.get(target.id,0)>=target.mm,"actual species and length")
	check(log_.paid_casts==before+1 and s.visible and cast.stage==cast.Stage.READY,"settle once and reopen")

func run()->void:
	world=Main.instantiate()
	var prefix:="user://shoal_%d_"%OS.get_process_id()
	world.options_path=prefix+"options"
	world.manual_path=prefix+"manual"
	world.night_path=prefix+"night"
	root.add_child(world)
	world.music.stop()
	world.title_screen.hide()
	town=world.regions
	town.listen(false)
	cast=world.angling
	s=cast.school
	farm=world.state
	farm.start_farm()
	farm.guardians.choose("cheongryong",1)
	farm.companion.adopt("cat")
	farm.minute_of_day=445
	farm.coins=1200
	world._refresh_land()
	log_=farm.fishing.logbook
	check(town.open_region(farm,"reservoir"),"open")
	town.avatar=town.FISHING.reservoir
	tap(KEY_F5)
	tap(KEY_V)
	check(not s.visible and not cast.ticket,"free angling unaltered")
	tap(KEY_ESCAPE)
	var original:Dictionary=farm.snapshot()
	tap(KEY_F9)
	tap(KEY_V)
	check(s.visible and s.roster.size()==8 and not s.reachable(7),"optional view")
	tap(KEY_V)
	click_at(Vector2(462,23))
	check(s.visible,"toggle button")
	var before:Vector2=s.aim
	tap(KEY_RIGHT)
	check(s.aim.x>before.x and cast.rig_id=="pole","aim via keyboard")
	aim_at(Vector2(275,156))
	check(s.aim.distance_to(Vector2(275,156))<1,"mouse aim")
	tap(KEY_ESCAPE)
	check(farm.snapshot()==original and not town.suspended,"free preview")
	tap(KEY_F9)
	check(not s.visible,"new admission defaults to familiar view")
	tap(KEY_V)
	tap(KEY_TAB)
	catch_one(1)
	check(log_.tickets==1 and farm.coins==920 and farm.vitals.stamina==97,"paid once")
	cast._process(maxf(.01,log_.seconds-24.))
	check(s.reachable(7) and s.gold_call,"gold arrives")
	cast._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	cast._process(12)
	check(cast.paused and is_equal_approx(log_.seconds,24.),"pause clock")
	tap(KEY_SPACE)
	catch_one(7)
	check(not s.reachable(7) and not farm.fishing.gold_open(),"no double gold")
	tap(KEY_TAB)
	catch_one(0)
	check(farm.coins==920 and farm.fishing.remaining(1)==3,"ticket distinct from free tries")
	click_at(Vector2(44,54))
	tap(KEY_X)
	tap(KEY_ENTER)
	check(log_.paid_casts==4 and log_.kept==3,"recall charged once")
	cast._process(40)
	check(not cast.active and not town.suspended and log_.spot=="","expiry")
	tap(KEY_F9)
	tap(KEY_V)
	click_at(Vector2(599,55))
	for i in 36:cast._process(.05)
	check(cast.stage==cast.Stage.RESULT and cast.outcome==-1,"miss if aimed too far")
	tap(KEY_ENTER)
	cast._process(20.0)
	check(s.reachable(7),"next ticket")
	if until_bite(7):
		cast._process(38.0)
		tap(KEY_ENTER)
	check(not cast.active and log_.tickets==2 and log_.paid_casts==6 and farm.coins==640,"expire during gold bite")
	var clone:=Game.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and clone.fishing.logbook.snapshot()==log_.snapshot(),"restore")
	world.queue_free()
	await process_frame
	Art.clear_cache()
	print("SHOAL PLAY ",checks," checks, ",errors," failures")
	quit(int(errors>0))
