extends SceneTree
## godot --fixed-fps 15 --script res://tools/record_workday.gd --write-movie workday.avi
## Six visits over three days. Only the initial companion and each street arrival
## (place and time) are staged. The usual sleep routine advances the dates.
## All walking, entry, questions, retries, wages and departures use game input.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const FPS:=15
const ROUTE:=[
	# day, minute, site, distance along the street, answers as printed on screen
	[1,678,4,92,["쪽빛 꽃무늬 목도리","장날 등굣길","접힌 귀와 초록 방울"]],
	[1,840,1,-74,[]],
	[2,600,0,72,[]],
	[2,688,3,-94,["숲에선 불씨 조심","빨간 깃발","세 벌"]],
	[3,755,2,-80,[]],
	[3,1133,5,80,["동쪽 접수대","큰 글씨 안내판","열어서 잡아 드리기"]]
]
var world
var area
var farm
var room
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,description:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("WORKDAY ",Engine.get_process_frames()," ",description," at ",area.avatar," / ",room.mode)
	return ok

func mark(label:String)->void:
	print("WORKDAY ",Engine.get_process_frames()," D",farm.day," ",label)

func frames(n:int)->void:
	for tick in n:
		await process_frame

func key(code:int,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=pressed
	root.push_input(event,true)

func press(code:int,n:int)->void:
	key(code,true)
	await process_frame
	key(code,false)
	await frames(n-1)

func stride(code:int,n:int)->void:
	key(code,true)
	await frames(n)
	key(code,false)

func walk(code:int,goal:Vector2)->void:
	key(code,true)
	for tick in FPS*2:
		await process_frame
		if area.avatar.distance_to(goal)<4.1: break
	key(code,false)
	check(area.avatar.distance_to(goal)<4.1,"street walk to "+str(goal))

func look_around(i:int)->void:
	var door:Vector2=room.foot
	if i==3:
		await stride(KEY_A,10)
		check(door.x-room.foot.x>70,"walk across the fire station")
		await press(KEY_V,14)
		await stride(KEY_D,10)
		await frames(4)
		check(door.distance_to(room.foot)<15,"return to the entrance")
	else:
		# The guest can move between visits. Follow the current speech bubble.
		await press(KEY_V,7)
		mark("경찰서 민원인" if i==4 else "병원 대기실")
		var click:=InputEventMouseButton.new()
		click.button_index=MOUSE_BUTTON_LEFT
		click.position=room.get_global_transform_with_canvas()*(room._plan.guest-Vector2(0,62))
		for down in [true,false]:
			click.pressed=down
			root.push_input(click,true)
		for tick in FPS*6:
			await process_frame
			if room.mode=="chat":break
		check(room.foot.distance_to(room._plan.guest)<77,"reached the guest")
		await frames(48)
		check(room.mode=="chat","talk in side room")
		await press(KEY_ENTER,9)
	check(room.labels and room.mode=="walk","floor plan visible")

func arrive(i:int,offset:int)->void:
	# Select a walkable stretch of pavement at the current lot boundary.
	var door:=District.entrance(District.public_foot(i))
	var delta:=Vector2.DOWN
	for side in [Vector2.DOWN,Vector2(signi(offset),0),Vector2(-signi(offset),0)]:
		var clear:=true
		for d in range(0,71,2):
			if area.blocked(door+side*d):
				clear=false
				break
		if clear:
			delta=side
			break
	area.avatar=door+delta*70
	area.facing= -delta
	area.pet_position=area.avatar-25*area.facing
	area.message=""
	area.queue_redraw()
	if not check(not area.blocked(area.avatar),"clear street"): return
	mark(District.OFFICES[i]+" 앞")
	if i==4:
		await frames(12)
		for n in 4: await press(KEY_EQUAL,3)
	else:
		await frames(6)
	await walk(KEY_W if delta.y>0 else KEY_A if delta.x>0 else KEY_D,door+delta*10)
	await frames(10)
	if i==1:
		var count:int=farm.item_count("rice_ball")
		mark("수빈에게 소포 받기")
		await press(KEY_T,37)
		check(farm.item_count("rice_ball")==count+1,"mother's parcel")
	else:
		await frames(18 if i in [3,4] else 10)
	if not check(area._job_site()==i,"entrance "+District.OFFICES[i]): return
	await press(KEY_F,10)
	if not check(room.visible and room.mode=="walk","entered "+District.OFFICES[i]): return
	if i>=3: await look_around(i)
	await press(KEY_E,1)
	for tick in FPS*4:
		if room.mode=="offer": break
		await process_frame
	if not check(room.mode=="offer","reached the counter"): return
	check(room.foot.distance_to(room._plan.service_point())<15,"walked to reception")
	mark(farm.jobs.offer(farm,i).title)
	await frames(31)

func work(i:int,answers:Array)->void:
	var offer:Dictionary=farm.jobs.offer(farm,i)
	var coins:int=farm.coins
	var minute:int=farm.minute_of_day
	if not check(offer.enabled,"available shift"): return
	await press(KEY_ENTER,1)
	if not check(farm.jobs.site==i,"started correct shift"): return
	for k in answers.size():
		var card:Dictionary=farm.jobs.card()
		if not check(room.mode=="card" and card.get("round",0)==k+1,"round "+str(k+1)): return
		mark(card.speaker+" · "+card.prompt)
		var pick:int=card.choices.find(answers[k])
		if not check(pick>=0,"offered choice "+answers[k]): return
		await frames(49 if i==4 else 45)
		if i==4 and k==0:
			# A striped scarf instead of flowers. Listen to the clue and try again.
			var wrong:int=card.choices.find("쪽빛 줄무늬 목도리")
			if not check(wrong>=0 and wrong!=pick,"striped scarf"): return
			await press(KEY_1+wrong,29)
			if not check(room.mode=="result" and farm.jobs.card()==card,"free clue"): return
			await press(KEY_ENTER,23)
			if not check(room.mode=="card" and farm.jobs.card()==card,"same resident"): return
		var last:=k==answers.size()-1
		await press(KEY_1+pick,45 if last else 32)
		if not check(room.mode==("finished" if last else "result"),"reply to "+card.speaker): return
		if not last: await press(KEY_ENTER,1)
	check(not farm.jobs.active() and farm.coins==coins+offer.wage,"one payment")
	check(farm.minute_of_day==minute+offer.minutes,"one hour worked")
	check(farm.jobs.offer(farm,i).visits==1,"one completed visit")
	mark("근무 마침 · "+str(offer.wage)+"원")

func run()->void:
	world=Scene.instantiate()
	var base:="user://record_workday_%d_"%OS.get_process_id()
	world.options_path=base+"options.cfg"
	world.manual_path=base+"manual.json"
	world.night_path=base+"dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,base+"belt.json")
	world.title_screen.hide()
	farm=world.state
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	area=world.regions
	area.open_region(farm,"village")
	if DisplayServer.get_name()=="headless":
		area.listen(false)
		world.music.stop()
	room=area.workplace
	for row in ROUTE:
		if farm.day<row[0]: farm.sleep_until_morning()
		if not check(farm.day==row[0],"day "+str(row[0])): break
		farm.minute_of_day=row[1]
		var i:int=row[2]
		await arrive(i,row[3])
		if failures>0: break
		if not row[4].is_empty():
			await work(i,row[4])
		else:
			check(not farm.jobs.active() and farm.jobs.offer(farm,i).enabled,"browse without working")
		if failures>0: break
		await press(KEY_ESCAPE,9)
		if not check(not room.visible and area.visible and not area.suspended,"back outside"): break
	if failures==0:
		await stride(KEY_S,8)
		await frames(19)
	print("WORKDAY REPLAY ",checks," checks, ",failures," failures, ",Engine.get_process_frames()," frames")
	world.queue_free()
	await process_frame
	room=null
	farm=null
	area=null
	world=null
	Art.clear_cache()
	quit(int(failures>0))
