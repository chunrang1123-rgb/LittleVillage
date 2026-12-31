extends RefCounted
## Outdoor and underground trip. Use a fresh morning with room in the pack.
## On the 17th, weather and local time can unlock the seasonal root.
## Between outdoor shots only approach locations are staged. All gathering,
## dodging, ore, mine movement and boss rewards arrive through normal inputs.
const Trail=preload("res://scripts/trail_walk.gd")
const KEYS:={"w":KEY_W,"a":KEY_A,"s":KEY_S,"d":KEY_D}

func play(r)->void:
	var a=r.area
	var f=r.farm
	if f.rider.mounted:await r.press(KEY_H,6)
	var was_running:bool=f.rider.running
	if was_running:await r.press(KEY_Z,5)
	r.verify(a.open_region(f,"backmountain"),"산길로 나서기")
	if not a.visible:return
	r.place(a.GOBLIN-Vector2(87,0))
	await r.wait_frames(8)
	await r.walk(KEY_D,12)
	await r.press(KEY_E,39)
	r.verify(a._conversing=="goblin","산길에서 깨비와 인사")
	await r.walk(KEY_S,8)
	await r.walk(KEY_D,12)
	var crop:String=f.hillside_id()
	var held:int=f.item_count(crop)
	await r.wait_frames(5)
	await r.press(KEY_E,30)
	r.verify(f.item_count(crop)>held,"뒷산에서 "+f.HILLSIDE_NAMES[crop]+" 채집")
	await r.press(KEY_J,36)
	r.verify(a.tales.visible,"산길 이야기")
	await r.press(KEY_ESCAPE,5)
	await _field(r)
	r.place(a.GATES.backmountain[1][1]-Vector2(94,0))
	await r.walk(KEY_D,15)
	await r.wait_frames(7)
	await r.press(KEY_E,18)
	r.verify(a.id=="range","고갯마루를 넘어 깊은 산으로")
	if a.id=="range":
		await _mountain(r)
		await _approach(r,a.MINE)
		await r.press(KEY_E,18)
		r.verify(r.world.mine_view.visible,"산맥 깊은 갱도에 입장")
		if r.world.mine_view.visible:await _mine(r)
	if a.visible:await r.press(KEY_ESCAPE,5)
	if was_running:await r.press(KEY_Z,5)
	r.verify(not a.visible and not r.world.mine_view.visible,"채집물과 광물을 챙겨 귀가")

func _field(r)->void:
	var a=r.area
	var foe=a.wild
	var f=r.farm
	var supply:String=foe.LOOT[foe.index]
	var held:int=f.item_count(supply)
	var health:int=f.vitals.health
	r.place(foe.HOME-Vector2(110,0))
	await r.wait_frames(9)
	await r.walk(KEY_D,13)
	await r.wait_frames(6)
	await r.press(KEY_SPACE,3)
	r.verify(foe.active and foe.hp<foe.HEALTH[foe.index],"산짐승 조우 · "+foe.TITLE[foe.index])
	await r.walk(KEY_W,5)
	for i in 21:
		if foe.phase=="rest":break
		await r.wait_frames(1)
	r.verify(foe.phase=="rest" and health==f.vitals.health,"돌진을 옆으로 피하기")
	await r.press(KEY_Q,10)
	if foe.active:await r.press(KEY_SPACE,10)
	if foe.active:await r.press(KEY_Q,10)
	await r.wait_frames(24)
	r.verify(not foe.active and f.item_count(supply)>held and f.wild_days[0]==f.day,"산짐승을 돌려보내고 표고버섯 얻기")

func _approach(r,p:Vector2)->void:
	var a=r.area
	for k in [KEY_D,KEY_A,KEY_W,KEY_S]:
		var ray:Vector2={KEY_D:Vector2.LEFT,KEY_A:Vector2.RIGHT,KEY_W:Vector2.DOWN,KEY_S:Vector2.UP}[k]
		var clear:=true
		for step in range(1,19):
			if a.blocked(p+ray*step*5):
				clear=false
				break
		if clear:
			r.place(p+ray*90)
			await r.walk(k,13)
			await r.wait_frames(6)
			return
	r.place(p)
	await r.wait_frames(17)

func _mountain(r)->void:
	var f=r.farm
	var a=r.area
	await _approach(r,Trail.SHRINE)
	await r.press(KEY_E,48)
	r.verify(a.message.contains("17일"),"산신당의 쪽지 읽기")
	var n:=7 if f.trail._closed(a,7)=="" else 4
	if n==4 and f.trail._closed(a,4)!="":n=5
	if f.trail._closed(a,n)!="":n=0
	var item:String=f.trail._supply(a,n)
	var count:int=f.item_count(item)
	await _approach(r,Trail.STOPS.range[n][0])
	await r.press(KEY_E,42)
	r.verify(f.item_count(item)>count,"깊은 산에서 "+Trail._label(item)+" 찾기")

func _steps(r,keys:String)->void:
	for key in keys:await r.press(KEYS[key],5)

func _gather(r,item:String)->void:
	var held:int=r.farm.item_count(item)
	await r.press(KEY_E,24)
	r.verify(r.farm.item_count(item)>held,"광맥 채굴 "+item)

func _mine(r)->void:
	var f=r.farm
	var m=f.mine
	var v=r.world.mine_view
	await _steps(r,"ddd")
	await _gather(r,"copper")
	await _steps(r,"ddssddwwdddd")
	await _gather(r,"iron")
	await _steps(r,"dssddd")
	await _gather(r,"copper")
	var hp:int=m.hp
	await r.press(KEY_D,6)
	var foe:Dictionary=m.mobs[0]
	r.verify(foe.charge>0,"갱도에 나타난 바위령")
	await r.press(KEY_S,11)
	r.verify(foe.recover>0 and m.hp==hp,"잿빛 바위령의 일격 회피")
	await r.press(KEY_W,4)
	await r.press(KEY_SPACE,11)
	if foe.hp>0:await r.press(KEY_Q,12)
	if foe.hp>0:await r.press(KEY_SPACE,12)
	r.verify(foe.hp==0,"실시간 전투 승리")
	await r.wait_frames(16)
	await _steps(r,"aaaasssa")
	r.verify(m.pos==Vector2i(12,6),"봉인석 도착")
	await r.wait_frames(12)
	await r.press(KEY_E,51)
	r.verify(v._seal_open and not m.fighting,"어둑시니의 징조")
	await r.press(KEY_E,28)
	r.verify(m.fighting and m.turn==1,"자발적으로 봉인에 도전")
	var crystals:int=f.item_count("prism")
	if m.fighting:await r.press(KEY_1,25)
	if m.fighting:await r.press(KEY_2,25)
	if m.fighting:
		r.verify(m.empowered and m.turn==3,"강타를 막고 반격 준비")
		await r.press(KEY_5,35)
	if m.fighting:await r.press(KEY_1,26)
	r.verify(not m.fighting and f.item_count("prism")==crystals+1,"어둑시니 격파와 무지개 결정")
	if m.fighting:await r.press(KEY_4,10)
	await r.wait_frames(13)
	await r.press(KEY_ESCAPE,19)
