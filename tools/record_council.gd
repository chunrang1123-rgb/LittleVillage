extends "res://tools/record_year.gd"
## A ten-year diary from a new save. Frames are sampled at 15 Hz. Cuts use
## normal shifts, timber, visits, service, elections and sleeps between takes.
## Travel is staged. Neither the wallet nor calendar nor votes are assigned.
const VIEWS:=[Vector2(817,-337),Vector2(895,346),Vector2(3432,621),Vector2(2086,180)]
var town:=preload("res://tools/life_town.gd").new()
var jobs:=preload("res://tools/life_earn.gd").new()
var c

func morning()->void:
	if farm.minute_of_day<600:farm.tick((600-farm.minute_of_day)/farm.GAME_MINUTES_PER_SECOND)

func check_copy()->void:
	var copy:=Farm.new()
	var snapshot:Dictionary=farm.snapshot()
	var encoded:=JSON.stringify(snapshot)
	var loaded:=copy.restore(JSON.parse_string(encoded))
	if loaded:
		var values:=copy.snapshot()
		for k in snapshot:
			if values.get(k)!=snapshot[k]:print("SERIALIZED ",k," ",str(snapshot[k]).left(90)," ",str(values.get(k)).left(90))
	verify(loaded and JSON.stringify(copy.snapshot())==encoded,"연말 저장과 복원")

func date(day:int,minute:=600)->void:
	verify(not world._modal_open() and day>=farm.day,"일과 "+str(day))
	while farm.day<day:
		if farm.day%112==0:check_copy()
		next_day()
		if farm.day==day:break
		if farm.day>=8 and farm.day<224 and farm.day%3!=0:
			jobs.work(farm)
		if c.joined and farm.day%7==3:
			morning()
			var n:int=c.week(farm.day)%4
			if farm.day%5==0:n=2
			elif n==2:n=0
			if c.info(farm).actions[n].reason!="":n=0
			c.act(farm,"work"+str(n))
		if c.joined and farm.day%3==0 and farm.day<300:
			morning()
			farm.family.talk(farm,farm.day%5)
	farm.tick(maxi(0,minute-farm.minute_of_day)/farm.GAME_MINUTES_PER_SECOND)
	place(world.START_POSITION)

func title(day:int,line:String,desc:String)->void:
	date(day)
	var layer:=CanvasLayer.new()
	layer.layer=111
	root.add_child(layer)
	var panel:=Chapter.new()
	panel.part=farm._season_index()
	panel.caption=["솔내마을   /   %d년 차   ·   %s"%[c.year(day),Chapter.STAMPS[panel.part]],line,desc]
	layer.add_child(panel)
	print("MARK ",Engine.get_process_frames()," ",day," ",line,"  ",farm.coins,"원 ",c.funds,"기금")
	for n in 43:
		panel.frame=n
		panel.modulate.a=clampf((43-n)/6.0,0,1)
		panel.queue_redraw()
		await process_frame
	layer.queue_free()

func street(i:int,frames:int)->void:
	if not area.visible:verify(area.open_region(farm,"village"),"마을에 도착")
	area.lens=0.94
	place(VIEWS[i]+Vector2(-35,0))
	await wait_frames(3)
	await walk(KEY_RIGHT,9)
	await wait_frames(frames)

func enter(i:int)->void:
	await street(i,16)
	await press(KEY_F4,11)
	verify(area.council_view.visible,"마을 회관")

func decide(tab:int,i:=0,hold:=26)->void:
	await press(KEY_1+tab,8)
	for j in i:await press(KEY_DOWN,4)
	await wait_frames(12)
	await press(KEY_ENTER,13)
	verify(area.council_view.confirming,"안건 검토 "+str(tab)+" "+str(i))
	await press(KEY_ENTER,hold)
	verify(area.council_view.receipt!="","회의 결과 "+area.council_view.receipt)

func exit_town(i:int,frames:=25)->void:
	await press(KEY_ESCAPE,3)
	await street(i,frames)
	await press(KEY_ESCAPE,3)
	verify(not area.visible,"집으로")

