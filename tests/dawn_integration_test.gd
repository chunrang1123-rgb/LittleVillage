extends SceneTree
## Drives the real scene and its modal input stack against disposable save slots.
const Scene = preload("res://scenes/main.tscn")
const State = preload("res://scripts/game_state.gd")
const Night = preload("res://scripts/night_save.gd")
const Challenge = preload("res://scripts/creek_angling.gd")
const Atlas = preload("res://scripts/farm_atlas.gd")
var failures := 0
var checks := 0
var world
var base := "user://dawn_qa_%s_" % OS.get_process_id()

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",label)

func key(code: int) -> void:
	for down in [true,false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e,true)

func run() -> void:
	world = Scene.instantiate()
	world.options_path = base+"prefs.cfg"
	world.manual_path = base+"manual.json"
	world.night_path = base+"night.json"
	root.add_child(world)
	world.set_physics_process(false)
	var farm = world.state
	var menu = world.title_screen
	world._present_title()
	await process_frame
	check(menu.visible and menu.options[0].has_focus(), "first keyboard focus")
	check(menu.options[1].disabled and menu.options[2].disabled, "empty saves disabled")
	if ResourceLoader.exists("res://assets/mountain_dawn.png"):
		check(menu.art != null and menu.art.get_width()>1200,"title image")
	for i in range(3):
		check(menu.options[i].get_rect().end.y <= menu.options[i+1].position.y,"menu buttons separate")
	key(KEY_ENTER)
	key(KEY_ESCAPE)  # Skip the return to Solnae.
	check(world.guardians_view.visible and world.guardians_view.choosing_friend and not menu.visible,"companion choice shown")
	key(KEY_ENTER)
	check(farm.companion.kind=="dog" and farm.guardians.pet_count()==0,"starts with a dog and no guardian")
	check(not world.book.visible and not menu.visible and world.player==world.START_POSITION,"new game shows the home yard immediately")
	key(KEY_J)
	check(world.book.visible,"journal opens on demand")
	key(KEY_J)
	check(not world.book.visible, "journal closes")
	check(world.pin_name.is_empty(), "the first walk has no forced destination")
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	world._physics_process(1300.0)
	check(farm.day == 1 and farm.minute_of_day == 360, "clock pauses on switching apps")
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	key(KEY_G)
	check(world.atlas.visible, "map opens")
	var before: Dictionary = farm.snapshot()
	world._physics_process(75.0)
	key(KEY_E)
	key(KEY_K)
	check(before == farm.snapshot() and not FileAccess.file_exists(world.manual_path), "map freezes time, actions and hotkeys")
	var origin:Vector2=world.player
	var gates:={"솔내마을":"village","서쪽 일터":"westfield"}
	check(world.atlas.points[2][0]=="우물" and world.atlas.points[3][0]=="과수","new homestead points")
	for entry in world.atlas.points:
		if entry[0]=="서쪽 밭":
			check(not world._is_blocked(entry[1]) and farm.fields.allowed(entry[1]) and world._target_at(entry[1])<0,"open meadow before clearing")
		elif gates.has(entry[0]):
			world.player=entry[1]
			check(not world._is_blocked(entry[1]) and world._near_exit()==gates[entry[0]], "reachable map gate " + entry[0])
		else:
			check(not world._is_blocked(entry[1]) and world._target_at(entry[1]) >= 0, "reachable map point " + entry[0])
	world.player=origin
	world.atlas._select(6)
	key(KEY_ENTER)
	world._update_hud()
	check(not world.atlas.visible and world.pin == world.FISHING_SPOT and world.hud_route.text.contains("낚시터"), "waypoint HUD")
	world.player = world.FISHING_SPOT
	world._update_hud()
	check(world.pin_name == "", "waypoint arrival")
	key(KEY_SPACE)
	check(world.angling.visible, "skill cast opens")
	world._physics_process(150.0)
	key(KEY_G)
	key(KEY_ESCAPE)
	check(not world._modal_open() and farm.snapshot() == before, "no charge on cancel")
	for attempt in range(3):
		key(KEY_E)
		key(KEY_SPACE)
		for i in range(40):
			if world.angling.stage == Challenge.Stage.BITE: break
			world.angling._process(0.1)
		check(world.angling.stage == Challenge.Stage.BITE,"actual bite")
		key(KEY_SPACE)
		for i in range(250):
			if world.angling.stage == Challenge.Stage.RESULT: break
			world.angling.held = world.angling.tension < 0.65
			world.angling._process(0.1)
		check(world.angling.outcome == 1,"reel success")
		key(KEY_ENTER)
		check(farm.fishing.remaining(1) == 2-attempt,"attempt applied once")
	check(farm.vitals.stamina == 82 and farm.fishing.discovered().size()>=1, "three successful catches")
	check(world.impact.pickups.size()>=1 and world.impact.pickups[-1].text.ends_with("+1"),"catch floating item label")
	world.impact.advance(1.25)
	check(world.impact.pickups.is_empty(),"feedback expires")
	key(KEY_SPACE)
	check(not world.angling.visible and farm.vitals.stamina==82 and farm.fishing.remaining(1)==0,"shared daily limit")
	key(KEY_K)
	var manual := FileAccess.get_file_as_string(world.manual_path)
	world.player = world.SLEEP
	key(KEY_E)
	var first := Night.inspect_slot(world.night_path)
	check(first.ok and first.day==2 and first.position==world.SLEEP,"manual sleep autosaves")
	world.player = world.MINE_GATE
	key(KEY_E)
	check(world.mine_view.visible, "mine opens")
	world._physics_process(1200)
	check(not world.mine_view.visible and world.player == world.SLEEP and Night.inspect_slot(world.night_path).day==3, "forced mine return autosaves at home")
	check(FileAccess.get_file_as_string(world.manual_path)==manual, "manual slot intact")
	var corrupt := FileAccess.open(world.night_path,FileAccess.WRITE)
	corrupt.store_string("{bad")
	corrupt.close()
	world._present_title()
	check(menu.options[1].has_focus() and menu.options[1].text.contains("백업"), "offers valid backup")
	key(KEY_ENTER)
	check(not menu.visible and farm.day == 2 and world.message.contains("복구"), "keyboard actually chooses backup")
	world._present_title()
	menu._select(0)
	check(menu.visible and menu.notice.text.contains("한 번 더"), "new game confirmation")
	menu._select(2)
	check(farm.day==1 and world.player==world.FISHING_SPOT, "independent manual")
	world.player = world.FORAGE_POINTS[2]
	var n := 0
	for date in [57,58,60,61]:
		farm.day = date
		n += 1
		key(KEY_Q)
		key(KEY_Q)
		check(farm.squirrel.stage==n, "one visit each morning")
		var saved: Dictionary = farm.snapshot()
		check(farm.restore(saved) and farm.snapshot() == saved, "squirrel snapshot")
	check(farm.squirrel.gift_claimed and farm.item_count("moonroot_seed")==1 and farm.item_count("springbell_seed")==1,"squirrel reward")
	before = farm.snapshot()
	var bad := before.duplicate(true)
	bad.squirrel.stage = 0
	check(not farm.restore(bad) and farm.snapshot()==before, "reject bad friendship atomically")
	world.player = world.SLEEP
	farm.day = 97
	key(KEY_E)
	check(world.phone.visible and world.phone.heading.text.contains("동지"), "winter phone")
	before = farm.snapshot()
	world._physics_process(500)
	key(KEY_G)
	key(KEY_ESCAPE)
	check(not world._modal_open() and farm.snapshot()==before,"defer without spend")
	key(KEY_T)
	key(KEY_ENTER)
	check(farm.item_count("redbean_porridge")==1 and farm.letter.last_claim==98, "winter gift")
	key(KEY_K)
	key(KEY_L)
	key(KEY_T)
	key(KEY_ENTER)
	check(farm.item_count("redbean_porridge")==1 and farm.letter.last_claim==98,"no second gift on reload")
	farm.vitals.spend(62,27)
	farm.vitals.damage(19)
	farm.eat_food("redbean_porridge")
	check(farm.vitals.stamina==90 and farm.vitals.health==23 and farm.vitals.mana==31,"porridge recovery")
	var check_state: Dictionary = farm.snapshot()
	bad = check_state.duplicate(true)
	bad.letter = 99
	check(not farm.restore(bad) and farm.snapshot()==check_state, "bad future letter atomic")
	world._toggle_music()
	world._toggle_gentle()
	check(is_equal_approx(world.zoom_target,0.74),"wide starting view")
	world._adjust_zoom(1)
	world._physics_process(0.75)
	world.zoom_target = 1.0
	world.music_enabled = true
	world.gentle = false
	world._read_preferences()
	check(world.gentle and not world.music_enabled and is_equal_approx(world.zoom_target,0.89),"settings round trip")
	for d in [1,14,29,42,57,70,85,98]:
		farm.day = d
		farm.minute_of_day = 1320
		world._update_hud()
		world.queue_redraw()
		await process_frame
		check(world.hud_clock.text.contains("22:00"),"nighttime HUD day "+str(d))
	for slot in [world.manual_path,world.night_path,world.options_path]:
		for suffix in ["",".bak",".rollback",".tmp"]:
			if FileAccess.file_exists(slot + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(slot + suffix))
	world.queue_free()
	await process_frame
	print("Dawn scene ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
