extends RefCounted
## Two tides at the same beach. Start from the farm on the 6th or 20th.
## Time advances once through the recorder's ordinary overnight transition.
## At sea every step, turn of the reel, purchase and pickup uses a key.
const Waters=preload("res://scripts/stream_fishing.gd")
const Cast=preload("res://scripts/creek_angling.gd")

func play(r,upgrade:=true)->void:
	var a=r.area
	var f=r.farm
	if f.rider.mounted:await r.press(KEY_H,4)
	var was_running:bool=f.rider.running
	if was_running:await r.press(KEY_Z,4)
	r.verify(Waters.island_day(f.day+1),"내일은 달숨섬 물길이 열리는 날")
	await _pier(r)
	await _gear(r,false)
	await r.press(KEY_ESCAPE,9)
	r.next_day()
	await r.wait_frames(12)
	await _pier(r)
	await _gear(r,true,upgrade)
	await _dive(r)
	await r.walk(KEY_W,16)
	await r.wait_frames(6)
	var tickets:int=f.fishing.logbook.paid_casts
	var free_tries:int=f.fishing.remaining(f.day)
	await _fish(r,"rocks","lure")
	await r.walk(KEY_A,5)
	await r.walk(KEY_S,26)
	await r.wait_frames(7)
	await _sail(r,false)
	await _fish(r,"boat","boat_jig")
	await r.press(KEY_ESCAPE,7)
	await _sail(r,true)
	r.key(KEY_SHIFT,true)
	await r.walk(KEY_D,46)
	r.key(KEY_SHIFT,false)
	r.verify(a.voyage.feet.distance_to(a.voyage.COVE)<40,"달숨섬을 걸어서 푸른 바위에 도착")
	await r.wait_frames(8)
	await _fish(r,"island","rock_float")
	await r.press(KEY_ESCAPE,16)
	await r.press(KEY_ESCAPE,6)
	if was_running:await r.press(KEY_Z,4)
	r.verify(not r.world._modal_open() and f.fishing.remaining(f.day)==free_tries-1 and f.fishing.logbook.paid_casts==tickets+2,"유료 두 곳과 섬 낚시 후 귀가")

func _pier(r)->void:
	var a=r.area
	r.verify(a.open_region(r.farm,"coast"),"바닷가 입구")
	r.key(KEY_SHIFT,true)
	await r.walk(KEY_D,37)
	r.key(KEY_SHIFT,false)
	await r.walk(KEY_S,4)
	r.verify(a._near(a.FISHING.coast),"부두에 도착")
	await r.wait_frames(4)

func _gear(r,haul:bool,upgrade:=false)->void:
	var v=r.area.voyage
	var f=r.farm
	var fishing=f.fishing
	await r.press(KEY_R,10)
	r.verify(v.mode=="gear","바닷가 어구함")
	for kind in ["net","pot"]:
		if kind=="pot":await r.press(KEY_DOWN,5)
		var before:Dictionary=fishing.status(f,kind)
		var counts:={}
		for id in Waters.FISH:counts[id]=f.item_count(id)
		await r.press(KEY_ENTER,22)
		var row:Dictionary=fishing.status(f,kind)
		if haul:
			var paid:bool=before.ready and row.site=="" and not v.catch_list.is_empty()
			for id in v.catch_list:paid=paid and f.item_count(id)==counts[id]+v.catch_list[id]
			r.verify(paid,v.notice)
		else:r.verify(row.site=="coast" and not row.ready,v.notice)
	if upgrade:
		if fishing.rod_grade==1 and f.coins>=1980:
			await r.press(KEY_3,6)
			await r.press(KEY_ENTER,20)
			r.verify(fishing.rod_grade==2,"탄소 낚싯대 장만")
		if f.coins>=180 and fishing.bait<=96:
			await r.press(KEY_4,6)
			await r.press(KEY_ENTER,18)
			r.verify(fishing.use_bait and fishing.bait>=3,"고급 미끼 세 개 구입")
	await r.press(KEY_R,6)

