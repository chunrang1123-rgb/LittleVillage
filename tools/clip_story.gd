extends "res://tools/record_year.gd"
## A walk from the old station to the mountain shrine. Actual T and E inputs.
const R=preload("res://scripts/rumors.gd")

func hear(i:int,n:int,wait:=58)->void:
	var key_:String=R.TELLERS[i][n]
	for who in area.residents():
		if who.id!=key_:continue
		var offset:=Vector2(20,7)
		if area.blocked(who.pos+offset):offset=Vector2(-20,5)
		if area.blocked(who.pos+offset):offset=Vector2(0,-12)
		place(who.pos+offset)
		verify(not area.blocked(area.avatar),"이웃 곁의 빈자리")
		await wait_frames(5)
		await press(KEY_T,wait)
		verify(area.clue_line==R.WHISPERS[i][n] and farm.rumors.clues[i]&(1<<n)!=0,"단서  ·  "+who.name)
		return
	verify(false,"없는 이웃 "+key_)

func depart()->void:
	await press(KEY_ESCAPE,4)
	verify(not area.visible,"귀가")

func run()->void:
	seed(3740)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	date(58,564)
	verify(area.open_region(farm,"village"),"웃마을")
	area.lens=.91
	await hear(0,0)
	await press(KEY_F7,39)
	verify(area.story_view.visible and area.story_view.idx==0,"첫 단서 기록")
	await press(KEY_ESCAPE,4)
	await hear(1,0,42)
	await hear(2,0,42)
	await depart()
	date(58,811)
	verify(area.open_region(farm,"backmountain"),"산지기를 찾아서")
	await hear(0,1)
	await press(KEY_F7,46)
	verify(area.story_view.visible and farm.rumors.knows(farm,0),"두 이야기 연결")
	await press(KEY_ESCAPE,4)
	await depart()
	date(58,1065)
	verify(area.open_region(farm,"backmountain"),"해거름")
	place(R.POINTS[0]+Vector2(0,92))
	await wait_frames(7)
	await walk(KEY_W,15)
	await wait_frames(14)
	verify(farm.rumors.ready(farm,area.id,area.avatar,0),"산종 발견  "+str(area.avatar))
	await press(KEY_E,20)
	var view=area.story_view
	verify(view.visible and view.idx==0,"수첩과 산종")
	if view.visible:
		await press(KEY_ENTER,27)
		for j in 3:await press(KEY_SPACE,16)
		verify(view.page==2 and farm.rumors.clues[0]==7,"산종을 세 번 울려 꿩 가족 구출")
		await wait_frames(39)
		await press(KEY_ENTER,5)
	await depart()
	await press(KEY_F7,8)
	verify(world.rumor_view.visible,"농장에서 살펴본 수첩")
	await press(KEY_2,32)
	await press(KEY_3,32)
	await press(KEY_1,12)
	await press(KEY_ESCAPE,3)
	var copy:=Farm.new()
	verify(copy.restore(farm.snapshot()) and copy.rumors.clues==[7,1,1],"책갈피 하나와 두 가지 이야기")
	await finish()
