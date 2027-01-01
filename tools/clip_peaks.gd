extends "res://tools/clip_under.gd"
## A continuous character. Walk the connecting floors without rendering
## them. No editing of lift progress, enemy HP, ore, or seals.
func skip_walk(marker:String,last:int=0)->Array:
	var q:=[m.pos]
	var prev:={m.pos:Vector2i.ZERO}
	var k:=0
	while k<q.size():
		var p:Vector2i=q[k]
		k+=1
		if m.tile(p)==marker:
			var path:Array=[]
			while p!=m.pos:
				path.push_front(p-prev[p])
				p=prev[p]
			while path.size()>last:
				m.move(path.pop_front())
			return path
		for delta in STEPS:
			var pt:Vector2i=p+delta
			if prev.has(pt) or m.tile(pt) in ["#","T"]:continue
			prev[pt]=p
			q.append(pt)
	verify(false,"길 없음 "+marker)
	return []

func landing(n:int)->void:
	var path:=skip_walk("D",7 if n==19 else 1)
	await wait_frames(11 if n==19 else 4)
	for d in path:await press(STEPS[d],2)
	await press(KEY_E,27 if n in [19,99] else 23)
	verify(m.floor_index==n-1 and m.special(),"특별층 "+m.title())

func show_floor(n:int)->void:
	while m.floor_index<n-2 and not m.exited:
		skip_walk("D")
		if m.tile(m.pos)!="D":return
		m.act(farm)
	await landing(n)
	var sym:String=m.rare_symbol()
	await press(KEY_DOWN,3)
	for i in 5:await press(KEY_RIGHT,3)
	await press(KEY_E,16)
	verify(m.crystals()==1,m.LABEL[sym]+" 채광")
	if n in [19,99]:
		await encounter()
	else:
		skip_walk(sym)
		await press(KEY_E,18)
	verify(m.pass_open() and not m.exited,"금빛 표식 활성화")
	if m.exited:return
	var terminal:="Z" if n==99 else "D"
	if n==99:
		await approach(terminal)
	elif n==19:
		var tail:=skip_walk(terminal,10)
		for delta in tail:await press(STEPS[delta],2)
	else:skip_walk(terminal)
	await wait_frames(8)
	var before:int=m.power_bonus()
	await press(KEY_E,44 if n==99 else (22 if n==19 else 22))
	verify(m.power_bonus()==before+2,"각인 +2  누적 "+str(m.power_bonus())+"  체력 "+str(m.hp))

func run()->void:
	seed(541)
	setup()
	farm.start_farm()
	farm.companion.adopt("dog")
	world._refresh_land()
	world.toolbelt_view.show()
	place(world.MINE_GATE+Vector2(0,24))
	m=farm.mine
	view=world.mine_view
	await wait_frames(18)
	await press(KEY_E,13)
	await press(KEY_K,2)
	await press(KEY_K,7)
	for up in [false,true]:
		if up:
			await press(KEY_V,21)
			await press(KEY_TAB,26)
			await press(KEY_ENTER,27)
			verify(m.sky and m.floor_index==0,"지상 설산")
		for n in [19,39,59,79,99]:
			if m.exited or failures:break
			if n==79:await press(KEY_H,8)
			await show_floor(n)
		if m.exited or failures:break
		await press(KEY_ESCAPE,14)
		if not up:
			next_day()
			place(world.MINE_GATE+Vector2(0,24))
			await press(KEY_E,10)
	verify(m.crowns==3 and m.power_bonus()==20,"두 길 10개 각인")
	var loaded=Farm.new()
	verify(loaded.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))) and loaded.mine.snapshot()==m.snapshot(),"두 봉우리 저장 복원")
	await finish()
