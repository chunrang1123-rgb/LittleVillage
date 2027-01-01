extends SceneTree
## Run from project root with --fixed-fps 12 --script res://tools/record_market_day.gd
## A guided keyboard playthrough at 12 fps. Only date/time, starting location
## and companion choice are staged. Dishes and marks must be earned via inputs.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const Market=preload("res://scripts/market_day.gd")
const Dishes=["cook_ongsimi","cook_olchaengi","cook_kotdeung","cook_jeonbyeong"]
var w
var r
var s
var m
var b
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func frames(n:int)->void:
	for i in n:
		await process_frame

func key(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)

func press(k:int,duration:=1,rest:=2)->void:
	key(k,true)
	await frames(duration)
	key(k,false)
	await frames(rest)

func ck(ok:bool,title:String)->void:
	print("CHECK ",Engine.get_process_frames()," ",title," ",ok)
	checks+=1
	if not ok: errors+=1

func chapter(title:String)->void:
	print("CHAPTER ",Engine.get_process_frames()," ",title)

func ready_to_act()->void:
	for t in range(55):
		if absf(m._pos()-m._target())<0.04: return
		await frames(1)
	ck(false,"timed out")

func dish(idx:int)->void:
	chapter(Dishes[idx])
	if idx!=0: await press(KEY_1+idx,1,12)
	ck(m.choice==idx,"choice "+str(idx))
	await press(KEY_ENTER,1,2)
	ck(m.phase==Market.COOK,"begin")
	match idx:
		0:
			await frames(13)
			for i in 3:
				key(KEY_SPACE,true)
				await ready_to_act()
				key(KEY_SPACE,false)
				if i<2: await frames(10)
		1:
			for i in 3:
				await ready_to_act()
				await press(KEY_SPACE,1,2)
		2:
			await frames(14)
			for i in 6:
				await press(KEY_LEFT if i%2==0 else KEY_RIGHT,1,7 if i<5 else 2)
		3:
			await ready_to_act()
			await press(KEY_SPACE,1,13)
			await press(KEY_RIGHT,1,13)
			await press(KEY_LEFT,1,2)
	ck(m.phase==Market.FINISH and m._fresh and m._earned and s.kitchen.learned(Dishes[idx]) and s.item_count(Dishes[idx])==1,m.note)
	await frames(31)
	await press(KEY_ENTER,1,6)

func finish()->void:
	print("MARKET REPLAY checks ",checks," failures ",errors," frames ",Engine.get_process_frames())
	w.queue_free()
	await frames(1)
	r=null
	s=null
	m=null
	b=null
	w=null
	Art.clear_cache()
	quit(int(errors>0))

func run()->void:
	w=Scene.instantiate()
	var base:="user://test_market_%d_"%OS.get_process_id()
	w.options_path=base+"options.cfg"
	w.manual_path=base+"save.json"
	w.night_path=base+"night.json"
	root.add_child(w)
	w.toolbelt_view.setup(w.toolbelt,base+"belt.json")
	w.title_screen.hide()
	s=w.state
	r=w.regions
	s.start_farm()
	s.companion.adopt("dog")
	w._refresh_land()
	s.day=10
	s.minute_of_day=667
	r.open_region(s,"village")
	r.avatar=r.SHOPS[3][1]-Vector2(187,65)
	r.pet_position=r.avatar-Vector2(22,0)
	r.message=""
	r.queue_redraw()
	chapter("봄 장날, 중앙시장 가는 길")
	await frames(14)
	await press(KEY_M,1,9)
	await press(KEY_0,1,24)
	ck(r.guide.visible and r.guide.entries[r.guide.selected][1]==r.SHOPS[3][1],"market on map")
	await press(KEY_ENTER,1,6)
	await press(KEY_S,11,1)
	await press(KEY_D,26,2)
	await press(KEY_W,2,14)
	ck(r._near(r.SHOPS[3][1]),"arrival "+str(r.avatar)+"  "+r.hint())
	await press(KEY_T,1,35)
	ck(r.message.contains("옥분"),"옥분 " +r.message)
	var first_line:String=r.message
	await press(KEY_B,1,27)
	m=r.kitchen_day
	ck(m!=null and m.visible and r.browsing(),"market modal")
	if m==null or not m.visible:
		await finish()
		return
	var when:int=s.minute_of_day
	var coins:int=s.coins
	for idx in 4:
		await dish(idx)
	ck(s.coins==coins and s.minute_of_day==when,"no charge, clock paused")
	chapter("풍물마당")
	await press(KEY_5,1,16)
	await press(KEY_ENTER,1,24)
	b=m.rhythm
	ck(b.visible and b.listening,"open band with sound")
	await press(KEY_SPACE,1,63)
	for k in [KEY_F,KEY_J,KEY_F,KEY_F,KEY_J,KEY_F]:
		await press(k,1,7)
	await frames(3)
	ck(b.phase==b.DONE and b.hits==6,"performance "+str(b.hits)+"/6")
	await frames(31)
	await press(KEY_ESCAPE,1,29)
	ck(not b.visible and m.visible and r.suspended,"4/4 recipe menu")
	await press(KEY_ESCAPE,1,8)
	chapter("옥분에게 다시 인사하기")
	await press(KEY_T,1,36)
	ck(r.message.contains("옥분") and r.message!=first_line and r.message.contains("네 가지"),"다시 만난 " +r.message)
	await press(KEY_A,11,5)
	ck(not m.visible and not r.suspended,"back to town")
	chapter("집에 가져온 장터 음식 네 가지")
	await press(KEY_ESCAPE,1,12)
	await press(KEY_I,1,8)
	ck(w.pack.visible,"pack")
	if w.pack.visible:
		var target:int=w.pack._ids.find(Dishes[0])
		if target>0:
			for i in range(target/6): await press(KEY_DOWN,1,4)
			for i in range(target%6): await press(KEY_RIGHT,1,3)
		for i in 4:
			if i!=0: await press(KEY_RIGHT,1,2)
			ck(w.pack._id()==Dishes[i],"inventory "+w.pack._id())
			await frames(13 if i<3 else 26)
	await finish()
