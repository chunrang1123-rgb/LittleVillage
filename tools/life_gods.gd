extends RefCounted
## Optional begin(r) one morning before life_wild. On the next morning,
## play(r) picks up the trial at the next boss. With no earlier visit,
## play starts at the shrine and clears the three seals on successive days.
const DESCEND:=["ddddssdddsddssddsd","ssdddwwddddsddwddd"]
const SEALS:=["ddddssdddsddssdd","ssssss","ddddssddwwdddddd"]
const KEYS:={"w":KEY_W,"a":KEY_A,"s":KEY_S,"d":KEY_D}
var walker:=preload("res://tools/year_farm.gd").new()

func _visit(r)->void:
	var w=r.world
	r.place(w.GUARDIAN_POINTS[1]+Vector2(13,-57))
	await walker._walk(r,w.GUARDIAN_POINTS[1]+Vector2(13,-8))
	await r.wait_frames(3)
	r.verify(w._target()==35,"서쪽 백호 수호석")
	await r.press(KEY_E,36)

func begin(r)->void:
	if r.farm.rider.mounted:await r.press(KEY_H,3)
	if r.farm.rider.running:await r.press(KEY_Z,3)
	await _visit(r)
	r.verify(r.farm.guardians.snapshot().trials.has("baekho"),"백호의 시련 시작")

func play(r)->void:
	var f=r.farm
	var g=f.guardians
	var w=r.world
	var running:bool=f.rider.running
	if f.rider.mounted:await r.press(KEY_H,3)
	if running:await r.press(KEY_Z,3)
	if not g.snapshot().trials.has("baekho"):
		await begin(r)
	var days:Array=g.snapshot().trials.get("baekho",{}).get("days",[])
	var start:int=days.size()
	var weapon:int=f.weapon
	for level in range(start,3):
		if level>start or (not days.is_empty() and days.back()==f.day):
			r.next_day()
			await r.wait_frames(5)
		await _fight(r,level,3 if start>0 else 2)
		var total:int=g.snapshot().trials.get("baekho",{}).get("days",[]).size()
		r.verify(total==level+1,"백호의 시련 %d일째"%(level+1))
	await _visit(r)
	r.verify(g.has_pet("baekho") and g.stage("baekho")==0,"아기 백호가 태어나는 날")
	await r.press(KEY_P,9)
	var panel=w.guardians_view
	r.verify(panel.visible,"나의 사방신")
	for i in 4:
		if panel.index==1:break
		await r.press(KEY_RIGHT,5)
	await r.press(KEY_ENTER,12)
	r.verify(g.active=="baekho" and g.attack_bonus()>0,"백호의 가호로 공격력 상승")
	await r.press(KEY_U,27)
	r.verify(g.xp("baekho")==2,"태어난 아기 백호와 첫 교감")
	await r.press(KEY_ESCAPE,7)
	if running:await r.press(KEY_Z,3)
	r.verify(not w._modal_open() and f.weapon==weapon,"원래 장비로 귀환")

func _steps(r,path:String,pace:int)->void:
	for k in path:await r.press(KEYS[k],pace)

func _fight(r,level:int,pace:int)->void:
	var w=r.world
	var f=r.farm
	var m=f.mine
	var v=w.mine_view
	var initial:int=f.weapon
	r.place(w.MINE_GATE+Vector2(-64,16))
	await walker._walk(r,w.MINE_GATE+Vector2(-7,16))
	await r.wait_frames(2)
	await r.press(KEY_E,5)
	r.verify(v.visible,"광산 입구")
	if not v.visible:return
	for i in level:
		await _steps(r,DESCEND[i],pace)
		await r.press(KEY_E,5)
		r.verify(m.floor_index==i+1,"갱도 지하 %d층"%(i+2))
	await _steps(r,SEALS[level],pace)
	r.verify(m.tile(m.pos)=="G" and m.floor_index==level,"봉인석 도착")
	if m.tile(m.pos)!="G":
		await r.press(KEY_ESCAPE,3)
		return
	for i in 4:
		if f.weapon==level+1:break
		await r.press(KEY_K,2)
	await r.press(KEY_E,27 if pace==2 else 38)
	r.verify(v._seal_open and not m.fighting,m.SEAL[level])
	var reward:String=m.CORE_IDS[level]
	var crystals:int=f.item_count("prism")
	var core:int=f.item_count(reward)
	var first:bool=m.core_available(f)
	await r.press(KEY_E,10)
	r.verify(m.fighting and m.turn==1,m.enemy_name()+" 맞서기 · "+f.Arms.NAMES[f.weapon])
	for i in 6:
		if not m.fighting:break
		var command:int=KEY_5
		if m.heavy_attack() and level!=1:command=KEY_2
		elif m.attack_power(f)>=m.enemy_hp or f.vitals.mana<m.SKILL_MANA:command=KEY_1
		await r.press(command,13 if pace==2 else 17)
	r.verify(not m.fighting and f.item_count("prism")==crystals+1,m.enemy_name()+" 격파")
	if first:r.verify(f.item_count(reward)==core+1,m.CORE_NAMES[level]+" 획득")
	if m.fighting:await r.press(KEY_4,3)
	await r.wait_frames(6)
	for i in 4:
		if f.weapon==initial:break
		await r.press(KEY_K,1)
	await r.press(KEY_ESCAPE,5)
