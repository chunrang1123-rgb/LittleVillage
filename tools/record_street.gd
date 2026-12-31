extends SceneTree
## Run at --fixed-fps 15. This is an input replay of selected locations.
## Initial time, stamina and outdoor cut points are staged for the montage.
## No fabricated results: doorways, stairs, fares and games use normal controls.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const D=preload("res://scripts/district.gd")
var world
var area
var farm
var failures:=0
var checks:=0
func _initialize()->void:
	run.call_deferred()

func verify(value:bool,line:String)->void:
	checks+=1
	print("STREET ",Engine.get_process_frames()," ",line," ",value,"  ",area.avatar)
	if not value:
		failures+=1
		printerr("FAIL ",line)

func wait_frames(n:int)->void:
	for _i in n:await process_frame

func key(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)

func press(k:int,frames:=1)->void:
	key(k,true)
	await process_frame
	key(k,false)
	await wait_frames(frames-1)

func walk(k:int,n:int)->void:
	key(k,true)
	await wait_frames(n)
	key(k,false)

func arrive(p:Vector2,minute:int)->void:
	farm.minute_of_day=minute
	area.avatar=p
	area.pet_position=p-Vector2(23,-4)
	area.message=""
	area.facing=Vector2.DOWN
	area.queue_redraw()
	await wait_frames(14)

func door(site:int)->void:
	var target:=D.entrance(D.ARTS[site])
	await arrive(target+Vector2(78,4),844+site*16)
	await walk(KEY_LEFT,13)
	await wait_frames(9)
	await press(KEY_E,21)
	verify(area.lobby.visible and area.lobby.site==site,"입장 "+D.VENUES[site])

func launch(floor_:int,game:int)->void:
	for j in range(floor_-1):
		await press(KEY_R,2)
		for n in 53:
			if area.lobby.level==j+2:break
			await process_frame
		await wait_frames(16)
	verify(area.lobby.level==floor_ and area.lobby.activity==game,"층 이동 "+str(floor_))
	await press(KEY_T)
	for n in 75:
		if not area.lobby.visible:break
		await process_frame
	await wait_frames(18)
	verify(not area.lobby.visible and area.browsing(),"실내 체험 "+str(game))

func racket(site:int)->void:
	var game=area.courts
	verify(game.visible and game.site==site,"라켓 경기 시작")
	await press(KEY_ENTER)
	key(KEY_RIGHT,true)
	for n in 166:
		if n==34:key(KEY_RIGHT,false)
		if n==35:key(KEY_LEFT,true)
		if n==61:key(KEY_LEFT,false)
		if game.mode=="done":break
		if game.mode=="point":
			await wait_frames(8)
			if n>67:break
			await press(KEY_SPACE)
		elif game.mode=="play" and game.receiving==0 and game.progress>=0.91:
			await press(KEY_SPACE)
		else:await process_frame
	key(KEY_RIGHT,false)
	key(KEY_LEFT,false)
	await wait_frames(14)
	verify(game.mode in ["point","done"] or game.rally>0,"서브와 랠리")
	await press(KEY_ESCAPE,5)

