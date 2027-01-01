extends RefCounted
## The day belongs to the shared decade recorder. Travel cuts put the player
## at trailheads. All catches, discoveries, damage and rewards are live.
const Trail=preload("res://scripts/trail_walk.gd")
const Book=preload("res://scripts/mountain_journal.gd")
const Snow=preload("res://tests/snow_demo.gd")
const Path=preload("res://tools/life_wild.gd")
const MENU:={
	2:"다람쥐가 지나간 솔숲",
	3:"달비연못에 드리운 낚싯줄",
	4:"물속에서 만난 이웃",
	5:"독사의 돌진과 산신당의 단서",
	6:"배를 타고 먼바다로",
	7:"갱등 너머의 바위령",
	8:"봉인석 속 어둑시니",
	9:"붉은 가마터의 불마노",
	10:"스키장과 솔비폭포의 겨울"
}
const STEP:={Vector2i.RIGHT:KEY_RIGHT,Vector2i.DOWN:KEY_DOWN,Vector2i.UP:KEY_UP,Vector2i.LEFT:KEY_LEFT}
var trail:=Path.new()

func play(r,year:int)->void:
	if not MENU.has(year):return
	var first:=Engine.get_process_frames()
	var f=r.farm
	var day:int=f.day
	var lens:float=r.area.lens
	var running:bool=f.rider.running
	if f.rider.mounted:await r.press(KEY_H,3)
	if running:await r.press(KEY_Z,2)
	var start:={2:514,3:630,4:807,5:544,6:485,10:626}
	if start.has(year) and f.minute_of_day<start[year]:r.date(f.day,start[year])
	print("MARK ",Engine.get_process_frames()," ",year,"년 차  ·  ",MENU[year])
	match year:
		2:await _woods(r)
		3:await _angling(r,false)
		4:await _dive(r)
		5:await _summit(r)
		6:await _angling(r,true)
		7,8,9:await _underground(r,year)
		10:
			await _ski(r)
			await _return(r)
			_open(r,"range",Vector2(1372,935),.92)
			await r.walk(KEY_RIGHT,13)
			await r.wait_frames(26)
	await _return(r)
	r.area.lens=lens
	if running and not f.rider.running:await r.press(KEY_Z,2)
	r.verify(f.day==day and not r.world._modal_open() and not r.area.visible,"당일 나들이를 마치고 귀가")
	print("ADVENTURE ",year," used ",Engine.get_process_frames()-first," frames   day ",f.day)

func _return(r)->void:
	for i in 6:
		if not r.area.visible and not r.world._modal_open():break
		await r.press(KEY_ESCAPE,3)

func _open(r,id:String,at:Vector2,size:float)->void:
	var ok:bool=r.area.open_region(r.farm,id)
	r.verify(ok,"나들이 "+id)
	if not ok:return
	r.area.lens=size
	r.place(at)

func _observe(r,index:int)->void:
	var w=r.area.wildlife
	await r.press(KEY_B,35)
	r.verify(w.page==index and r.farm.mountain_journal.entries.has(Book.IDS[index]),"관찰 수첩 · "+Book.NAMES[index])
	if w.page>=0:await r.press(KEY_B,7)

func _woods(r)->void:
	_open(r,"backmountain",Vector2(530,238),1.16)
	await r.wait_frames(8)
	await r.walk(KEY_RIGHT,6)
	await r.wait_frames(10)
	await _observe(r,1)
	# The chipmunk's trail leads to one of the seasonal gathering points.
	await trail._approach(r,Trail.STOPS.backmountain[0][0])
	var id:String=r.farm.trail._supply(r.area,0)
	var qty:int=r.farm.item_count(id)
	await r.press(KEY_E,24)
	r.verify(r.farm.item_count(id)>qty,"솔숲에서 "+Trail._label(id)+" 채집")

