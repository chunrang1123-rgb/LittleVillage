extends SceneTree
## Drive real input through Main, including the two different sources of O.
const Scene := preload("res://scenes/main.tscn")
const State := preload("res://scripts/game_state.gd")
const Art := preload("res://scripts/minhwa_art.gd")
var w
var farm: State
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL ",detail)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.physical_keycode=code
	event.pressed=down
	root.push_input(event,true)

func tap(code: int) -> void:
	key(code,true)
	key(code,false)

func run() -> void:
	w=Scene.instantiate()
	var base := "user://qa_life_%d_%d_" % [OS.get_process_id(),Time.get_ticks_usec()]
	w.options_path=base+"options.cfg"
	w.manual_path=base+"manual.json"
	w.night_path=base+"morning.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.toolbelt_view._layout_path=base+"belt.json"
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	farm=w.state
	check(not w._modal_open(),"enter farm")
	farm_notebook()
	w.player=w.EXITS.village
	tap(KEY_E)
	check(w.regions.visible and w.regions.id=="village","east gate")
	w.regions.set_process(false)
	lessons()
	moments()
	save_roundtrip()
	for path in [w.options_path,w.manual_path,w.night_path,w.toolbelt_view._layout_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	farm=null
	Art.clear_cache()
	print("LIFE WORLD ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func farm_notebook() -> void:
	w.player=w.TARGET_POINTS[0]
	var before := farm.snapshot()
	var slot: int=w.toolbelt.selected_index
	var row: int=w.toolbelt.active_row
	tap(KEY_O)
	check(w.skills_view.visible and not w.toolbelt_view.visible,"O opens over field")
	for code in [KEY_ENTER,KEY_Q,KEY_E,KEY_X,KEY_4,KEY_TAB,KEY_I,KEY_K,KEY_SPACE]:
		tap(code)
	w._physics_process(60.0)
	check(w.skills_view.visible and w.skills_view.selected==3,"notebook consumes field commands")
	check(farm.life.active=="" and before==farm.snapshot(),"locked skill and modal clock")
	check(w.toolbelt.selected_index==slot and w.toolbelt.active_row==row,"selection does not switch tools")
	check(not FileAccess.file_exists(w.manual_path),"no save from notebook")
	tap(KEY_ESCAPE)
	check(not w._modal_open() and w.toolbelt_view.visible,"Esc restores toolbelt")
	tap(KEY_O)
	tap(KEY_O)
	check(not w._modal_open(),"second O closes on farm")

func lessons() -> void:
	var region=w.regions
	var expected := ["farm","ranch","forest","explore"]
	var moving := false
	var tested_pause := false
	for minute in range(360,1170):
		farm.minute_of_day=minute
		for person in region.residents():
			var id: String=person.lesson
			if id not in expected or person.opacity<0.9: continue
			region.avatar=person.pos+Vector2(0,4)
			if region._nearest().get("id","")!=person.id: continue
			if person.walking:
				if not moving:
					tap(KEY_Q)
					check(not farm.life.learned(id),"moving teacher cannot give lesson")
					moving=true
				continue
			if not moving and minute<420: continue
			if not tested_pause:
				village_pause()
				tested_pause=true
			var value:=farm.life.points(id,farm.progress)
			tap(KEY_Q)
			check(farm.life.learned(id) and farm.life.points(id,farm.progress)==value+1,"first lesson "+id)
			tap(KEY_Q)
			check(farm.life.points(id,farm.progress)==value+1,"lesson is unique "+id)
			tap(KEY_O)
			tap(KEY_1+State.LifeSkills.INFO.keys().find(id))
			tap(KEY_ENTER)
			check(w.skills_view.visible and farm.life.active==id,"equip "+id)
			tap(KEY_ESCAPE)
			check(region.visible and not region.suspended and not w.skills_view.visible,"Esc stays in village")
			expected.erase(id)
		if expected.is_empty(): break
	check(expected.is_empty(),"all four instructors reachable, missing "+str(expected))
	check(moving,"caught a teacher walking before class")
	check(tested_pause,"visited teacher inside village")

func village_pause() -> void:
	var region=w.regions
	var pos: Vector2=region.avatar
	var before := farm.snapshot()
	var clock: float=region._clock
	var resident_pos: Vector2=region._nearest().pos
	key(KEY_D,true)
	tap(KEY_O)
	key(KEY_D,false)
	check(region.visible and region.suspended and w.skills_view.visible,"village O suspends background")
	for code in [KEY_Q,KEY_E,KEY_H,KEY_Z,KEY_I,KEY_C,KEY_F,KEY_K,KEY_U]:
		tap(code)
	w._physics_process(60.0)
	region._process(60.0)
	check(farm.snapshot()==before and region._clock==clock,"village and farm clocks paused, Q suppressed")
	tap(KEY_O)
	check(region.visible and not region.suspended and not w.skills_view.visible,"O restores village")
	check(region.avatar==pos and region._nearest().pos==resident_pos,"teacher and player positions restored")
	region._process(0.1)
	check(region.avatar==pos,"released movement does not stick")

func save_roundtrip() -> void:
	tap(KEY_ESCAPE)
	check(not w._modal_open(),"Esc exits village")
	tap(KEY_K)
	check(FileAccess.file_exists(w.manual_path),"manual save")
	var active:=farm.life.active
	farm.life=State.LifeSkills.new()
	tap(KEY_L)
	check(active!="" and farm.life.active==active,"manual load restores active skill")
	for id in State.LifeSkills.INFO:
		check(farm.life.learned(id),"manual load restores "+id+" lesson")
		check(farm.life.remembered(id),"manual load restores "+id+" experience")
	tap(KEY_O)
	tap(KEY_ENTER)
	check(farm.life.active=="","Enter toggles restored skill off")
	tap(KEY_ESCAPE)

func moments() -> void:
	var r=w.regions
	for data in [["farm","farmer",1,360,442],["explore","mail",1,468,477],["ranch","smith",5,370,615],["forest","grandma",5,710,742]]:
		var id:String=data[0]
		farm.day=data[2]
		var found:=false
		for minute in range(data[3],data[4]):
			farm.minute_of_day=minute
			for p in r.residents():
				if p.id!=data[1] or p.walking: continue
				r.avatar=p.pos+Vector2(0,5)
				if r.blocked(r.avatar): r.avatar=p.pos
				if r._nearest().get("id","")!=p.id: continue
				r._speech_left=0.0
				if not r._village_note().begins_with("T"): continue
				var old_points:int=farm.life.points(id,farm.progress)
				tap(KEY_O)
				tap(KEY_T)
				tap(KEY_ESCAPE)
				check(not farm.life.remembered(id),"cannot join through notebook "+id)
				tap(KEY_T)
				check(farm.life.remembered(id) and r.message.contains("+1"),"join "+id)
				tap(KEY_T)
				check(farm.life.points(id,farm.progress)==old_points+1,"unique "+id)
				found=true
				break
			if found: break
		check(found,"reachable event "+id)
