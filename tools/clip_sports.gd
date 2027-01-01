extends "res://tools/record_year.gd"
## 15 fps. Earlier league results are set up using Sports.finish and normal
## day changes. Camera changes, cue shots and the national final use input.
const D=preload("res://scripts/district.gd")

func card(line:String,detail:String)->void:
	var layer:=CanvasLayer.new()
	layer.layer=110
	root.add_child(layer)
	var panel:=Chapter.new()
	panel.caption=["솔내 생활체육   /   시범 경기",line,detail]
	layer.add_child(panel)
	for n in 43:
		panel.frame=n
		panel.modulate.a=clampf((43-n)*0.14,0,1)
		panel.queue_redraw()
		await process_frame
	layer.queue_free()

func setup_season()->void:
	for round_no in 40:
		if farm.sports.row(8)[3]==2 and farm.sports.row(8)[4]==2:break
		if farm.sports.left(8,farm.day)==0:next_day()
		var cup:bool=farm.sports.eligible(8)
		var tier:int=farm.sports.QUALIFY[farm.sports.row(8)[3]] if cup else farm.sports.rank(8)
		farm.sports.finish(8,farm.day,tier,cup,true)
		farm.tick(20.0/farm.GAME_MINUTES_PER_SECOND)
	verify(farm.sports.eligible(8) and farm.sports.title(8)=="전국 대회 결승","전국 결승 진출")

func run()->void:
	seed(370317)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	await card("한판 당구장의 두 시점","두 공을 맞히고 V로 사선 시점으로 바꿔 다시 겨눠 봤다")
	verify(area.open_region(farm,"village"),"마을 진입")
	place(D.entrance(D.ARTS[7]))
	await wait_frames(13)
	await press(KEY_F,21)
	sport.attach(self)
	var game=area.club
	verify(game.visible and game.site==9,"당구장 입장")
	await press(KEY_ENTER,9)
	for i in 2:
		if i==1:
			await press(KEY_V,19)
			verify(game.angled,"사선 시점")
		var flip:=1 if game.bodies[1].y>182 else -1
		var aim:=Vector2(405,182-4*flip)
		var tr:Transform2D=game.table_camera()
		await sport.drag(self,tr*aim,tr*(aim-Vector2(80,0)),16)
		for n in 85:
			if not game.rolling:break
			await process_frame
		await wait_frames(14)
		verify(game.points==i+1,"당구 득점 %d"%game.points)
	sport.pointer.hide()
	await press(KEY_ESCAPE,5)
	await press(KEY_ESCAPE,3)
	verify(not area.visible and farm.sports.row(9)[0]==0,"경기 도중 퇴장 시 기록 유지")
	setup_season()
	await card("솔내 실내체육관   /   전국 결승","예선 기록을 미리 준비한 시범 경기   ·   세 프레임에서 27핀을 넘어 보자")
	verify(area.open_region(farm,"village"),"체육관 가는 길")
	place(D.entrance(D.ARTS[6]))
	await wait_frames(13)
	await press(KEY_E,10)
	for j in 2:
		await press(KEY_R)
		for k in 54:
			if area.lobby.level==j+2:break
			await process_frame
		await wait_frames(6)
	await press(KEY_T)
	for k in 75:
		if not area.lobby.visible:break
		await process_frame
	await wait_frames(10)
	verify(game.visible and game.site==8,"볼링장 입장")
	await press(KEY_L,10)
	await press(KEY_C,40)
	verify(game.league.menu and game.league.cup and game.league.target==27,"전국 대회 결승 신청")
	await press(KEY_ENTER,14)
	await press(KEY_ENTER,7)
	await sport.club(self,8)
	sport.pointer.hide()
	await wait_frames(45)
	verify(game.points>=27 and farm.sports.golden(8),"전국 결승 승리 · 황금 볼링공")
	await press(KEY_R,12)
	await press(KEY_L,34)
	verify(game.league.gear and game.league.menu,"새 경기 황금 장비 자동 장착")
	await press(KEY_ENTER,5)
	await press(KEY_ENTER,24)
	await press(KEY_ESCAPE,5)
	await press(KEY_ESCAPE,3)
	sport.detach()
	var loaded:=Farm.new()
	verify(loaded.restore(farm.snapshot()) and loaded.sports.golden(8),"황금 장비 저장 후 복구")
	await finish()
