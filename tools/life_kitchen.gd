extends RefCounted
## Three stops at the end of winter. Harvest, meals & crafting use real
## controls. The two date cuts are relative to preserve rehearsal saves.

func _activate(r,b:Button,n:int)->void:
	r.verify(b.is_visible_in_tree() and not b.disabled,"수첩 · "+b.text)
	if b.disabled or not b.is_visible_in_tree():return
	b.grab_focus()
	await r.wait_frames(8)
	await r.press(KEY_ENTER,n)

func _workshop(r,plant:bool)->void:
	var b=r.world.book
	var f=r.farm
	var old:int=f.item_count("shiitake")
	await r.press(KEY_J,13)
	await _activate(r,b._tab_buttons[6],11)
	var label:="버섯 심기" if plant else "수확하기"
	for button in b._content.find_children("*","Button",true,false):
		if button.text==label:
			await _activate(r,button,17)
			break
	if plant:
		r.verify(f.mushroom_day==f.day,"원목에 버섯 심기")
		if f.can_forge("prism_pick"):
			for button in b._content.find_children("*","Button",true,false):
				if button.text!="제작" or button.disabled:continue
				var pick:=false
				for row_label in button.get_parent().find_children("*","Label",true,false):
					if "무지개 곡괭이" in row_label.text:pick=true
				if pick:
					await _activate(r,button,22)
					break
			r.verify(f.item_count("prism_pick")==1,"무지개 곡괭이 제작")
	else:r.verify(f.item_count("shiitake")==old+2,"사흘 뒤 표고 두 송이")
	await r.press(KEY_J,6)

func _meal(r,id:String)->void:
	var f=r.farm
	var p=r.world.porch
	r.place(r.world.SLEEP)
	await r.wait_frames(8)
	await r.press(KEY_Y,21)
	await r.press(KEY_F,9)
	r.verify(p.visible and p.dishes.has(id),"저장 재료로 차린 밥상 "+id)
	if not p.visible:return
	if p.dishes.has(id):
		var pos:int=p.dishes.find(id)
		var step:int=KEY_LEFT if pos>p.dishes.size()/2 else KEY_RIGHT
		for i in p.dishes.size():
			if p.dish==id:break
			await r.press(step,4)
		await r.wait_frames(12)
		await r.press(KEY_SPACE,21)
		r.verify(p.phase==p.CUT,"재료 손질")
		await r.press(KEY_SPACE,31)
		for frame in 30:
			if p.since>1.36:break
			await r.wait_frames(1)
		r.verify(p.phase==p.SIMMER and p.since>=1.35,"불을 지피고 끓이기")
		await r.press(KEY_SPACE,32)
		r.verify(p.phase==p.SERVED and f.item_count(id)>0 and id in f.kitchen.discovered(),"요리 발견 "+id)
		var before:int=f.vitals.stamina
		await r.press(KEY_SPACE,27)
		r.verify(p.phase==p.FULL and f.item_count(id)==0 and f.vitals.stamina>before,"기력 회복 "+p.reply)
	await r.press(KEY_Y,7)

func play(r)->void:
	var f=r.farm
	var day:int=f.day
	r.place(r.world.SLEEP)
	await r.wait_frames(9)
	await _workshop(r,true)
	r.date(day+3,1040)
	r.place(r.world.COMPOST+Vector2(11,5))
	await r.wait_frames(8)
	await r.press(KEY_E,14)
	await _workshop(r,false)
	await _meal(r,"cook_shiitake_rice")
	r.date(day+5,540)
	if not f.fields.wild.is_empty():
		r.place(f.fields.wild.front()+Vector2(0,16))
		await r.press(KEY_7,8)
		await r.press(KEY_R,16)
		await r.press(KEY_1,4)
	if f.vitals.stamina==f.vitals.max_stamina:
		r.place(r.world.COMPOST+Vector2(11,5))
		await r.press(KEY_E,14)
	await _meal(r,"cook_ginseng_tea" if f.item_count("old_ginseng")>0 else "cook_corn_tea")
