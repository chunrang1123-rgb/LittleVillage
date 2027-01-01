extends "res://tools/record_year.gd"
## Run at 24 frames per second. Place the demo farmer at the reservoir.
## After arrival only regular mouse and keyboard input controls the ticket.
var cast
var lake
var journal

func hover(p:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.position=cast.get_global_transform_with_canvas()*p
	root.push_input(e,true)

func focus_on(i:int,frames:int)->void:
	var start:Vector2=lake.aim
	for j in frames:
		if not cast.active:return
		var p:Vector2=lake.where(i,.43)
		hover(start.lerp(p,smoothstep(0.0,1.0,(j+1.0)/frames)))
		await wait_frames(1)

func play_catch(i:int)->void:
	if not cast.active:return
	await focus_on(i,27)
	var expected:Dictionary=lake.roster[i].duplicate()
	verify(lake.reachable(i),"조준 "+str(i))
	await press(KEY_SPACE,1)
	if cast.rig_id=="lure":
		await wait_frames(19)
		await press(KEY_SPACE,15)
		await press(KEY_SPACE,1)
	for j in 120:
		if cast.stage!=cast.Stage.WAIT:break
		await wait_frames(1)
	verify(cast.stage==cast.Stage.BITE and lake.target==i,"입질   "+str(cast._species))
	if cast.stage!=cast.Stage.BITE:return
	await wait_frames(11)
	var hold:=true
	key(KEY_SPACE,true)
	for j in 360:
		if cast.stage!=cast.Stage.REEL:break
		var next:=hold
		if cast.tension>.8 or (cast.rig_id=="pole" and cast._lift>.85):next=false
		elif cast.tension<.35:next=true
		if next!=hold:
			key(KEY_SPACE,next)
			hold=next
		if cast.dart>0 and cast.dart<.57:
			await press(KEY_RIGHT if cast.side==1 else KEY_LEFT)
		else:await wait_frames(1)
	if hold:key(KEY_SPACE,false)
	verify(cast.outcome==1 and cast._species==expected.id and cast.length_mm==expected.mm,"낚아 올림  "+str(expected))
	await wait_frames(38)

func run()->void:
	seed(4100)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	area.open_region(farm,"reservoir")
	place(area.FISHING.reservoir)
	cast=world.angling
	lake=cast.school
	journal=farm.fishing.logbook
	var cash:int=farm.coins
	await wait_frames(34)
	await press(KEY_F9,40)
	verify(cast.active and cast.site_id=="fishery","산울 낚시터")
	await press(KEY_V,42)
	await press(KEY_TAB,21)
	verify(lake.visible and cast.rig_id=="float","어군 조준")
	await play_catch(0)
	if failures:
		await finish()
		return
	while journal.seconds>25.6:await wait_frames(1)
	await play_catch(7)
	if cast.active and not failures:
		await press(KEY_TAB,5)
		await play_catch(2)
	if cast.active and not failures and journal.seconds>6.5:
		await press(KEY_TAB,6)
		await play_catch(1)
	for i in 300:
		if not cast.active:break
		await wait_frames(1)
	verify(journal.paid_casts>=3 and journal.tickets==1 and farm.coins==cash-280,"한 장 정산 "+str(journal.kept)+"  "+str(journal.records))
	verify(not cast.active and not area.suspended and farm.fishing.remaining(farm.day)==3,"무료 횟수 유지")
	await wait_frames(39)
	await press(KEY_F8,48)
	await press(KEY_F8,10)
	var loaded=Farm.new()
	verify(loaded.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and loaded.fishing.logbook.snapshot()==journal.snapshot(),"수첩 복원")
	await finish()
