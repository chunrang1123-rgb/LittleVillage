extends "res://tools/record_decade.gd"
## Native 30 fps, no HUD replacements, no promotional captions. Travel cuts
## reposition the actor. Continue only on an isolated solnae_farm.gd save.
const Sample=preload("res://scripts/save_store.gd")
const Rod=preload("res://scripts/creek_angling.gd")

func shot(label:String,p:Vector2,z:float)->void:
	print("CUT ",Engine.get_process_frames()," ",label)
	place(p)
	world.zoom_target=z
	world.camera.zoom=Vector2.ONE*z
	world.message_time=0
	world.camera.position=world._camera_focus(p,z)
	world.camera.reset_smoothing()
	world._update_hud()
	world.queue_redraw()

func capture()->void:
	if DisplayServer.get_name()=="headless":return
	await press(KEY_BRACKETLEFT,2)
	await press(KEY_ENTER,4)
	verify(not world.farm_camera.active and "저장했어요" in world.message,"사진 모드로 여름 마당 촬영")

func fishing()->void:
	print("CUT ",Engine.get_process_frames()," 낚시")
	verify(area.open_region(farm,"creek"),"계곡")
	var spot:Vector2=area.FISHING.creek
	place(spot-Vector2(96,0))
	await walk(KEY_RIGHT,23)
	await wait_frames(12)
	var cast=world.angling
	await press(KEY_E,18)
	verify(cast.active,"물가")
	if cast.active:
		await press(KEY_RIGHT,23)
		verify(cast.rig_id=="gyeonji","견지")
		await press(KEY_SPACE)
		for i in 154:
			if cast.stage!=Rod.Stage.WAIT:break
			await process_frame
		await wait_frames(9)
		verify(cast.stage==Rod.Stage.BITE,"입질")
		key(KEY_SPACE,true)
		var held:=true
		for i in 300:
			if cast.stage!=Rod.Stage.REEL:break
			var down:=i%8<6
			if held!=down:
				key(KEY_SPACE,down)
				held=down
			await process_frame
		key(KEY_SPACE,false)
		verify(cast.stage==Rod.Stage.RESULT and cast.outcome==1,"한 마리 낚기")
		await wait_frames(70)
		if cast.active:await press(KEY_ESCAPE,2)
	area.close_region()

func run()->void:
	seed(501153)
	setup()
	verify(Sample.load_game(farm,"user://solnae_sample.json").ok and farm.day==1153,"솔내 여름 불러오기")
	if failures:await finish();return
	world._refresh_land()
	world.toolbelt_view.show()
	if "--photo" in OS.get_cmdline_user_args():
		shot("여름 사진",Vector2(344,258),.62)
		await wait_frames(5)
		await capture()
		await finish()
		return
	shot("여름 아침",Vector2(372,308),0.82)
	await wait_frames(10)
	await chores._walk(self,Vector2(372,217))
	await wait_frames(16)
	shot("텃밭",Vector2(418,247),1.27)
	await chores._walk(self,Vector2(449,251))
	verify(world._target()==0 and farm.harvest_ready(0),"방울토마토")
	await press(KEY_E,34)
	verify(not farm.harvest_ready(0),"수확")
	await chores._walk(self,Vector2(504,252))
	await press(KEY_E,27)
	shot("과수원",Vector2(148,527),1.04)
	await chores._walk(self,Vector2(78,516))
	verify(world._target()==43,"복숭아나무")
	await press(KEY_E,40)
	shot("목장",Vector2(1054,339),.91)
	await chores._walk(self,Vector2(1100,341))
	await wait_frames(39)
	shot("장독",Vector2(87,90),1.33)
	await chores._walk(self,Vector2(63,75))
	await press(KEY_E,49)
	verify(world.heirloom_view.visible,"장독대 열기")
	await press(KEY_ESCAPE,2)
	print("CUT ",Engine.get_process_frames()," 장날")
	var shop:Vector2=town.entry(self,12)
	street(farm.day,730,shop+Vector2.DOWN*68,.87)
	await wait_frames(13)
	await walk(KEY_UP,17)
	await wait_frames(21)
	verify(area._job_site()==12,"동네 마트")
	await press(KEY_F,18)
	verify(area.workplace.visible,"가게 안")
	if area.workplace.visible:
		await walk(KEY_UP,16)
		await wait_frames(23)
		await press(KEY_ESCAPE,2)
	area.close_region()
	await fishing()
	farm.tick((1200-farm.minute_of_day)/farm.GAME_MINUTES_PER_SECOND)
	shot("저녁",Vector2(338,258),.92)
	await wait_frames(13)
	await chores._walk(self,Vector2(305,231))
	await press(KEY_C,36)
	shot("등불",Vector2(371,315),.68)
	await chores._walk(self,Vector2(373,250))
	await wait_frames(43)
	await finish()