func _angling(r,boat:bool)->void:
	var a=r.area
	var f=r.farm
	var c=r.world.angling
	var before:int=f.coins
	var tickets:int=f.fishing.logbook.tickets
	var prior:int=f.fishing.remaining(f.day)
	if boat:
		_open(r,"coast",a.voyage.PORT,1.03)
		await r.wait_frames(10)
		await r.press(KEY_E,17)
		await r.press(KEY_ENTER,48)
		r.verify(a.voyage.mode=="boat","선착장에서 승선")
		await r.press(KEY_E,12)
	else:
		_open(r,"backmountain",Vector2(579,725),.89)
		await r.walk(KEY_RIGHT,16)
		await r.wait_frames(10)
		await r.press(KEY_F5,11)
	var site:="boat" if boat else "pond"
	r.verify(c.active and c.site_id==site and c.stage==c.Stage.READY,"낚시 준비 "+site)
	if not c.active:return
	var species:String=c._species
	var length:int=c.length_mm
	var qty:int=f.item_count(species)
	var freed:int=f.fishing.logbook.freed
	var release_:bool=c.Scale.release(species,length)
	await r.press(KEY_SPACE,2)
	for i in 85:
		if c.stage!=c.Stage.WAIT:break
		await r.wait_frames(1)
	await r.wait_frames(4)
	r.verify(c.stage==c.Stage.BITE,"초릿대가 흔들리면 챔질")
	if c.stage!=c.Stage.BITE:return
	r.key(KEY_SPACE,true)
	var hold:=true
	var react:=0
	for i in 220:
		if c.stage!=c.Stage.REEL:break
		if c.dart>0:
			react+=1
			if react>=4:
				var steer:int=KEY_LEFT if c.side<0 else KEY_RIGHT
				r.key(steer,true)
				r.key(steer,false)
				react=0
		if hold and (c.tension>.76 or c._lift>.85):
			r.key(KEY_SPACE,false)
			hold=false
		elif not hold and c.tension<.40 and c._lift<.18:
			r.key(KEY_SPACE,true)
			hold=true
		await r.wait_frames(1)
	if hold:r.key(KEY_SPACE,false)
	r.verify(c.stage==c.Stage.RESULT and c.outcome==1,"손맛 · "+species+" "+str(length)+" mm")
	await r.wait_frames(26)
	r.verify(f.item_count(species)==qty+int(not release_) and f.fishing.logbook.freed==freed+int(release_),"잡은 물고기의 보관 또는 방류")
	if boat:
		r.verify(f.coins==before-c.Scale.FEES[site] and f.fishing.logbook.tickets==tickets+1,"배낚시 이용권 정산")
	else:
		r.verify(f.coins==before and f.fishing.remaining(f.day)==prior-1,"연못 무료 낚시")

func _dive(r)->void:
	_open(r,"coast",r.area.FISHING.coast,1.06)
	await r.wait_frames(12)
	await r.press(KEY_V,15)
	var d=r.area.diving
	r.verify(d.visible and d._index==0,"잠수 준비")
	if not d.visible:return
	await r.walk(KEY_S,18)
	r.key(KEY_D,true)
	await r.walk(KEY_S,7)
	r.key(KEY_D,false)
	r.verify(d.nearby()==0,"산호초에 다가가기")
	await r.press(KEY_SPACE,15)
	r.verify(d.photos&1!=0,"수중 사진 촬영")
	r.key(KEY_A,true)
	await r.walk(KEY_W,8)
	r.key(KEY_A,false)
	r.key(KEY_W,true)
	await r.press(KEY_SHIFT,19)
	r.key(KEY_W,false)
	await r.wait_frames(14)
	r.verify(d.finished and d.paid and r.farm.dive_day==r.farm.day,"부표로 돌아와 탐사 종료")
	await r.press(KEY_B,22)
	r.verify(d.album and r.farm.dives.masks[0]&1!=0,"잠수 도감에 사진 기록")

func _summit(r)->void:
	_open(r,"backmountain",r.area.wild.HOME-Vector2(110,0),1.10)
	await trail._field(r)
	await _return(r)
	_open(r,"range",Trail.SHRINE,.96)
	await trail._approach(r,Trail.SHRINE)
	await r.press(KEY_E,30)
	r.verify(r.area.message.contains("17일"),"산신당의 쪽지 읽기")
	var n:=4 if r.farm.minute_of_day<717 else 5
	var id:String=r.farm.trail._supply(r.area,n)
	var qty:int=r.farm.item_count(id)
	await trail._approach(r,Trail.STOPS.range[n][0])
	await r.press(KEY_E,27)
	r.verify(r.farm.item_count(id)>qty,"깊은 산에서 "+Trail._label(id)+" 찾기")