func _dive(r)->void:
	var d=r.area.diving
	var f=r.farm
	var held:int=f.item_count("quartz")
	await r.press(KEY_V,12)
	r.verify(d.visible and not d.started,"바닷속으로")
	if not d.visible:return
	r.key(KEY_S,true)
	await r.wait_frames(17)
	r.verify(d.carried==1,"첫 석영 채취")
	r.key(KEY_D,true)
	await r.wait_frames(10)
	r.key(KEY_S,false)
	await r.wait_frames(24)
	r.key(KEY_D,false)
	r.verify(d.carried==2,"산호 너머 두 번째 석영 채취")
	r.key(KEY_A,true)
	await r.wait_frames(6)
	await r.walk(KEY_W,34)
	r.key(KEY_A,false)
	await r.wait_frames(19)
	r.verify(d.finished and d.paid and f.dive_day==f.day and f.item_count("quartz")==held+2,"산소가 떨어지기 전에 석영 두 개와 함께 귀환")
	await r.press(KEY_ESCAPE,5)

func _sail(r,island:bool)->void:
	var v=r.area.voyage
	await r.press(KEY_E,12)
	r.verify(v.mode=="choose","솔내 포구에서 승선")
	if island:await r.press(KEY_DOWN,9)
	await r.press(KEY_ENTER,52)
	r.verify(v.mode==("island" if island else "boat"),"달숨섬 입도" if island else "바다 한가운데 배낚시")

func _fish(r,site:String,rig:String)->void:
	var f=r.farm
	var cast=r.world.angling
	var paid:int=f.fishing.logbook.paid_casts
	var tries:int=f.fishing.remaining(f.day)
	await r.press(KEY_E,10)
	r.verify(cast.active and cast.site_id==site,Waters.SPOTS[site]+"에서 낚시 시작")
	if not cast.active:return
	if rig=="lure":await r.press(KEY_LEFT,9)
	r.verify(cast.rig_id==rig,Waters.RIG_NAMES[rig])
	var ticket:bool=cast.ticket
	var expected:String=cast._species
	var mm:int=cast.length_mm
	var released:bool=cast.Scale.release(expected,mm)
	var freed:int=f.fishing.logbook.freed
	var held:int=f.item_count(expected)
	await r.press(KEY_SPACE)
	if rig=="lure":
		await r.wait_frames(13)
		await r.press(KEY_SPACE,11)
		await r.press(KEY_SPACE)
	for i in 75:
		if cast.stage!=Cast.Stage.WAIT:break
		await r.wait_frames(1)
	await r.wait_frames(5)
	r.verify(cast.stage==Cast.Stage.BITE,"입질을 기다렸다가 챔질")
	r.key(KEY_SPACE,true)
	var hold:=true
	for i in 190:
		if cast.stage!=Cast.Stage.REEL:break
		var next:=hold
		if rig=="boat_jig":
			if cast._lift>0.79 or cast.tension>0.78:next=false
			elif cast._lift<0.2 or cast.tension<0.25:next=true
		elif rig=="rock_float":
			if cast.tension>0.62:next=false
			elif cast.tension<0.36:next=true
		else:
			if cast.tension>0.79:next=false
			elif cast.tension<0.44:next=true
		if next!=hold:
			hold=next
			r.key(KEY_SPACE,hold)
		await r.wait_frames(1)
	if hold:r.key(KEY_SPACE,false)
	r.verify(cast.stage==Cast.Stage.RESULT and cast.outcome==1,"낚아 올리기")
	await r.wait_frames(30)
	r.verify(f.item_count(expected)==held+int(not released) and f.fishing.logbook.freed==freed+int(released) and int(f.fishing.logbook.records.get(expected,0))>=mm,"어획과 방류 기록 "+expected)
	r.verify(f.fishing.remaining(f.day)==tries-int(not ticket) and f.fishing.logbook.paid_casts==paid+int(ticket),"유료 회차와 무료 횟수 구분")
	if cast.active:await r.press(KEY_ESCAPE,21)
