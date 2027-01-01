extends RefCounted
## A filming route. Keep the earned inventory and let every confirmation
## and failed purchase go through the same menus as a player.
const Walk=preload("res://tools/decade_adventure.gd")
const Trade=preload("res://tools/year_trade34.gd")
const ORDERS:={
	2:["canteen","well","fishing","pick","arms"],
	3:["fishing","arms"],
	4:["larder","tools","barn","canteen","pick"],
	5:["well"],
	6:["fishing","tools","barn","larder","arms"],
	7:["pick","tools"],
	8:["canteen","well"],
	9:["larder","barn"],
	10:[]}
const HOUSE:={2:[2],3:[3,4],5:[5],10:[6]}
var path:=Walk.new()

func restock(f)->void:
	# Travel every other week to the quartz veins. Each node can only be
	# mined once per day. Find a route on the real map, walking cell by cell.
	if f.day%14!=5 or f.item_count("quartz")>=15:return
	var m=f.mine
	m.begin(f)
	for key in ["I","D","Q"]:
		for step in path._path(m,key):m.move(step)
		if m.exited or m.tile(m.pos)!=key:break
		m.act(f)
	m.end()

func _chapter(r,year:int,text:String)->void:
	print("MARK ",Engine.get_process_frames()," ",year,"년 차  ·  ",text)

func _extend(r,year:int,tier:int)->void:
	var f=r.farm
	var ui=r.world.home_view
	var label:String=f.HOME_STAGES[tier].label if tier<=3 else f.improvements.row(f,"house").name
	_chapter(r,year,"새로 넓힌 우리 집  ·  "+label)
	r.place(r.world.SLEEP)
	await r.wait_frames(12)
	await r.press(KEY_V,18)
	if not ui.visible:
		r.verify(false,"집 앞에서 V")
		return
	await r.press(KEY_ENTER,11)
	await r.press(KEY_LEFT,7)
	await r.press(KEY_ENTER,21)
	r.verify(f.improvements.home(f)==tier,"증축 "+label+" · "+ui._notice.text)
	await r.press(KEY_R,35)
	r.verify(ui._rooms.visible and ui._rooms.choice==tier-1,"새 방을 걷기")
	if tier>=4 and ui._rooms._reason()=="":
		await r.press(KEY_E,14)
		await r.press(KEY_ENTER,23)
		r.verify(f.improvements.room_day==f.day,"가족의 시간 "+ui._rooms.message)
	await r.press(KEY_ESCAPE,4)
	await r.press(KEY_ESCAPE,20)
	r.verify(not r.world._modal_open(),"집에서 나가기")

func _order(r,year:int)->void:
	var f=r.farm
	var model=f.improvements
	if ORDERS[year].is_empty():return
	r.place(r.world.START_POSITION)
	await r.wait_frames(4)
	await r.press(KEY_F12,6)
	for id in ORDERS[year]:
		var q:Dictionary=model.row(f,id)
		_chapter(r,year,q.title+"  ·  "+q.name)
		var n:int=model.IDS.find(id)
		await r.press(KEY_1+n,18)
		var old:int=f.coins
		await r.press(KEY_ENTER,13)
		await r.press(KEY_ENTER,18)
		r.verify(model.level(id)==q.level+1 and f.coins==old-q.price,"개량 "+q.name+" "+q.reason)
	await r.press(KEY_ESCAPE,10)

func play(r,year:int)->void:
	var f=r.farm
	if year in [2,3]:
		_chapter(r,year,"솔내 철물점  ·  "+("강철 농기구" if year==2 else "동력 농기구"))
		var shop:=Trade.new()
		if await shop._visit(r,1):
			await shop._trade(r,"new_grade",1)
			await shop._leave(r)
	r.place(r.world.START_POSITION)
	if year==10 and not f.fields.wild.is_empty():
		var spot:Vector2=f.fields.wild.back()
		_chapter(r,year,"마지막 증축에 쓸 장작나무 베기")
		r.place(spot+Vector2(0,16))
		await r.wait_frames(16)
		var wood:int=f.item_count("wood")
		r.world.message=f.fields.chop(f,spot)
		r.world.message_time=2.0
		r.verify(f.item_count("wood")>wood,"겨울에 나무 베기")
		await r.wait_frames(26)
	if year in HOUSE:
		for target in HOUSE[year]:
			await _extend(r,year,target)
	await _order(r,year)
	if year==8:
		_chapter(r,year,"저수 탱크와 새 물조리개")
		r.place(Vector2(233,260))
		await r.wait_frames(19)
		await r.press(KEY_E,30)
		r.verify(f.fields.water==f.can_capacity(),"개량한 우물에서 물 뜨기")
		_chapter(r,year,"성장한 첫째와 사냥을 준비하는 날")
		await r.press(KEY_F4,19)
		await r.press(KEY_8,30)
		r.verify(f.party.member==0,"첫째와 산길에 나서기")
		await r.press(KEY_ESCAPE,9)
	if year==9:
		_chapter(r,year,"닭장에 안개 냉방을 달았어요")
		r.place(r.world._ranch_entrance("coop"))
		await r.wait_frames(33)
		await r.press(KEY_E,24)
		r.verify(r.world.ranch_view.visible,"닭장 둘러보기")
		await r.press(KEY_ESCAPE,12)
		r.place(Vector2(508,161))
		_chapter(r,year,"수확한 채소가 모이는 예냉 선별장")
		await r.wait_frames(34)
	if year==10:
		for id in f.improvements.IDS:r.verify(f.improvements.level(id)==3,"마지막 단계 "+id)
		_chapter(r,year,"열 해 동안 함께 가꾼 농장")
		await r.press(KEY_F12,40)
		await r.press(KEY_ESCAPE,8)
		await r.press(KEY_F4,15)
		await r.press(KEY_1,15)
		await r.press(KEY_2,9)
		await r.press(KEY_ENTER,18)
		await r.press(KEY_0,20)
		await r.press(KEY_ESCAPE,10)
	r.verify(not r.world._modal_open(),"개량 마치고 마당으로")
	print("UPGRADES ",year," ",f.improvements.snapshot()," iron=",f.item_count("iron")," quartz=",f.item_count("quartz")," wood=",f.item_count("wood"))
