extends RefCounted
## One winter morning, following year_coop34. Eleven animals of ten species.
## The only cut in the clock is waiting for the milk and the truffles.
func _button(r,b:Button)->void:
	r.verify(b.is_visible_in_tree() and not b.disabled,b.text)
	if not b.is_visible_in_tree() or b.disabled:return
	b.grab_focus()
	await r.wait_frames(3)
	await r.press(KEY_ENTER,9)

func _manage(r,id:String)->bool:
	var w=r.world
	r.place(w._ranch_entrance(id)+Vector2(0,11))
	await r.wait_frames(8)
	await r.press(KEY_E,9)
	var ok:bool=w.ranch_view.visible and w.ranch_view.house_id==id
	r.verify(ok,"축사 관리 "+id)
	return ok

func _house(r,id:String)->void:
	var f=r.farm
	var panel=r.world.ranch_view
	if not await _manage(r,id):return
	if not f.housing_built(id):await _button(r,panel._build)
	if id=="coop":
		if f.buildings.torn:await _button(r,panel._build)
		if not f.buildings.reinforced:await _button(r,panel._build)
		r.verify(f.buildings.reinforced and not f.buildings.torn,"너구리를 막는 철망")
	var targets:Array=f.Housing.SPECS[id].targets
	for i in targets.size():
		var t:int=targets[i]
		var row:Dictionary=panel._rows[i]
		if not f.animal_owned(t):await _button(r,row.buy)
		if f.animal_state(t)==f.CowState.HUNGRY:await _button(r,row.feed)
		r.verify(f.animal_owned(t) and f.animal_state(t)!=f.CowState.HUNGRY,f.Housing.NAMES[t]+" 돌봄")
	await r.press(KEY_ESCAPE,16)

func _milk(r)->void:
	var f=r.farm
	var w=r.world
	r.place(w._ranch_entrance("cow")+Vector2(0,9))
	await r.wait_frames(11)
	var before:int=f.item_count("milk")
	var game=w.challenge
	await r.press(KEY_SPACE,11)
	r.verify(game.visible and game.kind=="animal" and w.challenge_target==7,"젖소 돌봄 리듬")
	if not game.visible:return
	for i in 3:
		var band:Vector2=game.target_band()
		r.key(KEY_SPACE,true)
		for frame in 29:
			if game.gauge>=(band.x+band.y)*0.5:break
			await r.wait_frames(1)
		r.key(KEY_SPACE,false)
		await r.wait_frames(7 if i<2 else 18)
	r.verify(not game.visible and game.score==3 and f.item_count("milk")>=before+3,"세 번 모두 성공 · 우유 보너스")

func _compost(r)->void:
	var f=r.farm
	var start:int=f.item_count("compost")
	r.place(r.world.COMPOST+Vector2(12,5))
	await r.wait_frames(9)
	if not f.compost_built:await r.press(KEY_E,16)
	r.verify(f.compost_built,"퇴비통")
	await r.press(KEY_E,23)
	r.verify(f.item_count("compost")==start+1,"분뇨로 퇴비 만들기")

func play(r)->void:
	var f=r.farm
	var day:int=f.day
	for id in ["cow","coop","grazing","rabbit","pig"]:
		await _house(r,id)
	var n:=0
	for t in f.Housing.PRICES:n+=f.animal_count(t)
	r.verify(n==11,"열 가지 가축 열한 마리")
	f.tick(150.0/f.GAME_MINUTES_PER_SECOND)
	r.verify(f.day==day and f.harvest_ready(7) and f.harvest_ready(18),"생산이 끝난 겨울 아침")
	if await _manage(r,"pig"):
		var before:int=f.item_count("truffle")
		await _button(r,r.world.ranch_view._rows[0].collect)
		r.verify(f.item_count("truffle")>before,"흑돼지가 찾은 송로버섯")
		await r.press(KEY_ESCAPE,9)
	await _milk(r)
	await _compost(r)
