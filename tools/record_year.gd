extends SceneTree
## --fixed-fps 15. One continuous game state for 112 days plus the next morning.
## Only the clock and travel cuts are staged. The
## recorder does not write crop states, scores, balances or inventories.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const Farm=preload("res://scripts/game_state.gd")
const Chapter=preload("res://tools/year_chapter.gd")
var sport:=preload("res://tools/year_sport.gd").new()
var fish:=preload("res://tools/year_fishing.gd").new()
var trip=preload("res://tools/year_outing.gd").new()
var chores:=preload("res://tools/year_farm.gd").new()
var culture:=preload("res://tools/year_leisure.gd").new()
var world
var area
var farm
var failures:=0
var checks:=0
var sleeps:=0

func _initialize()->void:
	run.call_deferred()

func verify(value:bool,line:String)->void:
	checks+=1
	print("YEAR ",Engine.get_process_frames(),"  ",farm.day,"  ",line,"  ",value)
	if not value:
		failures+=1
		printerr("FAIL ",line)

func wait_frames(n:int)->void:
	for i in n:await process_frame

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

func place(p:Vector2)->void:
	if area.visible:
		area.avatar=p
		area.pet_position=p-Vector2(23,-4)
		area.message=""
		area.facing=Vector2.DOWN
		area.queue_redraw()
	else:
		world.player=p
		world.pet_at=p+Vector2(-26,8)
		world.move_velocity=Vector2.ZERO
		world.camera.position=p
		world.camera.reset_smoothing()
		world.queue_redraw()

func next_day()->void:
	farm.sleep_until_morning()
	sleeps+=1
	world.message_time=0.0

func date(day:int,minute:=360)->void:
	verify(not world._modal_open() and day>=farm.day,"농장 달력 %d일"%day)
	while farm.day<day and sleeps<1120:next_day()
	farm.tick(maxi(0,minute-farm.minute_of_day)/farm.GAME_MINUTES_PER_SECOND)
	place(world.START_POSITION)
	print("DATE ",Engine.get_process_frames()," ",farm.day," ",farm.weather_name())

func chapter(part:int)->void:
	var layer:=CanvasLayer.new()
	layer.layer=111
	root.add_child(layer)
	var panel:=Chapter.new()
	panel.part=part
	if "--decade" in OS.get_cmdline_user_args():
		panel.caption=["솔내마을에서 보낸 십 년     /     "+("1년 차  "+Chapter.STAMPS[part] if part<4 else "2년 차  봄"),Chapter.TITLES[part],Chapter.LINES[part]]
	layer.add_child(panel)
	var total:=54 if part in [0,4] else 45
	for f in total:
		panel.frame=f
		panel.modulate.a=clampf((total-f)/6.0,0,1)
		panel.queue_redraw()
		await process_frame
	layer.queue_free()
	await wait_frames(12)
	verify(farm._season_index()==part%4 and farm.season_day()==1,"계절 첫날 "+Chapter.STAMPS[part])

func call_home()->void:
	var letter:Dictionary=farm.letter.details(farm)
	await wait_frames(12)
	await press(KEY_T,58)
	verify(world.phone.visible and not letter.is_empty(),"할머니 전화")
	if world.phone.visible:
		await press(KEY_ENTER,27)
		verify(farm.item_count(letter.item)>0,"선물 "+str(letter.label))

func winter_meal()->void:
	date(98,465)
	await call_home()
	await fish.play(self,"creek")
	date(98,1056)
	place(world.SLEEP)
	await wait_frames(12)
	await press(KEY_Y,29)
	await press(KEY_F,19)
	var porch=world.porch
	verify(porch.visible and porch.dishes.has("redbean_porridge"),"동지 저녁상")
	if porch.visible:
		if porch.dish!="redbean_porridge":await press(KEY_LEFT,19)
		await press(KEY_SPACE,45)
		verify(porch.phase==porch.SERVED and porch.dish=="redbean_porridge","팥죽을 상에 올리기")
		await press(KEY_SPACE,36)
		verify(farm.item_count("redbean_porridge")==0,"동지팥죽 먹기")
		await press(KEY_Y,6)

func setup(show_title:=false)->void:
	world=Scene.instantiate()
	var base:="user://year_%d_"%OS.get_process_id()
	world.options_path=base+"options.cfg"
	world.manual_path=base+"manual.json"
	world.night_path=base+"dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,base+"belt.json")
	if not show_title:world.title_screen.hide()
	elif not world.title_screen.visible:world._present_title()
	area=world.regions
	farm=world.state
	if DisplayServer.get_name()=="headless":
		area.listen(false)
		world.music.stop()
	place(world.START_POSITION)

func run()->void:
	setup(true)
	await chores.arrival(self)
	await chapter(0)
	await chores.play(self)
	date(7,550)
	await trip.play(self,0)
	date(11,830)
	await culture.play(self,0)
	date(14,432)
	await call_home()
	date(21,980)
	await sport.play(self,6)
	date(26,970)
	await sport.play(self,12)
	date(29)
	await chapter(1)
	date(30,395)
	await fish.play(self,"coast")
	date(35,770)
	await trip.play(self,1)
	date(38,1035)
	await sport.play(self,11)
	date(46,524)
	await trip.homestead(self)
	date(52,840)
	await sport.play(self,7)
	date(57)
	await chapter(2)
	date(63,614)
	await trip.play(self,2)
	date(68,430)
	await fish.play(self,"reservoir")
	date(74,518)
	await trip.homestead(self)
	date(76,965)
	await sport.play(self,8)
	date(82,1125)
	await culture.play(self,4)
	date(85)
	await chapter(3)
	date(87,850)
	await sport.play(self,13)
	date(91,718)
	await trip.play(self,3)
	verify(farm.snowman_stage==3,"눈사람과 함께한 날")
	await winter_meal()
	date(104,983)
	await sport.play(self,9)
	date(108,1156)
	await sport.play(self,10)
	date(112,1224)
	await culture.play(self,3)
	place(world.SLEEP)
	await wait_frames(22)
	verify(farm.day==112 and farm.snowman_stage==0,"겨울 마지막 밤")
	date(113)
	await chapter(4)
	await chores.invitation(self)
	verify(farm.day==113 and sleeps==112 and Farm.new().restore(farm.snapshot()),"두 번째 봄에 저장 상태 복원 확인")
	await wait_frames(19)
	if "--decade" in OS.get_cmdline_user_args():
		var cache:=FileAccess.open("user://decade_y1.save",FileAccess.WRITE)
		cache.store_var(farm.snapshot())
		cache.close()
	await finish()

func finish()->void:
	print("YEAR REPLAY ",checks," checks, ",failures," failures, ",Engine.get_process_frames()," frames")
	world.queue_free()
	await process_frame
	area=null
	world=null
	farm=null
	Art.clear_cache()
	quit(int(failures>0))
