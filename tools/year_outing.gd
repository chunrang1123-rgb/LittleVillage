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

## A pair of saplings planted during summer supplies the timber for the
## compost bin and the barn later on. The normal clock grows both trees.
func homestead(r)->void:
	var path=preload("res://tools/year_farm.gd").new()
	var f=r.farm
	var summer:bool=f._season_index()==1
	r.place(Vector2(372,312) if summer else Vector2(558,475))
	await r.wait_frames(9)
	for i in 2:await r.press(KEY_EQUAL,4)
	if summer:
		await path._walk(r,Vector2(372,379))
		await path._walk(r,Vector2(406,469))
		await r.press(KEY_8,6)
		await r.press(KEY_R,19)
		await path._walk(r,Vector2(491,470))
		await r.press(KEY_R,19)
		r.verify(f.tree_states==[f.TreeState.GROWING,f.TreeState.GROWING],"여름 묘목 두 그루")
	else:
		var wood:int=f.item_count("wood")
		await path._walk(r,Vector2(530,470))
		await r.press(KEY_7,5)
		await r.press(KEY_R,15)
		await path._walk(r,Vector2(444,470))
		await r.press(KEY_R,15)
		r.verify(f.item_count("wood")>=wood+4,"가을 목재 수확")
		await path._walk(r,Vector2(353,470))
		await r.press(KEY_1,4)
		await r.press(KEY_E,19)
		r.verify(f.compost_built,"목재로 퇴비통 만들기")
	await r.press(KEY_Z,5)
	await path._walk(r,Vector2(643,485))
	await path._walk(r,Vector2(744,501))
	await path._walk(r,Vector2(852,514))
	await r.press(KEY_Z,4)
	if summer:
		await path._walk(r,Vector2(863,555))
		await r.press(KEY_V,16)
		var v=r.world.ranch_visit
		r.verify(v.visible and v.house_id=="cow","여름 우사 입장")
		if v.visible:
			path._move(KEY_A,true)
			path._move(KEY_W,true)
			await r.wait_frames(6)
			path._move(KEY_W,false)
			await r.wait_frames(11)
			path._move(KEY_A,false)
			await r.wait_frames(11)
			r.verify(v.nearest()==0,"젖소 곁에 도착")
			await r.press(KEY_ESCAPE,6)
	else:
		await r.press(KEY_E,19)
		r.verify(f.barn_upgraded,"목재로 우사 보강")
		await r.press(KEY_H,18)
		await r.press(KEY_H,10)
		r.verify(f.rider.mounted,"첫 조랑말 탑승")
		path._move(KEY_A,true)
		await r.wait_frames(21)
		path._move(KEY_A,false)
		await r.press(KEY_H,8)
	for i in 2:await r.press(KEY_MINUS,4)
	await r.press(KEY_1,4)
	r.verify(not r.world._modal_open() and not f.rider.mounted,"마당으로 돌아오기")
