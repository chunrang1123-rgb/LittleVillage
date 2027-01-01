extends RefCounted
## Short stops on the same farm save. Supplies are bought with earned money.
const D=preload("res://scripts/district.gd")
const Herd=preload("res://tools/life_herds.gd")
const YEAR:={7:[56,"현무와 인사하고 닭장으로"],8:[56,"마을버스를 타고 오일장으로"],9:[59,"옥분 씨와 메밀전병을 빚는 날"]}
var herd:=Herd.new()

func play(r,year:int)->void:
	if not YEAR.has(year):return
	var frame:=Engine.get_process_frames()
	var lens:float=r.area.lens
	var day:int=(year-1)*112+YEAR[year][0]
	r.date(day,546)
	print("MARK ",frame," ",year,"년 차  ·  ",YEAR[year][1])
	match year:
		7:await ranch(r)
		8:await bus(r)
		9:await kitchen(r)
	for i in 5:
		if not r.world._modal_open() and not r.area.visible:break
		await r.press(KEY_ESCAPE,3)
	r.area.lens=lens
	r.place(r.world.START_POSITION)
	r.verify(not r.world._modal_open() and not r.area.visible and r.farm.day==day,"마실을 마치고 귀가")
	print("LEISURE ",year," ",Engine.get_process_frames()-frame)

func ranch(r)->void:
	var f=r.farm
	var a=r.area
	r.verify(f.guardians.active=="hyeonmu" and f.guardians.can_care(f.day),"현무와 오늘의 첫 만남")
	await r.press(KEY_P,13)
	await r.press(KEY_U,22)
	r.verify(r.world.guardians_view.visible and not r.world.guardians_view.initial and not f.guardians.can_care(f.day),"사방신과 교감")
	await r.press(KEY_ESCAPE,3)
	a.open_region(f,"village")
	r.place(a.SHOPS[1][1])
	var before:int=f.item_count("feed")
	await r.wait_frames(6)
	await r.press(KEY_E,9)
	for i in 3:await r.press(KEY_RIGHT,3)
	await r.press(KEY_ENTER,9)
	await r.press(KEY_ENTER,16)
	r.verify(f.item_count("feed")==before+4,"철물점에서 사료 네 봉지 구매")
	await r.press(KEY_ESCAPE,3)
	await r.press(KEY_ESCAPE,3)
	if not await herd._manage(r,"coop"):return
	var panel=r.world.ranch_view
	for j in 4:
		var id:int=f.Housing.SPECS.coop.targets[j]
		if not f.animal_owned(id) and f.housing_count("coop")>=f.housing_capacity("coop"):
			# The yard only has space for two birds. Moving the enclosure closes
			# the management panel, so revisit the new gate before stocking it.
			var old_gate:Vector2=r.world._ranch_entrance("coop")
			var paid:int=f.coins
			var wood:int=f.item_count("wood")
			var fee:int=f.buildings.charge("coop",true)
			await herd._button(r,panel._build)
			r.verify(not panel.visible and f.housing_level("coop")==2 and r.world._ranch_entrance("coop")!=old_gate,"두 마리와 함께 동쪽 목장으로 닭장 이전")
			r.verify(f.coins==paid-fee and f.item_count("wood")==wood-f.Housing.SPECS.coop.upgrade_wood,"닭장 확장 공사비와 목재 확인")
			await r.wait_frames(12)
			if not await herd._manage(r,"coop"):return
			await herd._button(r,panel._build)
			r.verify(f.buildings.reinforced and not f.buildings.torn,"이전한 닭장의 철망 보강")
		var row:Dictionary=panel._rows[j]
		if not f.animal_owned(id):await herd._button(r,row.buy)
		if f.animal_state(id)==f.CowState.HUNGRY:await herd._button(r,row.feed)
	r.verify(f.housing_count("coop")==4,"토종닭과 오리, 오골계와 꿩")
	await r.press(KEY_V,11)
	r.verify(r.world.ranch_visit.visible and r.world.ranch_visit.occupants.size()==4,"네 마리와 닭장 산책")
	await r.walk(KEY_UP,12)
	await r.wait_frames(8)

func bus(r)->void:
	var a=r.area
	var f=r.farm
	a.open_region(f,"village")
	r.place(D.STOPS[0])
	await r.wait_frames(7)
	var before:int=f.coins
	await r.press(KEY_E,15)
	r.verify(a.transport.page=="bus","정류장에서 마을버스 탑승")
	await r.press(KEY_2,56)
	r.verify(a.avatar.distance_to(D.STOPS[1])<6 and f.coins==before,"오일장 무료 버스로 중앙시장 도착")
	r.place(a.SHOPS[3][1]+Vector2(14,0))
	await r.wait_frames(9)
	await r.press(KEY_F,14)
	var stall=r.world.stall
	r.verify(stall.visible,"내 좌판을 펴는 날")
	if not stall.visible:return
	var item:String=stall.selected_id()
	var held:int=f.item_count(item)
	await r.press(KEY_ENTER,9)
	await r.press(KEY_LEFT,5)
	await r.press(KEY_ENTER,21)
	r.verify(f.coins==before+f.stall_prices().get(item,0) and f.item_count(item)==held-1,"내 좌판에서 한 개 팔기 · "+item)

func kitchen(r)->void:
	var a=r.area
	var m=a.kitchen_day
	a.open_region(r.farm,"village")
	r.place(a.SHOPS[3][1])
	await r.wait_frames(8)
	await r.press(KEY_B,12)
	r.verify(m.visible and a.market_day(),"오일장 장터 부엌")
	if not m.visible:return
	await r.press(KEY_3,11)
	await r.press(KEY_ENTER,12)
	for j in 6:await r.press(KEY_LEFT if j%2==0 else KEY_RIGHT,7)
	r.verify(m.phase==m.FINISH and m._earned,"메밀 반죽 밀기")
	await r.wait_frames(22)
