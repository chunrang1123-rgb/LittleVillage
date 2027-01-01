extends "res://tools/record_year.gd"
## Visit both physical kiosks, use the same six events the player does,
## reload the winter record, then go home and look for the lantern.
var ice:=preload("res://tests/ice_demo.gd").new()
var snow:=preload("res://tests/snow_demo.gd").new()
var rink
func run()->void:
	seed(3912)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	rink=world.winter
	date(94,626)
	await wait_frames(23)
	for group in 2:
		var on_slope:=group==1
		var district:="backmountain" if on_slope else "village"
		var gate:Vector2=farm.winter_log.SLOPE if on_slope else farm.winter_log.RINK
		verify(area.open_region(farm,district),"겨울 나들이 "+district)
		area.lens=1.0
		place(gate+Vector2(0,69))
		await wait_frames(16)
		await walk(KEY_UP,9)
		place(gate+Vector2(0,16))
		await wait_frames(18)
		await press(KEY_E,17)
		verify(area.suspended and rink.visible and rink.snow==on_slope,"매표소 입장")
		if not rink.visible:
			await finish()
			return
		for j in 3:
			await press(KEY_1+j,24)
			await press(KEY_SPACE,1)
			verify(rink.playing and rink.choice==j,"출발 "+str(j))
			if on_slope:await snow.play(self,j)
			else:await ice.play(self,j)
			await wait_frames(31)
			verify(not rink.playing and rink.last_score>=60,"눈꽃 도장  "+str(rink.last_score))
		await press(KEY_ESCAPE,6)
		verify(not area.suspended and not rink.visible,"종료")
		await press(KEY_ESCAPE,4)
	verify(farm.winter_log.lanterns==1 and farm.winter_log.stamps(farm.day)==6,"여섯 눈꽃")
	farm.tick(580.0/farm.GAME_MINUTES_PER_SECOND)
	place(world.SLEEP+Vector2(0,36))
	world.zoom_target=1.6
	await wait_frames(48)
	var saved=Farm.new()
	verify(saved.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and saved.winter_log.snapshot()==farm.winter_log.snapshot(),"겨울 기록 복원")
	await finish()
