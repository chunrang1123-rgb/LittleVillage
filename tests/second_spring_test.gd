extends SceneTree
## Exercise the real title, first winter → spring, and save boundaries.
const Main = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		printerr("FAIL ", label)
		failures += 1

func tap(code: int) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		root.push_input(event,true)

func run() -> void:
	var w = Main.instantiate()
	var base := "user://spring_%d_" % OS.get_process_id()
	w.options_path = base + "prefs.cfg"
	w.manual_path = base + "manual.json"
	w.night_path = base + "night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	check(w.guardians_view.choosing_friend,"fresh menu offers a companion")
	tap(KEY_2)
	tap(KEY_ENTER)
	var f = w.state
	var g = f.guardians
	check(not w._modal_open() and f.companion.kind=="cat" and g.starter=="","cat only")
	var first: Dictionary = f.snapshot()
	tap(KEY_P)
	tap(KEY_U)
	w._choose_guardian("baekho")
	g.trial("baekho",f)
	g.record("baekho",f.day)
	check(not g.choose("hyeonmu",f.day) and not w._modal_open() and f.snapshot()==first,"first-year gate")
	check(not w.hud_pet.text.contains("사방신") and w.hud_pet.text.contains("고양이"),"pet HUD")
	for p in w.GUARDIAN_POINTS:
		check(not w._target_at(p) in [34,35,36,37],"first year has no guardian stone")
	var restored := State.new()
	check(restored.restore(first) and not restored.guardians.choose("hyeonmu",restored.day),"first year load is still gated")
	f.career.train("farm",2,f.day)
	for i in range(111):
		f.sleep_until_morning()
	check(f.day==112 and not g.available(f.day) and not g.choose("jujak",f.day),"winter day 28")
	w.player=w.SLEEP
	w._interact()
	w._update_hud()
	check(f.day==113 and w.message.contains("사방신") and w.message.contains("청년회"),"second spring invitation")
	check(w.hud_pet.text.contains("사방신") and not w._modal_open(),"no forced selection")
	check(restored.restore(f.snapshot()) and restored.guardians.available(restored.day) and restored.guardians.pet_count()==0,"unclaimed invitation persists")
	tap(KEY_P)
	check(w.guardians_view.initial and w.guardians_view.visible,"choice available")
	check(w.guardians_view.info[3].text.contains("내 농업 %d단계" % f.career.rank("farm")),"show actual farm proficiency")
	tap(KEY_ESCAPE)
	check(not w._modal_open() and g.pet_count()==0,"can postpone")
	for i in 4:
		check(w._target_at(w.GUARDIAN_POINTS[i])==i+34,"stone active "+str(i))
	tap(KEY_P)
	tap(KEY_4)
	tap(KEY_ENTER)
	check(not w._modal_open() and g.starter=="hyeonmu" and g.stage(g.active)==0 and f.companion.kind=="cat","baby and cat coexist")
	check(g.snapshot().pets.hyeonmu.born==113 and not g.choose("jujak",113),"only one free guardian")
	tap(KEY_U)
	check(g.xp(g.active)==2,"care")
	check(restored.restore(f.snapshot()) and restored.guardians.snapshot()==g.snapshot() and restored.companion.kind=="cat","both saved")
	var old := State.new()
	old.guardians.choose("baekho",1)
	old.guardians.care(1)
	first.guardians = old.guardians.snapshot()
	check(restored.restore(first) and restored.guardians.available(1) and restored.guardians.xp("baekho")==2 and restored.companion.kind=="cat","pre-update guardian retained")
	for path in [w.options_path,w.manual_path,w.night_path]:
		if FileAccess.file_exists(path): DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	w.queue_free()
	await process_frame
	print("Second spring ",checks," checks, ",failures," failures")
	quit(int(failures>0))
