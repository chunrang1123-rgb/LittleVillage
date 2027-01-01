extends "res://tools/record_year.gd"
## 15 fps. Cuts between neighbourhoods. Play the pavement, crossings, seats and
## service approaches with real keyboard input. NPCs and traffic run as usual.
const D=preload("res://scripts/district.gd")

func arrive(p:Vector2,z:=.82)->void:
	area.lens=z
	place(p)
	verify(not area.blocked(p),"골목 도착 "+str(p))
	await wait_frames(14)

func move_to(end:float,k:int)->void:
	var axis:=0 if k in [KEY_LEFT,KEY_RIGHT] else 1
	var s:=1 if k in [KEY_RIGHT,KEY_DOWN] else -1
	key(k,true)
	for j in 90:
		if (area.avatar[axis]-end)*s>=-2.9:break
		await process_frame
	key(k,false)
	await process_frame
	verify(absf(area.avatar[axis]-end)<6,"걷기 %d  %s"%[end,str(area.avatar)])

func visit(id:int,frames:=38)->void:
	verify(area._office()==id,D.OFFICES[id]+" 도착")
	await wait_frames(frames)

func run()->void:
	seed(386)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	date(8,547)
	world._refresh_land()
	verify(area.open_region(farm,"village"),"봄 아침")
	await arrive(Vector2(660,237),.78)
	await move_to(139,KEY_UP)
	await move_to(266,KEY_LEFT)
	await move_to(49,KEY_UP)
	verify(area.traffic.vehicles.size()>2,"마트 앞 큰길")
	await wait_frames(28)
	await arrive(Vector2(236,-275),.9)
	await move_to(-345,KEY_UP)
	await move_to(194,KEY_LEFT)
	await visit(1,40)
	await arrive(Vector2(922,-240),.80)
	await move_to(-321,KEY_UP)
	await move_to(864,KEY_LEFT)
	await move_to(-352,KEY_UP)
	await visit(0,33)
	await move_to(-316,KEY_DOWN)
	await move_to(1181,KEY_RIGHT)
	await move_to(-393,KEY_UP)
	await visit(4,35)
	await arrive(Vector2(1237,605),.83)
	await move_to(524,KEY_UP)
	await visit(3,42)
	await arrive(Vector2(236,745),.89)
	await move_to(653,KEY_UP)
	await visit(2,44)
	await arrive(Vector2(1380,992),.82)
	await move_to(912,KEY_UP)
	await move_to(1408,KEY_RIGHT)
	verify(area._near(D.entrance(D.SCHOOL_FEET[0])),"초등학교 정문")
	await wait_frames(39)
	await arrive(Vector2(720,724),.78)
	await move_to(616,KEY_UP)
	await visit(5,36)
	await move_to(605,KEY_LEFT)
	await move_to(585,KEY_UP)
	var minute:int=farm.minute_of_day
	await press(KEY_B,40)
	verify(area.pause_seat.sitting and farm.minute_of_day>=minute+10,"정원에 앉아서 쉬기")
	await walk(KEY_DOWN,6)
	verify(not area.pause_seat.sitting,"벤치에서 일어서기")
	await move_to(618,KEY_DOWN)
	await move_to(726,KEY_RIGHT)
	await wait_frames(25)
	await press(KEY_ESCAPE,2)
	await finish()