func run()->void:
	world=Scene.instantiate()
	var base:="user://street_%d_"%OS.get_process_id()
	world.options_path=base+"options.cfg"
	world.manual_path=base+"manual.json"
	world.night_path=base+"dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,base+"belt.json")
	world.title_screen.hide()
	area=world.regions
	farm=world.state
	farm.guardians.choose("hyeonmu",1)
	farm.minute_of_day=610
	farm.vitals.stamina=68
	area.open_region(farm,"village")
	if DisplayServer.get_name()=="headless":
		area.listen(false)
		world.music.stop()
	await arrive(Vector2(185,176),610)
	await walk(KEY_RIGHT,38)
	await press(KEY_P,22)
	await press(KEY_1,6)
	verify(area.transport.kind=="bike","자전거")
	await walk(KEY_RIGHT,26)
	await press(KEY_X,4)
	await walk(KEY_DOWN,9)
	var before:int=farm.vitals.stamina
	var t:int=farm.minute_of_day
	key(KEY_B,true)
	verify(farm.minute_of_day==t+10 and farm.vitals.stamina==before+6,"즉시 게임 시간 10분 휴식")
	await process_frame
	key(KEY_B,false)
	await wait_frames(26)
	verify(area.pause_seat.sitting,"정류장 휴식")
	if failures:
		await finish()
		return
	await press(KEY_ESCAPE,3)
	await walk(KEY_RIGHT,16)
	await wait_frames(7)
	var coins:int=farm.coins
	await press(KEY_E,30)
	verify(farm.coins==coins-30 and area.drink_stop==0,"정류장 자판기")
	await walk(KEY_LEFT,16)
	await press(KEY_E,24)
	verify(area.transport.page=="bus","문화거리행 버스")
	await press(KEY_5,72)
	verify(area.avatar.distance_to(D.STOPS[4])<5,"버스 도착")
	await press(KEY_P,13)
	await press(KEY_6,23)
	await press(KEY_6,67)
	verify(area.avatar.distance_to(area.park.ENTRY)<2,"공원 택시")
	await walk(KEY_DOWN,26)
	await walk(KEY_RIGHT,21)
	await press(KEY_E,1)
	verify(area.park.playing and area.park.sport=="basket","공원 자유투")
	if failures:
		await finish()
		return
	for n in 3:
		for j in 60:
			if absf(area.park.marker()-area.park.target())<0.047:break
			await process_frame
		await press(KEY_SPACE,14)
	await wait_frames(23)
	verify(area.park.score>=2,"골인")
	await press(KEY_ENTER,8)
	await door(6)
	await launch(1,6)
	if failures:
		await finish()
		return
	await racket(6)
	await press(KEY_E,8)
	await launch(2,7)
	await racket(7)
	await press(KEY_E,7)
	await launch(3,8)
	verify(area.club.visible and area.club.site==8,"볼링장")
	if failures:
		await finish()
		return
	await press(KEY_ENTER,7)
	for n in 6:
		if area.club.mode=="done":break
		if area.club.lane_x!=0:
			var offset:float=area.club.lane_x
			for j in roundi(absf(offset)/6):await press(KEY_UP if offset>0 else KEY_DOWN,2)
		await press(KEY_SPACE,5)
		for j in 93:
			if not area.club.rolling:break
			await process_frame
		await wait_frames(12)
	await wait_frames(15)
	verify(area.club.mode=="done","볼링 3프레임 완주")
	await press(KEY_ESCAPE,5)
	await door(7)
	await launch(1,9)
	await press(KEY_ENTER,8)
	await press(KEY_UP,3)
	await press(KEY_UP,4)
	await press(KEY_SPACE,60)
	verify(area.club.visible and area.club.site==9,"당구")
	await press(KEY_ESCAPE,7)
	await press(KEY_E,5)
	await launch(2,10)
	await press(KEY_ENTER,6)
	for j in 5:
		if area.board.mode=="done":break
		for i in 4:
			if area.board._at(area.board.cursor)==0:break
			await press(KEY_UP,1)
		await press(KEY_SPACE,11)
		if j!=4:await press(KEY_RIGHT,2)
	verify(area.board.visible and area.board.progress>=7,"오목")
	await wait_frames(12)
	await press(KEY_ESCAPE,5)
	await door(0)
	await launch(1,0)
	await press(KEY_ENTER,14)
	for k in [KEY_1,KEY_3,KEY_2]:await press(k,17)
	verify(area.leisure.mode=="done","달항아리")
	await press(KEY_ESCAPE,3)
	await arrive(Vector2(3100,406),1175)
	await walk(KEY_LEFT,4)
	await press(KEY_E,18)
	await press(KEY_Q,35)
	verify(area.lobby.visible and area.lobby.level<1,"지하 합주실")
	await press(KEY_ESCAPE,9)
	await press(KEY_F,19)
	await press(KEY_ENTER)
	for i in 12:
		for j in 22:
			if area.leisure.elapsed>=area.leisure.FIRST+i*area.leisure.INTERVAL-0.03:break
			await process_frame
		await press(KEY_SPACE,1)
	await wait_frames(26)
	verify(area.leisure.mode=="done","노래방 완곡")
	await press(KEY_ESCAPE,5)
	await arrive(Vector2(1320,119),1185)
	await walk(KEY_RIGHT,69)
	await wait_frames(17)
	await finish()

func finish()->void:
	print("STREET REPLAY ",checks," checks, ",failures," failures, ",Engine.get_process_frames()," frames")
	world.queue_free()
	await process_frame
	area=null
	world=null
	farm=null
	Art.clear_cache()
	quit(int(failures>0))
