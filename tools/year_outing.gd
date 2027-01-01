extends RefCounted
## The farm, calendar and weather belong to the caller. N opens a real outing,
## including the persistent snowman. All actions are ordinary player inputs.
func play(r, season:int)->void:
	var out = r.world.outing
	await r.press(KEY_N,12)
	r.verify(out.visible and not out.preview and out.quarter==season,"실제 농장 나들이 %d"%season)
	if not out.visible:return
	match season:
		0:
			await _walk(r,KEY_D,14)
			await r.press(KEY_SPACE,31)
			r.verify(out.orchard.attraction>0.9,"꽃나무 아래 나비")
			r.key(KEY_A,true)
			await r.wait_frames(14)
			await r.press(KEY_SPACE,16)
			r.key(KEY_A,false)
			await r.wait_frames(23)
			await _walk(r,KEY_D,15)
			await r.press(KEY_SPACE,32)
		1:
			for i in 2:await r.press(KEY_SPACE,17)
			await r.press(KEY_F,12)
			await r.press(KEY_SPACE,38)
			r.verify(out.creek.skips==2 and not out.creek.flying,"물수제비 두 번")
			await r.press(KEY_SPACE)
			for i in 72:
				if not out.creek.flying:break
				if out.creek.skip_window():await r.press(KEY_SPACE)
				else:await r.wait_frames(1)
			r.verify(out.creek.skips==6 and not out.creek.flying,"물수제비 여섯 번")
			await r.wait_frames(20)
		2:
			await _walk(r,KEY_A,17)
			await r.press(KEY_SPACE,44)
			r.verify(out.orchard.chip_end>0.0,"낙엽 속 다람쥐")
			await _walk(r,KEY_D,35)
			await r.press(KEY_SPACE,52)
		3:
			for i in 3:await r.press(KEY_SPACE,18)
			await r.press(KEY_SPACE,14)
			r.verify(r.farm.snowman_stage==3,"양은 냄비 눈사람")
			await r.press(KEY_F,6)
			await r.press(KEY_SPACE,28)
			await _walk(r,KEY_S,15)
			await _walk(r,KEY_D,8)
			await r.press(KEY_SPACE,25)
			await _walk(r,KEY_A,13)
			await r.press(KEY_SPACE,22)
			r.verify(out.snow.dodges>=1 and out.snow.hits>=2,"눈싸움 명중과 회피")
	await r.press(KEY_ESCAPE,5)
	r.verify(not out.visible,"농장으로 돌아오기")

func _walk(r,k:int,n:int)->void:
	r.key(k,true)
	await r.wait_frames(n)
	r.key(k,false)

## Orchard, henhouse and woodlot. Location cuts use the same travel staging
## as the rest of the year. Inventory changes only through normal interactions.
func homestead(r)->void:
	var path=preload("res://tools/year_farm.gd").new()
	var f=r.farm
	var summer:bool=f._season_index()==1
	var fruit:="peach" if summer else "apple"
	var picked:int=f.item_count(fruit)
	var tree:Vector2=f.fields.trees[1 if summer else 0].at
	r.place(r.world.START_POSITION if summer else Vector2(182,268))
	await r.wait_frames(9)
	for i in 2:await r.press(KEY_EQUAL,4)
	if not summer:
		# Come up on the west side so the well stays on our right.
		await path._walk(r,Vector2(182,201))
	await path._walk(r,tree+Vector2(0,20))
	await r.press(KEY_E,25)
	r.verify(f.item_count(fruit)==picked+2,"여름 복숭아 수확" if summer else "가을 사과 수확")

	# Enter through the small run's south opening. The bird is at the
	# left nest. No barn, upgrade or extra animal is assumed.
	r.place(Vector2(f.FarmBuildings.COURT.x,339))
	await r.wait_frames(6)
	await path._walk(r,f.FarmBuildings.COURT)
	await r.press(KEY_V,14)
	var v=r.world.ranch_visit
	r.verify(v.visible and v.house_id=="coop","마당 닭장에 들어가기")
	if v.visible:
		path._move(KEY_A,true)
		await r.wait_frames(7)
		path._move(KEY_A,false)
		await r.wait_frames(5)
		r.verify(v.nearest()==0,"암탉 곁에 도착")
		if f.harvest_ready(12):
			var eggs:int=f.item_count("egg")
			await r.press(KEY_E,23)
			r.verify(f.item_count("egg")>eggs,"달걀을 바구니에 담기")
		if f.animal_state(12)==f.CowState.HUNGRY and f.item_count("feed")>0:
			var feed:int=f.item_count("feed")
			await r.press(KEY_E,23)
			r.verify(f.item_count("feed")==feed-1 and f.animal_state(12)==f.CowState.PROCESSING,"암탉 모이 주기")
		await r.press(KEY_ESCAPE,6)

	# The second planting site uses one sapling. Its own wood and the
	# chicken's manure cover the autumn compost cycle.
	r.place(r.world.Courtyard.GATE+Vector2(0,21))
	await r.wait_frames(6)
	await path._walk(r,Vector2(490,470))
	if summer:
		await r.press(KEY_8,5)
		await r.press(KEY_R,19)
		r.verify(f.tree_states[1]==f.TreeState.GROWING,"여름 묘목 심기")
	else:
		var wood:int=f.item_count("wood")
		await r.press(KEY_7,5)
		await r.press(KEY_R,18)
		r.verify(f.item_count("wood")>=wood+2,"가을 목재 수확")
		# Cut to the path beside the woodpile, then follow it to the bin.
		var bin:Vector2=r.world.COMPOST
		r.place(Vector2(-27,160))
		await r.wait_frames(9)
		await path._walk(r,Vector2(bin.x,70))
		await path._walk(r,bin)
		r.verify(r.world._target()==10,"북서쪽 퇴비통")
		await r.press(KEY_1,4)
		if not f.compost_built:await r.press(KEY_E,19)
		r.verify(f.compost_built,"나무를 잘라 퇴비통 만들기")
		var compost:int=f.item_count("compost")
		await r.press(KEY_E,20)
		r.verify(f.item_count("compost")>compost,"닭장에서 가져온 분뇨로 퇴비 만들기")
	for i in 2:await r.press(KEY_MINUS,4)
	await r.press(KEY_1,4)
	r.verify(not r.world._modal_open() and not f.rider.mounted,"농장 일과 마치기")
