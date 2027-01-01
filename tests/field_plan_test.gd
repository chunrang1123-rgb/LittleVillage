extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func press(k:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=down
		root.push_input(e,true)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	seed(3400)
	var w=Scene.instantiate()
	w.options_path="user://test_field_%d.cfg"%OS.get_process_id()
	root.add_child(w)
	w.set_physics_process(false)
	w._start_from_title(false)
	press(KEY_ENTER)
	press(KEY_ENTER)
	var f=w.state
	var land=f.fields
	check(f.frontier and land.beds.is_empty() and land.trees.size()==2,"첫날")
	check(w._target_at(w.SEEDS)!=4 and w._target_at(w.SELL)!=5,"마을에서만 거래")
	check(w._target_at(w.WEST_PLOTS[0])!=21,"개간 전")
	check(not f.housing_built("cow") and f.housing_built("coop") and f.animal_count(12)==1,"마당 안 작은 닭장")
	var before=f.snapshot()
	press(KEY_F3)
	f.perform_action(21)
	check(w.field_view.mode==-1 and f.snapshot()==before,"첫 수확 전 개간 금지")
	w.player=w.PLOTS[0]
	press(KEY_E)
	check(f.crop_states[0]==f.CropState.PLANTED,"처음 파종")
	before=f.snapshot()
	press(KEY_E)
	check(f.snapshot()==before and "비었" in w.message,"빈 물조리개 거절")
	w.player=Vector2(230,260)
	press(KEY_E)
	check(land.water==6,"우물")
	w.player=w.PLOTS[0]
	press(KEY_E)
	check(land.water==5 and f.crop_states[0]==f.CropState.WATERED,"첫 물주기")
	press(KEY_E)
	check(land.water==5,"중복 물주기 방지")
	f.sleep_until_morning()
	check(land.water==5 and f.crop_care.plots[0].last==2,"비")
	f.sleep_until_morning()
	press(KEY_E)
	check(land.water==4,"관리용 물주기")
	w.player=Vector2(639,320)
	check(w._target()==40,"연못가")
	press(KEY_3)
	press(KEY_R)
	check(land.water==6,"연못")
	f.sleep_until_morning()
	f.sleep_until_morning()
	w.player=w.PLOTS[0]
	press(KEY_E)
	check(land.expanded and f.carrots>0,"수확")
	w.player=Vector2(123,450)
	press(KEY_F3)
	check(w.field_view.mode==0,"밭 모드")
	press(KEY_ENTER)
	check(land.beds==[Vector2(123,450)] and w._target()==21,"빈 밭 개간")
	for i in 5:press(KEY_F3)
	press(KEY_ENTER)
	w.player=Vector2(171,450)
	press(KEY_ENTER)
	check(land.beds==[Vector2(171,450)] and w._target()==21,"빈 밭 옮기기")
	press(KEY_E)
	before=f.snapshot()
	land.move_bed(f,0,Vector2(123,450))
	land.plant(f,Vector2(171,450),0)
	land.plant(f,land.snap(w.SLEEP),0)
	land.plant(f,land.snap(w.MINE_GATE),2)
	check(f.snapshot()==before and f.crop_states[4]!=0,"겹치거나 점유된 부지 보호")
	w.player=Vector2(75,210)
	f.add_item("fruit_sapling",1)
	for i in 4:press(KEY_F3)
	before=f.snapshot()
	press(KEY_ENTER)
	check(f.snapshot()==before and "울타리 밖" in w.message and w.field_view.mode==3,"마당 안 추가 식재 차단 · 묘목과 기력 보존")
	w.player=Vector2(75,354)
	w.field_view.apply(w,Vector2(75,450),3)
	check(f.snapshot()==before and "대문" in w.message,"울타리 너머 원격 심기 차단")
	w.player=Vector2(75,498)
	press(KEY_ENTER)
	check(land.trees.size()==3 and land.trees[2].fruit==2 and f.item_count("fruit_sapling")==0,"배나무")
	check(not land.ready(f,land.trees[2]),"제철 전")
	check("울타리 밖" in land.fruit_hint(f,2),"바깥 과수 표시")
	for i in 2:
		w.player=land.INITIAL[i]+Vector2(0,14)
		check(w._target()==41+i and "안전" in w.field_view.context(w,41+i),"기본 과수 접근과 보호 표시 "+str(i))
	w.player=Vector2(-21,210)
	press(KEY_F3)
	press(KEY_ENTER)
	check(land.beds.size()==2 and land.beds[1]==w.player and w._target()==22,"넓어진 마당 안 자유 개간")
	var location:Vector2=land.wild.front()
	var size_before:int=land.wild.size()
	w.player=location+Vector2(0,12)
	press(KEY_E)
	check(land.wild.size()==size_before-1 and f.item_count("wood")>=2,"장작 수급")
	while f.day<29:f.sleep_until_morning()
	check(land.wild.size()==7,"자생 상한")
	w.player=land.INITIAL[1]+Vector2(0,14)
	press(KEY_E)
	press(KEY_E)
	check(f.item_count("peach")==2,"여름 복숭아 중복 수확 방지")
	while f.day<57:f.sleep_until_morning()
	w.player=Vector2(75,510)
	press(KEY_E)
	check(f.item_count("pear")==2,"가을 배")
	var saved:Dictionary=f.snapshot()
	var other=Farm.new()
	check(other.restore(JSON.parse_string(JSON.stringify(saved))) and other.fields.snapshot()==land.snapshot(),"저장과 복원")
	for key in ["water","trees","beds","wild","seed","expanded"]:
		var bad:Dictionary=saved.duplicate(true)
		match key:
			"trees":bad.homestead.trees[2][4]=4
			"beds":bad.homestead.beds.append(bad.homestead.beds[0])
			"wild":bad.homestead.wild[1]=bad.homestead.wild[0]
			"expanded":bad.homestead.expanded=false
			_:bad.homestead[key]=-1
		check(not f.restore(bad) and f.snapshot()==saved,"잘못된 저장 거절 "+key)
	var old=Farm.new()
	old.perform_action(21)
	old.perform_action(21)
	check(other.restore(old.snapshot()) and not other.frontier,"구버전 저장")
	other.start_farm(true)
	check(other.fields.beds.size()==8 and other.crop_states==old.crop_states and other.housing_built("cow"),"기존 경작지 보존")
	check(Farm.new().restore(other.snapshot()),"옛 농장 재저장")
	print("FIELD ",checks," checks, ",failures," failures")
	w.queue_free()
	await process_frame
	Art.clear_cache()
	quit(int(failures>0))
