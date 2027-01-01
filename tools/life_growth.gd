extends RefCounted
## Year three land purchase. Run play, harvest and (optionally) enterprise
## at least a week apart, with harvest on a five-day market day.
const D=preload("res://scripts/district.gd")

func _click(r,button:Button)->void:
	var p:Vector2=button.get_global_transform_with_canvas()*(button.size*0.5)
	for pressed in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=p
		event.global_position=p
		event.pressed=pressed
		r.root.push_input(event,true)
		await r.wait_frames(1)

func _shiitake(r,plant:bool)->void:
	var f=r.farm
	var book=r.world.book
	var stock:int=f.item_count("shiitake")
	await r.press(KEY_J,12)
	if book.visible:
		await _click(r,book._tab_buttons[6])
		await r.wait_frames(15)
		for button in book._content.find_children("*","Button",true,false):
			if button.text==("버섯 심기" if plant else "수확하기"):
				await _click(r,button)
				break
		await r.wait_frames(20)
		await r.press(KEY_J,6)
	if plant:r.verify(f.mushroom_day==f.day,"원목에 표고 종균 심기")
	else:r.verify(f.item_count("shiitake")==stock+2,"표고버섯 수확")

func _stall(r)->void:
	var a=r.area
	var f=r.farm
	if not a.open_region(f,"village"):return
	r.place(a.SHOPS[3][1]+Vector2(14,0))
	await r.wait_frames(16)
	await r.press(KEY_F,18)
	var stall=r.world.stall
	r.verify(stall.visible,"중앙시장 · 내 좌판 열기")
	if stall.visible:
		var target:int=stall._goods.find("shiitake")
		for i in maxi(0,target):await r.press(KEY_DOWN,3)
		var id:String=stall.selected_id()
		if id!="":
			var before:int=f.coins
			var qty:int=f.item_count(id)
			await r.press(KEY_END,8)
			await r.press(KEY_ENTER,14)
			await r.press(KEY_LEFT,9)
			await r.press(KEY_ENTER,25)
			r.verify(f.coins==before+qty*f.stall_prices()[id] and f.item_count(id)==0,"오일장 웃돈 20% · "+id)
		await r.press(KEY_ESCAPE,6)
	await r.press(KEY_ESCAPE,5)
	r.verify(not a.visible,"장터에서 귀가")

func _land(r,tier:int)->void:
	var a=r.area
	var f=r.farm
	var field=f.coop.field
	if not a.open_region(f,"westfield"):return
	r.place(D.entrance(D.SITES[5])+Vector2(18,0))
	await r.wait_frames(16)
	await r.press(KEY_E,19)
	r.verify(a.estate.visible and a.estate.index==5,"서쪽 농지 방문")
	if f.coop.stage(5)==0 and f.coop.rows(f)[5].can_upgrade:
		var cash:int=f.coins
		var quoted:int=f.coop.rows(f)[5].price
		await r.press(KEY_U,20)
		await r.press(KEY_ENTER,21)
		r.verify(f.coop.stage(5)==1 and cash-f.coins==quoted,"이장님의 땅 인수")
	if f.coop.stage(5)>0:
		if f.coop.rows(f)[5].can_act:
			await r.press(KEY_SPACE,11)
			await r.press(KEY_SPACE,16)
		if f.coop.rows(f)[5].can_upgrade and f.coop.stage(5)<=tier:
			await r.press(KEY_U,17)
			await r.press(KEY_ENTER,18)
			r.verify(f.coop.stage(5)>1,"고랭지 농지 확장")
		await r.press(KEY_TAB,17)
		r.verify(a.estate.large,"큰밭 열기")
		if field.ready(f):
			var old:int=field.cycles
			await r.press(KEY_SPACE,23)
			r.verify(field.cycles==old+1,"큰밭 수확 · "+str(field.cycles)+"회")
		if not field.planted():
			var info:Dictionary=field.info(f)
			var cash:int=f.coins
			await r.press(KEY_SPACE,15)
			await r.press(KEY_ENTER,23)
			r.verify(field.planted() and f.coins==cash-info.cost and field.size_tier==tier,info.name+" · "+str(info.size)+"포기 일괄 파종")
		await r.press(KEY_ESCAPE,6)
	await r.press(KEY_ESCAPE,5)
	await r.press(KEY_ESCAPE,4)
	r.verify(not a.visible,"농지에서 귀가")

func play(r)->void:
	await r.press(KEY_O,13)
	await r.press(KEY_1,10)
	if r.farm.life.active!="farm":await r.press(KEY_ENTER,20)
	r.verify(r.world.skills_view.visible and r.farm.life.active=="farm","밭일 요령 적용")
	await r.press(KEY_ESCAPE,5)
	await _shiitake(r,true)
	await _land(r,1)

func harvest(r)->void:
	await _land(r,2)
	await _shiitake(r,false)
	await _stall(r)

func enterprise(r)->void:
	await _land(r,3 if r.farm.item_count("iron")>=2 or r.farm.coop.stage(5)>=3 else 2)

func ship(r)->void:
	var f=r.farm
	var a=r.area
	var info:Dictionary=f.coop.field.info(f)
	if not info.can_ship or not a.open_region(f,"westfield"):return
	r.place(D.entrance(D.SITES[5])+Vector2(18,0))
	await r.wait_frames(13)
	await r.press(KEY_E,12)
	await r.press(KEY_TAB,16)
	var cash:int=f.coins
	await r.press(KEY_F,22)
	await r.press(KEY_ENTER,28)
	r.verify(f.coins==cash+info.delivery and not f.coop.field.planted(),"기업농 · 일괄 납품")
	for i in 3:await r.press(KEY_ESCAPE,5)
	r.verify(not a.visible,"납품 후 귀가")
