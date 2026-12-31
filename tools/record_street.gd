extends "res://tools/record_year.gd"
const D=preload("res://scripts/district.gd")
## Legacy street and transit tour. Replay the current games through the same
## controllers as the longer year tour. No change to a user's save slots.
func arrive(p:Vector2,minute:int)->void:
	farm.minute_of_day=minute
	area.avatar=p
	area.pet_position=p-Vector2(23,-4)
	area.message=""
	area.facing=Vector2.DOWN
	area.queue_redraw()
	await wait_frames(14)

func run()->void:
	setup()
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
	await press(KEY_ESCAPE,4)
	verify(not area.visible,"택시에서 귀가")
	for game in [11,6,7,8,9,10]:
		await sport.play(self,game)
	for game in [0,3,4]:
		await culture.play(self,game)
	area.open_region(farm,"village")
	await arrive(Vector2(1320,119),1185)
	await walk(KEY_RIGHT,69)
	await wait_frames(17)
	print("STREET REPLAY ",checks," checks, ",failures," failures, ",Engine.get_process_frames()," frames")
	await finish()
