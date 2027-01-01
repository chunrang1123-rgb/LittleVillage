extends "res://tools/record_year.gd"
## Automated walk. Only skip the approach from the farmhouse to the mine.
## Find stairs along safe tiles and send the regular movement & action keys.
const STEPS:={Vector2i.RIGHT:KEY_RIGHT,Vector2i.DOWN:KEY_DOWN,Vector2i.UP:KEY_UP,Vector2i.LEFT:KEY_LEFT}
const SIGNS:={"R":KEY_RIGHT,"D":KEY_DOWN,"L":KEY_LEFT,"U":KEY_UP}
const ROUTES:=[
	["RRRRUU","RRRRRRUU","RRRRRDDDRRRR"],
	["LLLUUU","LLLLDDDLLLL","UUUULLLLLLLL"],
	["UUULLLLLL","RRRRRRUUU","RRRRRRDDDRRR"]]
var m
var view
func approach(what:String)->void:
	var q:=[m.pos]
	var prev:={m.pos:Vector2i.ZERO}
	var head:=0
	while head<q.size():
		var p:Vector2i=q[head]
		head+=1
		if m.tile(p)==what:
			var path:Array=[]
			while p!=m.pos:
				path.push_front(STEPS[p-prev[p]])
				p=prev[p]
			for k in path:
				if m.exited:return
				await press(k,2)
			await wait_frames(5)
			return
		for delta in STEPS:
			var next:Vector2i=p+delta
			if prev.has(next) or m.tile(next) in ["#","T"]:continue
			prev[next]=p
			q.append(next)
	verify(false,"통로 "+what)

func encounter()->void:
	var quarry:Dictionary=m.mobs[0]
	for attempt in 160:
		if quarry.hp<=0 or m.exited:break
		var here:Vector2i=m.pos
		var to:Vector2i=quarry.pos
		var marked:=false
		for mob in m.mobs:
			if mob.hp>0 and here in m.danger_cells(mob) and mob.charge>0 and mob.charge<.58:marked=true
		if marked:
			var best:=-1000
			var move_key:=0
			for delta in STEPS:
				var pt:Vector2i=here+delta
				if m.tile(pt) in ["#","T"]:continue
				var weight:int=10 if m.field_zone(pt) else 0
				if m._path(pt,to,3).y in [2,3]:weight+=10
				for mob in m.mobs:
					if mob.hp>0 and mob.pos.distance_to(pt)<1.5:weight-=10
					if mob.hp>0 and pt in m.danger_cells(mob) and mob.charge>0:weight-=20
				if weight>best:
					best=weight
					move_key=STEPS[delta]
			if move_key:
				await press(move_key,3)
				continue
		if here.distance_to(to)<=3 and m.field_zone(here) and m._path(here,to,3).y>=0:
			if m.cooldown>0:await wait_frames(1)
			else:await press(KEY_Q if farm.vitals.mana>=8 else KEY_SPACE,4)
		else:
			var q:=[here]
			var ij:={here:0}
			var idx:=0
			while idx<q.size():
				var pt:Vector2i=q[idx]
				idx+=1
				if pt==to:break
				for offset in STEPS:
					var next:Vector2i=pt+offset
					if ij.has(next) or m.tile(next) in ["#","T"]:continue
					ij[next]=STEPS[offset] if pt==here else ij[pt]
					q.append(next)
			if not ij.has(to) or ij[to]==0:break
			await press(ij[to],2)
	verify(quarry.hp==0,"실시간 전투  "+m.beast_name()+"  HP "+str(m.hp))
	await wait_frames(18)

func tour(i:int)->void:
	await approach("V")
	await press(KEY_E,27)
	verify(view.sightseeing and view.cave.index==i,view.cave.NAMES[i])
	for route in ROUTES[i]:
		for d in route:await press(SIGNS[d],3)
		await wait_frames(6)
		await press(KEY_E,36)
	verify(m.spots(i)==7 and view.cave.complete,"기록 "+str(m.survey))
	await press(KEY_ESCAPE,11)

func run()->void:
	seed(404)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	place(world.MINE_GATE+Vector2(0,24))
	m=farm.mine
	view=world.mine_view
	await wait_frames(20)
	await press(KEY_E,19)
	verify(view.visible,"광산 입장")
	if m.exited:
		await finish()
		return
	await press(KEY_V,38)
	await press(KEY_ESCAPE,6)
	for i in 9:
		verify(m.floor_index==i and not m.exited,"지하 %d층  체력 %d"%[i+1,m.hp])
		if m.exited or m.floor_index!=i:break
		if i in [3,4,5]:await tour(i-3)
		var sym:String=m.DROPS[i]
		var id:String=m.ORE[sym]
		var before:int=farm.item_count(id)
		var count:int=m.ore_yield(farm)
		await approach(sym)
		await wait_frames(5)
		await press(KEY_E,21)
		verify(farm.item_count(id)==before+count,"채굴 "+id+" "+str(count))
		if i==3:
			await press(KEY_K,10)
			await press(KEY_K,13)
		if i in [3,8]:await encounter()
		if i==7:await press(KEY_H,12)
		if m.exited:break
		if i<8:
			await approach("D")
			await press(KEY_E,15)
	verify(m.deepest==8 and m.survey==511 and not m.exited,"아홉 층과 아홉 관찰점")
	if not m.exited:
		await press(KEY_ESCAPE,14)
		place(world.MINE_GATE+Vector2(0,24))
		await press(KEY_E,10)
		await press(KEY_V,42)
		await press(KEY_ENTER,25)
		verify(m.floor_index==8 and m.tile(m.pos)=="S","승강기 귀환")
		await press(KEY_ESCAPE,14)
	var loaded=Farm.new()
	verify(loaded.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and loaded.mine.snapshot()==m.snapshot(),"탐방과 채굴 기록 저장 복원")
	await finish()