func build(i:int,ballot:=false)->void:
	await enter(i)
	if ballot:
		await decide(2,0,37)
		verify(c.chief(farm.day) and c.last_vote==farm.day,"이장 당선")
	var before:int=c.total()+c.events
	await decide(3,i)
	verify(c.total()+c.events==before+1,"주민 사업")
	await exit_town(i,34)

func cut(day:int,i:int)->void:
	date(day)
	var old:int=c.total()
	var note:String=c.act(farm,"plan"+str(i))
	verify(c.total()==old+1,note)

func run()->void:
	seed(3510)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	c=farm.council
	await title(1,"작은 텃밭에서 시작한 열 해","강원 산골 솔내마을에 처음 온 날, 흙부터 만졌다")
	await wait_frames(18)
	place(Vector2(231,263))
	await wait_frames(9)
	await press(KEY_E,17)
	await chores._round(self,KEY_2,[0,2])
	await chores._round(self,KEY_3,[2,0])
	verify(farm.crop_states[0]==farm.CropState.WATERED,"첫 물주기")
	date(7)
	await town.business(self)
	await title(113,"청년회에 이름을 올리다","마을에서 F4를 누르면 회관이 열린다. 첫 일은 골목 청소다")
	await enter(0)
	await decide(0)
	await decide(1)
	verify(c.joined==113 and c.service()==1,"가입과 첫 봉사")
	await exit_town(0)
	date(130,840)
	area.open_region(farm,"village")
	for who in area.residents():
		if who.id=="grandma" and who.opacity>0.8:
			place(who.pos)
			await wait_frames(9)
			await press(KEY_T,35)
			break
	await press(KEY_ESCAPE,5)
	date(169)
	await town.business(self)
	await title(323,"처음 받은 마을 사람들의 표","한 주씩 보탠 일손과 이웃들의 응원으로 첫 선거에 나섰다")
	await build(1,true)
	await title(337,"개울에 돌아온 봄","주민 제안을 반영하면 같은 사업에 기금을 20% 아낄 수 있다")
	await build(3)
	cut(393,0)
	await street(0,35)
	await press(KEY_ESCAPE,4)
	await title(449,"쉬어 갈 자리를 만들다","동네 벤치에서 10분 쉬면 전보다 기력이 더 차오른다")
	await build(2)
	date(547)
	await build(2,true)
	await title(565,"오일장의 새 천막","직판 좌판에서 제값에 26%를 더 받는다")
	await build(1)
	cut(617,3)
	await title(673,"논밭에 물길을 열다","새벽마다 농수로에서 텃밭 네 칸으로 물이 들어온다")
	await build(0)
	date(771)
	await build(1,true)
	await title(785,"숲길에 왜가리가 찾아왔다","생태숲을 세 번 가꿨다. 산나물을 캐는 발걸음도 가벼워졌다")
	await build(3)
	await title(897,"물레방아가 도는 아침","이제 여섯 칸까지 물을 댄다. 마을 쉼터만 마무리하면 된다")
	await build(0)
	date(995)
	await build(2,true)
	await title(1065,"열 번째 해의 가을 장날","네 곳의 공사를 마쳤다. 오늘은 다 같이 야시장을 연다")
	farm.tick(370.0/farm.GAME_MINUTES_PER_SECOND)
	await build(1)
	date(1070,860)
	for i in [0,2,3,1]:await street(i,32)
	await press(KEY_ESCAPE,4)
	date(1120)
	await enter(0)
	await press(KEY_5,50)
	await press(KEY_3,35)
	await press(KEY_4,41)
	await press(KEY_1,36)
	await exit_town(0,34)
	check_copy()
	verify(c.total()==12 and c.honors>0 and c.wins==4 and c.events==1 and sleeps==1119,"10년 차 겨울 28일 · 명예 이장")
	await title(1120,"그렇게, 우리 동네가 됐다","마을 봉사 %d번    ·    당선 %d번    ·    마을 사업 %d단계 완공"%[c.service(),c.wins,c.total()])
	await wait_frames(24)
	finish()
