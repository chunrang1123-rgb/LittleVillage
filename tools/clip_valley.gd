extends "res://tools/record_year.gd"
## Walking across lower terraces, mill crossing and eastern birches.
## Travel between viewpoints is condensed, the approach and bridge are walked.
func run()->void:
	seed(38)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	date(61,681)
	verify(area.open_region(farm,"village"),"가을 들길")
	area.lens=.81
	place(Vector2(505,1349))
	await walk(KEY_RIGHT,62)
	verify(area.avatar.x>768,"다랑논")
	place(Vector2(1690,1290))
	await wait_frames(5)
	await walk(KEY_RIGHT,43)
	await wait_frames(33)
	verify(area.avatar.x>1850 and area.avatar.x<2010,"물레방아 도착")
	place(Vector2(1940,1320))
	await walk(KEY_RIGHT,61)
	verify(area.avatar.x>2180,"솔내강 남쪽 다리 건너기")
	await press(KEY_J,8)
	await press(KEY_J,1)
	verify(area.guide.strolling and area.guide.goal=="메밀꽃길","두 번째 산책길")
	for i in 140:
		if not area.guide.strolling:break
		await process_frame
	verify(area.avatar.distance_to(area.District.Ridge.POINTS[1])<24,"메밀꽃길 도착")
	await walk(KEY_UP,16)
	await wait_frames(27)
	place(Vector2(4262,-794))
	area.lens=.88
	await walk(KEY_DOWN,37)
	await wait_frames(15)
	await press(KEY_ESCAPE,2)
	date(98,804)
	verify(area.open_region(farm,"village"),"겨울 풍경")
	area.lens=.86
	place(Vector2(1677,1300))
	await walk(KEY_RIGHT,45)
	await wait_frames(23)
	await press(KEY_ESCAPE,3)
	await finish()
