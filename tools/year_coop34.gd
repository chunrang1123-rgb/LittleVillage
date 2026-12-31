extends RefCounted
## Input-only ranch chapters for a 15 fps replay. The caller owns travel cuts,
## the calendar and the resources. Uses the on-screen construction controls.
var movement:=preload("res://tools/year_farm.gd").new()

func _open(r,id:String)->bool:
	var w=r.world
	r.place(w._ranch_entrance(id)+Vector2(0,13))
	await r.wait_frames(14)
	await r.press(KEY_E,11)
	var ok:bool=w.ranch_view.visible and w.ranch_view.house_id==id
	r.verify(ok,"축사 관리 "+id)
	return ok

func _click(r,b:Button)->void:
	r.verify(b.is_visible_in_tree() and not b.disabled,b.text)
	if not b.is_visible_in_tree() or b.disabled:return
	b.grab_focus()
	await r.wait_frames(5)
	await r.press(KEY_ENTER,12)

func play(r)->void:
	var f=r.farm
	var w=r.world
	var panel=w.ranch_view
	r.verify(f.buildings.in_yard(f) and not f.housing_built("coop"),"마당 안 닭장 부지")
	if not await _open(r,"coop"):return
	await _click(r,panel._build)
	r.verify(f.housing_capacity("coop")==2,"작은 닭장")
	await r.press(KEY_ESCAPE,18)
	if not await _open(r,"coop"):return
	for i in 2:await _click(r,panel._rows[0].buy)
	r.verify(f.animal_count(12)==2,"토종닭 두 마리")
	await r.press(KEY_ESCAPE,25)
	if not await _open(r,"coop"):return
	await _click(r,panel._build)
	r.verify(f.housing_level("coop")==2 and not f.buildings.in_yard(f) and f.housing_count("coop")==2,"마당 밖으로 닭장 이전")
	if panel.visible:await r.press(KEY_ESCAPE,5)
	await r.wait_frames(12)
	r.place(w._ranch_entrance("coop")+Vector2(0,8))
	await r.wait_frames(27)
	await r.press(KEY_V,31)
	r.verify(w.ranch_visit.visible and w.ranch_visit.occupants.size()==2,"새 보금자리")
	if w.ranch_visit.visible:await r.press(KEY_ESCAPE,5)

func _approach(r,i:int)->void:
	var v=r.world.ranch_visit
	var pressed:=[]
	for n in 58:
		var diff:Vector2=v.approach(i)-v.avatar
		if diff.length()<15:break
		var dest:=[]
		if absf(diff.x)>9:dest.append(KEY_A if diff.x<0 else KEY_D)
		if absf(diff.y)>9:dest.append(KEY_W if diff.y<0 else KEY_S)
		for key in pressed:
			if key not in dest:movement._move(key,false)
		for key in dest:
			if key not in pressed:movement._move(key,true)
		pressed=dest
		await r.wait_frames(1)
	for key in pressed:movement._move(key,false)
	await r.wait_frames(3)
	r.verify(v.nearest()==i,"가축에게 다가가기")
	await r.press(KEY_E,19)
	r.verify(v.cared==i,"개별 돌봄 "+v.notice)

func feed(r)->void:
	var f=r.farm
	var panel=r.world.ranch_view
	if not await _open(r,"coop"):return
	if f.buildings.torn:
		await _click(r,panel._build)
		r.verify(not f.buildings.torn,"찢어진 철망 수리")
	await _click(r,panel._rows[0].feed)
	r.verify(f.animal_state(12)==1,"두 마리 사료 주기")
	await r.press(KEY_ESCAPE,6)
	for t in [7,13]:
		var id:String=f.Housing.group_for(t)
		if not await _open(r,id):return
		if not f.housing_built(id):await _click(r,panel._build)
		if not f.animal_owned(t):await _click(r,panel._rows[0].buy)
		r.verify(f.animal_owned(t),"목장에 입주 "+f.Housing.NAMES[t])
		await r.press(KEY_V,12)
		var v=r.world.ranch_visit
		r.verify(v.visible and v.occupants.size()>=1,"축사 둘러보기 "+id)
		if v.visible:
			await _approach(r,0)
			r.verify(f.animal_state(t)==1,"먹이 주기 "+f.Housing.NAMES[t])
			await r.press(KEY_ESCAPE,6)

func collect(r)->void:
	var f=r.farm
	for t in [12,13,7]:
		var id:String=f.Housing.group_for(t)
		var item:String={7:"milk",12:"egg",13:"wool"}[t]
		var start:int=f.item_count(item)
		r.place(r.world._ranch_entrance(id)+Vector2(0,9))
		await r.wait_frames(11)
		await r.press(KEY_V,11)
		var v=r.world.ranch_visit
		r.verify(v.visible,"축사 안으로 "+id)
		if not v.visible:return
		for i in range(2 if t==12 else 1):await _approach(r,i)
		await r.press(KEY_ESCAPE,8)
		r.verify(f.item_count(item)>start,"축산물 얻기 "+item)
	if not f.barn_upgraded and f.item_count("wood")>=2 and f.vitals.stamina>=8:
		r.place(r.world.BARN_STATION)
		await r.wait_frames(12)
		await r.press(KEY_E,18)
		r.verify(f.barn_upgraded,"우사 보강")
		if not f.rider.owned:
			await r.press(KEY_H,16)
			await r.press(KEY_H,9)
			r.verify(f.rider.mounted,"첫 조랑말")
			movement._move(KEY_A,true)
			await r.wait_frames(13)
			movement._move(KEY_A,false)
			await r.wait_frames(4)
			await r.press(KEY_H,6)
