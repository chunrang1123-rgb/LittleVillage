extends "res://tools/clip_village.gd"
## 15 FPS. Run record_year.gd -- --decade first. Use -- --first and -- --last
## for two smaller captures. Cross the break with a validated save, never by
## assigning levels, money, family, catches, inventory, mine depth or calendar.
var upgrades=preload("res://tools/upgrade_journey.gd").new()
var growth=preload("res://tools/decade_growth.gd").new()
var family=preload("res://tools/decade_family.gd").new()
var town=preload("res://tools/decade_town.gd").new()
var rice=preload("res://tools/decade_paddy.gd").new()
var leisure=preload("res://tools/decade_leisure.gd").new()
var adventure=preload("res://tools/decade_adventure.gd").new()
const TITLES:=[[],[],
	["함께 쓰는 마을 지도","청년회에 이름을 올리고 서윤 씨와 여름 장터에 가는 해"],
	["둘이서 맞는 아침","내 가게를 열고 부엌을 넓혔다. 첫 솥밥 냄새가 집에 퍼진다"],
	["세 식구의 장바구니","하늘이가 태어났다. 마트와 철물점을 들러 물가로 간다"],
	["두 번째 아이, 나래","구들장이 따뜻한 사랑채에 온 가족이 모였다"],
	["논에서 바다까지","벼를 베고 바닷바람을 따라 먼바다로 나선다"],
	["산 아래 밥집 세 곳","장을 가르고 나서, 마당의 큰 솥에선 저녁 육수가 끓는다"],
	["땅속에서 보낸 여섯 해","인삼을 거두고 오래 닫혀 있던 봉인석을 찾아간다"],
	["사진 한 장에 담긴 마을","덧장을 담그고 식구들과 사진을 찍었다. 갱도 너머엔 무엇이 있을까"],
	["다시 겨울, 솔비폭포","이장으로 보낸 날들을 돌아보고 오래전 심어 둔 산양삼을 찾는다"]]

func next_day()->void:
	super.next_day()
	family.routine(farm)

func divider(year:int,ending:=false)->void:
	var layer:=CanvasLayer.new()
	layer.layer=111
	root.add_child(layer)
	var panel:=Chapter.new()
	panel.part=3 if year==10 else (year-2)%3
	panel.caption=["솔내마을에서 보낸 십 년     /     %d년 차"%year,TITLES[year][0],TITLES[year][1]]
	if ending:
		panel.caption=["솔내마을에서 보낸 십 년     /     겨울 28일","열 번째 겨울을 지나",
			"이장 당선 %d회    ·    일터 %d곳    ·    큰밭 수확 %d회    ·    마을 사업 %d단계"%[farm.council.wins,farm.coop.owned(),farm.coop.field.cycles,farm.council.total()]]
	print("MARK ",Engine.get_process_frames()," ",year,"년 차  ·  ",panel.caption[1])
	layer.add_child(panel)
	var total:=66 if ending else 45
	for f in total:
		panel.frame=f
		panel.modulate.a=clampf((total-f)/6.0,0,1)
		panel.queue_redraw()
		await process_frame
	layer.queue_free()

func checkpoint(y:int)->void:
	var snap:Dictionary=farm.snapshot()
	verify(Farm.new().restore(snap),"%d년 차 저장과 복원"%y)
	if failures==0:
		var file:=FileAccess.open("user://decade_y%d.save"%y,FileAccess.WRITE)
		file.store_var(snap)
		file.store_var([sleeps,town.workplaces,town.homes])
		file.close()

func resume_year(y:int)->bool:
	var file:=FileAccess.open("user://decade_y%d.save"%y,FileAccess.READ)
	if not file or not farm.restore(file.get_var()):return false
	if y==1:
		sleeps=112
		if not farm.frontier or farm.buildings.legacy or farm.day!=113 or farm.companion.kind not in ["cat","dog"]:
			file.close()
			printerr("새 게임에서 시작한 첫해 녹화 파일이 필요합니다.")
			return false
	else:
		var extra:Array=file.get_var()
		sleeps=extra[0]
		town.workplaces=extra[1]
		town.homes=extra[2]
	file.close()
	world._refresh_land()
	world.toolbelt_view.show()
	place(world.START_POSITION)
	return true

func run()->void:
	setup()
	var opts:=OS.get_cmdline_user_args()
	var tour:bool="--improvements" in opts
	if tour:growth.upgrades=upgrades
	var start:=6 if "--last" in opts else 2
	var end:=5 if "--first" in opts else 10
	for arg in opts:
		if arg.begins_with("--from="):start=int(arg.trim_prefix("--from="))
		if arg.begins_with("--to="):end=int(arg.trim_prefix("--to="))
	if start<2 or end>10 or end<start:
		verify(false,"촬영 연도 범위")
		await finish()
		return
	verify(resume_year(start-1),"직전 기록에서 이어 하기")
	if failures:await finish();return
	if start==2:await growth.prepare(self)
	for year in range(start,end+1):
		seed(45000+year)
		await divider(year)
		if year==6:await rice.season(self,growth)
		await growth.play(self,year)
		if tour:await upgrades.play(self,year)
		await family.play(self,year)
		if not tour or year in [2,4,7,8]:await town.play(self,year)
		if year==6:await rice.harvest(self)
		await leisure.play(self,year)
		date((year-1)*112+(107 if year==10 else 62),395)
		await adventure.play(self,year)
		if year==10:
			date(1120,1045)
			place(world.SLEEP)
			await wait_frames(30)
			verify(farm.day==1120 and sleeps==1119,"열 번째 겨울 마지막 날")
			await divider(year,true)
		checkpoint(year)
	await finish()
