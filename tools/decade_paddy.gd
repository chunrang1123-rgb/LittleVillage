extends RefCounted
## Sixth year's rice field. The farm keeps running between visits. Close the
## work screen every time before an ordinary night, including festival days.
const BASE:=560

func _enter(r,frames:=8)->void:
	await r.press(KEY_F6,frames)
	r.verify(r.world.paddy_view.visible,"논에 도착")

func _leave(r)->void:
	await r.press(KEY_ESCAPE,2)
	r.verify(not r.world.paddy_view.visible,"논에서 귀가")

func _rows(r)->void:
	await r.press(KEY_SPACE,7)
	r.verify(r.world.paddy_view.work,"고랑에 들어서기")
	for k in [KEY_RIGHT,KEY_LEFT,KEY_RIGHT,KEY_LEFT]:
		await r.press(k,6)
	await r.wait_frames(8)
	r.verify(not r.world.paddy_view.work,"네 고랑 마치기")

func _gate(r,setting:int)->void:
	var rice=r.farm.paddy
	rice.change(r.farm,setting)
	r.verify(rice.gate==setting,"수문 조절 · "+rice.GATES[setting])

func season(r,growth)->void:
	var rice=r.farm.paddy
	growth._advance(r,BASE+3)
	print("MARK ",Engine.get_process_frames()," 6년 차  ·  논을 갈고 못자리에 볍씨를 뿌리다")
	await _enter(r,12)
	await r.press(KEY_SPACE,6)
	await r.walk(KEY_SPACE,38)
	await r.wait_frames(5)
	r.verify(rice.tilled,"봄 논갈이")
	await r.press(KEY_SPACE,7)
	for k in [KEY_1,KEY_2,KEY_3,KEY_4]:await r.press(k,7)
	r.verify(rice.stage==rice.TRAY,"새벽쌀 못자리")
	await _leave(r)
	growth._advance(r,BASE+10)
	await _enter(r)
	await r.press(KEY_SPACE,6)
	for k in [KEY_RIGHT,KEY_DOWN,KEY_LEFT,KEY_UP]:await r.press(k,7)
	r.verify(rice.leveled,"써레로 논 고르기")
	await _leave(r)
	growth._advance(r,BASE+13)
	print("MARK ",Engine.get_process_frames()," 6년 차  ·  모내기를 마치고 오리를 풀다")
	await _enter(r)
	await _rows(r)
	r.verify(rice.stage==rice.PLANTED,"모내기")
	await _leave(r)
	growth._advance(r,BASE+18)
	await _enter(r,9)
	await r.press(KEY_C,11)
	await r.press(KEY_2,8)
	for i in 3:await r.press(KEY_SPACE,9)
	r.verify(rice.ducks,"논에 오리 풀기")
	await r.wait_frames(12)
	await _leave(r)
	growth._advance(r,BASE+30)
	_gate(r,0)
	growth._advance(r,BASE+38)
	_gate(r,2)
	r.verify(not rice.ducks,"이삭이 팬 뒤 오리 귀환")
	growth._advance(r,BASE+41)
	await _enter(r)
	await r.press(KEY_C,12)
	await r.press(KEY_1,9)
	for i in 6:
		if r.world.paddy_view.jobs.targets&(1<<i):await r.press(KEY_1+i,8)
	r.verify(rice.care==3,"먹노린재를 찾아내다")
	await _leave(r)

func harvest(r)->void:
	var rice=r.farm.paddy
	r.date(BASE+55,540)
	_gate(r,0)
	r.date(BASE+61,540)
	print("MARK ",Engine.get_process_frames()," 6년 차  ·  새벽쌀을 거둬 솥밥을 짓고 장에 내다")
	await _enter(r,14)
	await _rows(r)
	r.verify(rice.bundled,"벼 베기")
	await r.press(KEY_SPACE,7)
	for i in 6:await r.press(KEY_LEFT if i%2==0 else KEY_RIGHT,5)
	await r.wait_frames(13)
	r.verify(rice.stage==rice.STUBBLE and rice.premium>0,"탈곡한 특등미")
	await r.press(KEY_B,9)
	await r.press(KEY_ENTER,15)
	r.verify(rice.premium==rice.previous-1,"햅쌀로 지은 솥밥")
	await _leave(r)
	r.verify(r.area.open_region(r.farm,"village"),"햅쌀을 들고 마을로")
	r.place(r.area.SHOPS[0][1])
	await r.wait_frames(10)
	await r.press(KEY_E,13)
	var due:int=rice.proceeds()
	var before:int=r.farm.coins
	await r.press(KEY_P,23)
	r.verify(due>0 and r.farm.coins==before+due and rice.proceeds()==0,"햅쌀 출하 대금 확인")
	await r.press(KEY_ESCAPE,3)
	await r.press(KEY_ESCAPE,3)
	r.place(r.world.START_POSITION)
	r.verify(not r.world._modal_open(),"가을 수확을 마치고 귀가")
