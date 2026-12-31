extends SceneTree
const Scene = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var checks := 0
var failures := 0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", detail)
func tap(code: int) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.pressed = down
		e.keycode = code
		e.physical_keycode = code
		Input.parse_input_event(e)
		await process_frame
func run() -> void:
	var w = Scene.instantiate()
	w.night_path = "user://qa_visit_morning.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	var v = w.ranch_visit
	var s: State = w.state
	s.coins = 50000
	s.add_item("wood",60)
	s.add_item("feed",20)
	w.player = w.RANCH_ENTRANCES.cow
	var initial: Dictionary = s.snapshot()
	await tap(KEY_V)
	check(v.visible and not w.ranch_view.visible and w._modal_open() and not w.toolbelt_view.visible,"enter directly")
	await tap(KEY_E)
	await tap(KEY_J)
	check(s.snapshot()==initial and not w.book.visible,"distance guard and no farm input")
	v.avatar = v.approach(0)
	await tap(KEY_E)
	check(s.animal_state(7)==State.CowState.PROCESSING and s.item_count("feed")==19,"feed selected cow")
	w._advance_clock(State.production_real_seconds(10))
	await tap(KEY_E)
	check(s.item_count("milk")>0 and s.animal_state(7)==State.CowState.HUNGRY,"harvest")
	await tap(KEY_V)
	check(w.ranch_view.visible and w.ranch_view.house_id=="cow" and not v.visible,"manage while inside")
	await tap(KEY_V)
	check(v.visible and not w.ranch_view.visible,"door from panel")
	await tap(KEY_ESCAPE)
	check(not w._modal_open() and w.player==w.RANCH_ENTRANCES.cow,"return to door")
	w.player = w.RANCH_ENTRANCES.grazing
	await tap(KEY_V)
	check(not v.visible,"building required")
	for id in ["cow","coop","grazing"]:
		if not s.housing_built(id): s.housing_build(id)
		s.housing_upgrade(id)
		var kinds: Array = State.Housing.SPECS[id].targets
		for k in range(s.housing_capacity(id)-s.housing_count(id)):
			s.housing_buy(kinds[k%kinds.size()])
		w.player = w.RANCH_ENTRANCES[id]
		await tap(KEY_E)
		await tap(KEY_V)
		check(v.visible and v.house_id==id and v.occupants.size()==s.housing_capacity(id),"all occupants "+id)
		for i in range(v.occupants.size()):
			v.avatar = v.approach(i)
			check(v.nearest()==i and v._limit(v.avatar)==v.avatar,"accessible %s/%d"%[id,i])
			var was: int = s.item_count("feed")
			if was<3: s.add_item("feed",20)
			await tap(KEY_E)
			check(v._member(i).state==1,"individual feed %s/%d"%[id,i])
		await tap(KEY_ESCAPE)
	w.player = w.RANCH_ENTRANCES.coop
	await tap(KEY_V)
	s.minute_of_day = 119
	w._advance_clock(1.1)
	check(not v.visible and s.day==2 and w.player==w.SLEEP and s.minute_of_day==360,"forced sleep exits visit")
	for suffix in ["",".bak",".tmp",".rollback"]:
		var path: String = w.night_path+suffix
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	w.queue_free()
	await process_frame
	w = null
	Art.clear_cache()
	print("RANCH VISIT ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
