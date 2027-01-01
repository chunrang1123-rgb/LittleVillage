extends "res://tools/record_year.gd"
## Autumn field notes. Run with --fixed-fps 15. Only travel cuts, the clock
## and the initial farm choices are staged. Each stamp needs a real input.
const Hills=preload("res://scripts/hill_stamps.gd")
const DAY:=61
const LENS:=0.8

func card(title:String,detail:String)->void:
	var layer:=CanvasLayer.new()
	layer.layer=111
	root.add_child(layer)
	var panel:=Chapter.new()
	panel.part=farm._season_index()
	panel.caption=["솔내마을   /   가을 %d일     ·     마실길"%farm.season_day(),title,detail]
	layer.add_child(panel)
	print("MARK ",Engine.get_process_frames()," ",title,"  ",farm.hills.total(),"/14")
	for n in 41:
		panel.frame=n
		panel.modulate.a=clampf((41-n)/7.0,0,1)
		panel.queue_redraw()
		await process_frame
	layer.queue_free()

func to_time(hour:int)->void:
	farm.tick(maxi(0,hour*60-farm.minute_of_day)/farm.GAME_MINUTES_PER_SECOND)

func approach(i:int,n:=13)->void:
	# Walk the last stretch from an open side instead of spawning in the prop.
	var goal:=Hills.point(i)
	var dir:=Vector2.UP
	var button:=KEY_UP
	for d in [Vector2.UP,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN] if i!=13 else [Vector2.RIGHT,Vector2.UP]:
		var clear:=true
		for t in n+1:
			if area.blocked(goal-d*(float(t)*86/15)):
				clear=false
				break
		if clear:
			dir=d
			button=KEY_UP if d==Vector2.UP else KEY_RIGHT if d==Vector2.RIGHT else KEY_LEFT if d==Vector2.LEFT else KEY_DOWN
			break
	place(goal-dir*(float(n)*86/15))
	await wait_frames(3)
	await walk(button,n)
	await wait_frames(11)
	verify(Hills.near(area.avatar)==i,"도착 · "+Hills.title(i))

func departure()->void:
	await approach(Hills.START,15)
	await press(KEY_E,23)
	verify(area.guide.visible and area.guide.walk_map and farm.hills.done(DAY,Hills.START),"출발대에서 마실 지도 받기")
	await press(KEY_3,18)
	verify(area.guide.entries[area.guide.selected][0]==Hills.title(0),"목적지 · 솔바람 간이역")
	await press(KEY_SPACE,5)
	verify(area.guide.strolling,"산책 시작")
	key(KEY_SHIFT,true)
	for i in 245:
		if not area.guide.strolling:break
		await process_frame
	key(KEY_SHIFT,false)
	await wait_frames(15)
	verify(not area.guide.strolling and Hills.near(area.avatar)==0,"길 안내로 역 앞까지 이동")

func indoors(i:int)->void:
	if i!=0:await approach(i,18)
	var room=area.rooms
	await press(KEY_E,16)
	verify(room.visible and room.site==i and room.phase==0,"입장 · "+Hills.title(i))
	if not room.visible:return
	await press(KEY_E,23)
	verify(room.player.distance_to(room.station)<3,"직접 걸어가기")
	if i in [0,2]:
		await press(KEY_T,27)
	await press(KEY_E,17)
	verify(room.phase==1,"체험 시작")
	match i:
		0:
			for k in [KEY_LEFT,KEY_SPACE,KEY_RIGHT,KEY_RIGHT,KEY_SPACE,KEY_RIGHT,KEY_SPACE]:
				await press(k,8)
		1:
			for n in 5:await press(KEY_RIGHT if room.bench.right_grain() else KEY_LEFT,7)
			for k in 8:await press(KEY_LEFT if k%2==0 else KEY_RIGHT,7)
			for k in 6:await press(KEY_UP if k%2==0 else KEY_DOWN,7)
		2:
			for k in [KEY_2,KEY_1,KEY_1]:await press(k,16)
		3:
			await press(KEY_2,11)
			await walk(KEY_SPACE,19)
			await wait_frames(36)
			await press(KEY_SPACE,10)
			for sip in 3:await press(KEY_SPACE,14)
	await wait_frames(25)
	verify(room.phase==2 and farm.hills.done(DAY,i),"체험 완료 · "+room.note)
	await press(KEY_ENTER,8)
	await walk(KEY_RIGHT if i!=3 else KEY_LEFT,9)
	await wait_frames(8)
	await press(KEY_ESCAPE,6)
	verify(not room.visible and not area.suspended,"퇴장 · "+Hills.title(i))