func _ski(r)->void:
	var at:Vector2=r.farm.winter_log.SLOPE
	_open(r,"backmountain",at+Vector2(0,66),1.0)
	await r.walk(KEY_UP,9)
	await r.wait_frames(8)
	await r.press(KEY_E,17)
	var view=r.world.winter
	r.verify(view.visible and view.snow,"스키장 매표소")
	if not view.visible:return
	await r.press(KEY_1,5)
	await r.press(KEY_SPACE)
	await Snow.new().play(r,0)
	await r.wait_frames(21)
	r.verify(not view.playing and view.last_score>=60,"스키 완주 · %d점"%view.last_score)

# Find a real path to an ore, lift or seal. The silent part walks the
# connecting passages through the same movement method as the key handler.
func _path(m,symbol:String)->Array:
	var route:Array=[]
	var queue:=[m.pos]
	var prev:={m.pos:Vector2i.ZERO}
	var i:=0
	while i<queue.size():
		var point:Vector2i=queue[i]
		i+=1
		if m.tile(point)==symbol:
			while point!=m.pos:
				route.push_front(point-prev[point])
				point=prev[point]
			break
		for delta in STEP:
			var next:Vector2i=point+delta
			if not prev.has(next) and m.tile(next) not in ["#","T"]:
				prev[next]=point
				queue.append(next)
	return route

func _to(r,marker:String,last:int)->void:
	var m=r.farm.mine
	var route:=_path(m,marker)
	for i in route.size():
		if m.exited:return
		if i+last<route.size():m.move(route[i])
		else:await r.press(STEP[route[i]],3)
	r.verify(m.tile(m.pos)==marker,"갱도 도착 "+marker+" "+str(m.pos))

func _ore(r,id:String)->void:
	var before:int=r.farm.item_count(id)
	await r.press(KEY_E,18)
	r.verify(r.farm.item_count(id)>before,"광맥 채굴 "+id)

func _underground(r,year:int)->void:
	var m=r.farm.mine
	r.place(r.world.MINE_GATE+Vector2(0,24))
	await r.wait_frames(6)
	await r.press(KEY_E,8)
	r.verify(r.world.mine_view.visible and not m.exited,"광산 입구")
	if m.exited:return
	match year:
		7:
			await _to(r,"C",4)
			await _ore(r,"copper")
			for delta in "ddssddwwdddd":
				await r.press(trail.KEYS[delta],3)
			await _ore(r,"iron")
			for delta in "dssdddd":
				await r.press(trail.KEYS[delta],3)
			var foe:Dictionary=m.mobs[0]
			await r.press(KEY_S,13)
			await r.press(KEY_W,3)
			for i in 4:
				if foe.hp==0:break
				await r.press(KEY_Q if i%2 else KEY_SPACE,12)
			await r.wait_frames(17)
			r.verify(foe.hp==0,"바위령 실시간 전투")
		8:
			await _to(r,"G",13)
			await r.press(KEY_E,28)
			r.verify(r.world.mine_view._seal_open,"지하에서 발견한 봉인석")
			await r.press(KEY_E,19)
			var before:int=r.farm.item_count("shadow_core")
			for k in [KEY_1,KEY_2,KEY_5,KEY_1]:
				if not m.fighting:break
				await r.press(k,21)
			await r.wait_frames(16)
			r.verify(not m.fighting and r.farm.item_count("shadow_core")==before+1,"어둑시니의 혼불")
		9:
			for i in 18:
				await _to(r,"D",5 if i==17 else 0)
				if m.tile(m.pos)!="D":return
				if i<17:m.act(r.farm)
				else:await r.press(KEY_E,17)
			r.verify(m.floor_index==18 and m.special(),"지하 19층 "+m.title())
			for i in 2:
				await _to(r,m.rare_symbol(),5)
				await r.press(KEY_E,16)
			r.verify(m.crystals()>=2 and m.pass_open(),"불마노 광맥 둘과 봉인 해제")
			await _to(r,"D",4)
			await r.press(KEY_E,25)
			r.verify(m.floor_index==19 and m.power_bonus()>=2,"붉은 가마터 각인")
