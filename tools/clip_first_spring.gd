extends "res://tools/clip_village.gd"
## Godot --fixed-fps 15. Keep travel and seasonal cuts separate from inputs.
var town=preload("res://tools/decade_town.gd").new()

func spring_mark(label:String)->void:
	town.mark(self,label)

func doorway(i:int,minute:int,label:String,guest:=false)->void:
	spring_mark(label)
	await town.approach(self,town.entry(self,i),minute)
	verify(area._job_site()==i,"문 앞 "+str(i))
	await press(KEY_F,38)
	var room=area.workplace
	verify(room.visible and room.site==i,"실내 "+str(i))
	if room.visible:
		if guest:
			var mouse:=InputEventMouseButton.new()
			mouse.position=room.get_global_transform_with_canvas()*(room._plan.guest-Vector2(0,62))
			mouse.button_index=MOUSE_BUTTON_LEFT
			for down in [true,false]:
				mouse.pressed=down
				root.push_input(mouse,true)
			await wait_frames(96)
			verify(room.mode in ["chat","visit"],"손님을 찾아 대화 "+str(room.mode))
			if room.mode in ["chat","visit"]:await press(KEY_T,8)
		else:
			await press(KEY_E,90)
			verify(room.mode=="offer","일자리 알아보기 "+str(room.mode))
			if room.mode=="offer":await press(KEY_BACKSPACE,5)
		await press(KEY_ESCAPE,8)
		verify(not room.visible,"건물에서 나오기")
	area.close_region()

func farming_lesson()->void:
	spring_mark("농부 만식에게 배우는 밭일 요령")
	date(7,460)
	area.open_region(farm,"village")
	area.lens=1.20
	var found:=false
	for i in 56:
		for who in area.residents():
			if who.lesson!="farm" or who.walking or who.opacity<0.9:continue
			for d in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
				var pos:Vector2=who.pos+25*d
				if area.blocked(pos):continue
				place(pos)
				if area._nearest().get("id","")==who.id:
					found=true
					break
			if found:break
		if found:break
		farm.tick(10/farm.GAME_MINUTES_PER_SECOND)
	verify(found,"마을에서 만식을 만나다")
	await wait_frames(18)
	await press(KEY_Q,50)
	verify(farm.life.learned("farm"),"밭일 수업")
	await press(KEY_O,35)
	await press(KEY_1,18)
	await press(KEY_ENTER,28)
	verify(farm.life.active=="farm","배운 밭일 요령 사용")
	await press(KEY_ESCAPE,8)
	area.close_region()

func run()->void:
	seed(4651)
	setup(true)
	print("MARK 0 1년 차  ·  새 게임  /  강아지와 고양이")
	await chores.arrival(self)
	await chores.play(self)
	date(6,535)
	await doorway(12,560,"동네 마트  ·  장 보러 온 이웃",true)
	await doorway(13,690,"철물점  ·  오른쪽 창구에서 일 배우기")
	await doorway(6,805,"치킨집  ·  점심 무렵의 손님",true)
	await doorway(6,1120,"치킨집  ·  저녁이 되면 달라지는 자리")
	await farming_lesson()
	spring_mark("어떤 일을 더 배워 볼까?")
	await press(KEY_F1,28)
	await press(KEY_1,45)
	await press(KEY_ESCAPE,9)
	date(46,524)
	spring_mark("여름  ·  복숭아와 닭장 돌보기")
	await trip.homestead(self)
	date(74,518)
	spring_mark("가을  ·  사과와 거름 만들기")
	await trip.homestead(self)
	date(112,1090)
	place(world.SLEEP)
	spring_mark("겨울 마지막 밤  ·  강아지와 보낸 한 해")
	await wait_frames(36)
	verify(farm.guardians.pet_count()==0 and farm.day==112,"첫해 내내 사방신 없음")
	await press(KEY_E,34)
	verify(farm.day==113 and "사방신" in world.message,"새해 첫 안내")
	spring_mark("두 번째 봄  ·  아기 사방신 만나기")
	await chores.invitation(self)
	await wait_frames(19)
	verify(Farm.new().restore(farm.snapshot()),"두 번째 봄 저장 복원")
	await finish()