func meet_neighbor(who:String)->void:
	for visitor in area.residents():
		if visitor.id!=who:continue
		place(visitor.pos+Vector2(26,10))
		await wait_frames(5)
		await press(KEY_T,45)
		verify(area._conversing==who and area.message.contains(visitor.name),"길에서 만난 "+visitor.name)
		return
	verify(false,"웃마을 주민을 만나지 못함")

func outside(i:int)->void:
	await approach(i)
	if i in Hills.PHOTO or i in Hills.STACK:
		var game=area.outing_game
		await press(KEY_E,23 if i in Hills.PHOTO else 10)
		verify(game.visible,"야외 체험 · "+Hills.title(i))
		if not game.visible:return
		for stage in (3 if i in Hills.STACK else 1):
			for tick in 135:
				if game.aim_ok():break
				await process_frame
			verify(game.aim_ok(),"타이밍 맞추기 "+str(stage+1))
			await press(KEY_SPACE,6)
		await wait_frames(31)
		await press(KEY_ESCAPE,5)
		verify(not game.visible and not area.suspended,"산책 재개")
	else:
		await press(KEY_E,31)
	verify(farm.hills.done(DAY,i),"마실 도장 · "+Hills.title(i))

func run()->void:
	seed(3614)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	date(DAY,525)
	world._refresh_land()
	world.toolbelt_view.show()
	await card("메밀꽃 필 무렵, 마실 한 바퀴","출발대에서 지도를 펴고 솔바람 간이역까지 강아지와 달려 봤다")
	verify(area.open_region(farm,"village"),"솔내마을 방문")
	area.lens=LENS
	await departure()
	await indoors(0)
	await meet_neighbor("hill_0")
	await outside(4)
	to_time(11)
	await card("맷돌에 갈아낸 가을","하얗게 핀 메밀밭을 지나 산등성이를 찍고 방앗간으로 향했다")
	await outside(5)
	await outside(9)
	await indoors(1)
	verify(farm.item_count("buckwheat_seed")>0,"방앗간에서 받은 메밀 씨앗")
	await outside(6)
	await walk(KEY_RIGHT,53)
	await wait_frames(8)
	to_time(14)
	await card("교실에 노을을 걸다","분교에서 고른 하늘과 산, 들꽃 색으로 내 그림을 완성했다")
	await indoors(2)
	await outside(7)
	await meet_neighbor("hill_3")
	await outside(10)
	await outside(8)
	to_time(17)
	await card("자작나무 아래 찻잔 하나","따뜻한 차를 마시고 마을로 돌아와 내일의 나에게 글을 남겼다")
	await indoors(3)
	await outside(12)
	await outside(11)
	verify(farm.hills.count_at(2)==Hills.SIZE and farm.hills.total()==Hills.SIZE,"가을 마실길 14곳 완주")
	await press(KEY_M,5)
	await press(KEY_H,45)
	verify(area.guide.visible and area.guide.walk_map,"마실 지도에 남긴 도장")
	await press(KEY_ESCAPE,4)
	await press(KEY_ESCAPE,4)
	verify(not area.visible,"농장으로 복귀")
	to_time(21)
	place(world.SLEEP)
	await wait_frames(16)
	await press(KEY_E,51)
	verify(farm.day==DAY+1 and world.message.contains(farm.hills.POST[2]),"다음 날 아침, 어제의 나에게서 온 편지")
	var copy:=Farm.new()
	verify(copy.restore(farm.snapshot()) and copy.hills.total()==Hills.SIZE,"저장 후 도장 복원")
	await finish()
