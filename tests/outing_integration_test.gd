extends SceneTree
## Drive the actual title, region and farm input stack. Disposable slots keep a
## preview and its temporary snowman separate from the player's working day.
const Scene := preload("res://scenes/main.tscn")
const State := preload("res://scripts/game_state.gd")
const Night := preload("res://scripts/night_save.gd")
const Art := preload("res://scripts/minhwa_art.gd")
var w
var farm: State
var outing
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",detail)

func key(code: int, down: bool, shift := false, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.shift_pressed = shift
	event.echo = echo
	root.push_input(event,true)

func tap(code: int, shift := false) -> void:
	key(code,true,shift)
	key(code,false,shift)

func click(point: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.position = outing.get_global_transform_with_canvas()*point
		event.button_index = button
		event.pressed = down
		root.push_input(event,true)

func run() -> void:
	w = Scene.instantiate()
	var base := "user://qa_outing_%d_%d_" % [OS.get_process_id(), Time.get_ticks_usec()]
	w.options_path = base+"options.cfg"
	w.manual_path = base+"manual.json"
	w.night_path = base+"morning.json"
	root.add_child(w)
	w.set_physics_process(false)
	farm = w.state
	outing = w.outing
	w._present_title()
	await process_frame
	preview()
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	check(w.guardians_view.visible and not w.title_screen.visible,"restored focus permits a new game")
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	check(not w._modal_open(),"the farm is ready")
	farm_walk()
	summer()
	winter()
	for path in [w.options_path, w.manual_path, w.night_path]:
		for suffix in ["", ".bak", ".tmp", ".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	outing=null
	farm=null
	Art.clear_cache()
	print("OUTING INTEGRATION ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func preview() -> void:
	var before := farm.snapshot()
	var menu = w.title_screen
	check(menu.visible and menu.options[0].has_focus(),"initial title focus")
	tap(KEY_N)
	check(outing.visible and outing.preview and outing.farm==null and menu.visible,"N opens isolated preview")
	check(outing.quarter==0 and outing.orchard.spring,"spring flowers")
	tap(KEY_SPACE)
	key(KEY_D,true)
	w._physics_process(0.8)
	key(KEY_D,false)
	check(outing.orchard.x>300 and outing.orchard.attraction>0.1,"walk and spin in spring")
	tap(KEY_2)
	check(outing.quarter==1 and not outing.creek.game,"summer pool")
	click(outing.ACTION.get_center())
	w._physics_process(0.22)
	check(not outing.creek._splashes.is_empty(),"feet splash")
	click(outing.ALT.get_center())
	tap(KEY_ENTER)
	check(outing.creek.game and outing.creek.flying,"mouse mode switch and keyboard toss")
	w._physics_process(0.8)
	check(outing.creek.skip_window(),"stone timing window")
	tap(KEY_SPACE)
	w._physics_process(2.1)
	check(outing.creek.skips==3 and not outing.creek.flying,"timed skip reaches the third bounce")
	tap(KEY_TAB)
	check(outing.quarter==2 and not outing.orchard.spring,"Tab opens autumn")
	click(Vector2(318,240))
	w._physics_process(0.55)
	check(outing.orchard.elapsed<1.0 and outing.orchard.chip_end>0,"leaves bring squirrel")
	click(outing._tab(3).get_center())
	check(outing.quarter==3 and outing.snow.stage==0,"mouse winter tab")
	for i in range(3): tap(KEY_SPACE)
	w._physics_process(3.0)
	check(outing.snow.stage==3 and farm.snowman_stage==0,"preview snow stays local")
	tap(KEY_TAB)
	check(outing.quarter==0,"wrap to spring")
	tap(KEY_TAB,true)
	check(outing.quarter==3 and outing.snow.stage==3,"reverse Tab keeps just the preview snowman")
	for code in [KEY_K,KEY_E,KEY_J,KEY_I,KEY_G,KEY_R,KEY_L]: tap(code)
	w._physics_process(4.0)
	check(menu.visible and outing.visible and not w.book.visible and not w.atlas.visible,"preview blocks underlying panels")
	check(farm.snapshot()==before and not FileAccess.file_exists(w.manual_path) and not FileAccess.file_exists(w.night_path),"preview cannot advance, mutate, or save the farm")
	tap(KEY_ESCAPE)
	check(not outing.visible and menu.options[0].has_focus() and w.music.volume_db==-3.0,"Escape restores title focus and volume")
	tap(KEY_N)
	tap(KEY_4)
	check(outing.quarter==3 and outing.snow.stage==0,"new preview starts fresh")
	click(outing.EXIT.get_center())
	check(not outing.visible and menu.visible and menu.options[0].has_focus(),"unambiguous mouse exit")

func farm_walk() -> void:
	tap(KEY_J)
	tap(KEY_N)
	check(w.book.visible and not outing.visible,"book intercepts farm shortcuts")
	tap(KEY_J)
	var pos: Vector2 = w.player
	var slot: int = w.toolbelt.selected_index
	var row: int = w.toolbelt.active_row
	tap(KEY_N)
	check(outing.visible and not outing.preview and outing.quarter==0 and not w.toolbelt_view.visible,"farm walk without toolbar")
	for code in [KEY_4, KEY_TAB, KEY_F, KEY_E, KEY_G, KEY_K]: tap(code)
	check(outing.quarter==0 and w.toolbelt.selected_index==slot and w.toolbelt.active_row==row and not w.atlas.visible and not FileAccess.file_exists(w.manual_path),"live season fixed and tool keys isolated")
	key(KEY_D,true)
	w._physics_process(1.0)
	var x: float = outing.orchard.x
	var paused := farm.snapshot()
	w._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	w._physics_process(80.0)
	check(farm.snapshot()==paused and outing.held.is_empty() and not outing.listening,"focus loss pauses time and clears held keys")
	w._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	w._physics_process(1.0)
	key(KEY_D,false)
	check(outing.orchard.x==x and w.player==pos and outing.listening==w.music_enabled,"focus resumes with no stuck movement")
	var old: bool = w.music_enabled
	tap(KEY_M)
	check(w.music_enabled!=old and outing.listening==w.music_enabled,"outing audio mute")
	tap(KEY_M)
	tap(KEY_N)
	check(not w._modal_open() and w.toolbelt_view.visible and w.player==pos and w.music_enabled==old,"farm controls resume")
	farm.day=57
	tap(KEY_N)
	tap(KEY_SPACE)
	w._physics_process(0.8)
	check(outing.visible and outing.quarter==2 and not outing.orchard.spring and outing.orchard.elapsed<1,"live autumn leaves")
	click(Vector2(39,25),MOUSE_BUTTON_RIGHT)
	check(not w._modal_open(),"right button leaves")

func summer() -> void:
	w.player=w.EXITS.creek
	tap(KEY_E)
	tap(KEY_N)
	check(w.regions.visible and w.regions.id=="creek" and not outing.visible,"stream picnic is seasonal")
	farm.day=29
	farm.minute_of_day=620
	var start: Vector2=w.regions.avatar
	var before:=farm.snapshot()
	var passive:=State.new()
	check(passive.restore(before),"comparison farm for summer")
	tap(KEY_N)
	check(outing.visible and outing.quarter==1 and w.regions.visible and w.regions.suspended,"summer N suspends the creek map")
	tap(KEY_SPACE)
	w._physics_process(1)
	tap(KEY_F)
	tap(KEY_SPACE)
	key(KEY_D,true)
	w.regions._process(0.6)
	key(KEY_D,false)
	w._physics_process(2)
	passive.tick(1)
	passive.tick(2)
	check(w.regions.avatar==start and outing.creek.skips==2 and farm.snapshot()==passive.snapshot(),"pool only advances the farm clock, with no cast or region movement")
	tap(KEY_ESCAPE)
	check(not outing.visible and w.regions.visible and not w.regions.suspended and w.regions.avatar==start,"resume same creek position")
	key(KEY_S,true)
	w.regions._process(0.1)
	key(KEY_S,false)
	check(w.regions.avatar!=start,"region movement resumes")
	tap(KEY_ESCAPE)
	check(not w._modal_open(),"return to farm")
	farm.minute_of_day=119
	w.player=w.EXITS.creek
	tap(KEY_E)
	tap(KEY_N)
	w._physics_process(1.0)
	check(not w.regions.visible and not w.regions.suspended and not outing.visible and w.player==w.SLEEP and farm.day==30 and farm.minute_of_day==360,"automatic sleep exits both picnic and map")

func winter() -> void:
	farm.day=86
	tap(KEY_N)
	check(farm.weather_name()!="Snow" and not outing.visible and w.message.contains("눈"),"clear winter day tells why snow is unavailable")
	farm.day=87
	tap(KEY_N)
	check(outing.visible and outing.quarter==3 and outing.snow.stage==0,"real snowfall without preview progress")
	key(KEY_SPACE,true)
	key(KEY_SPACE,true,false,true)
	key(KEY_SPACE,false)
	check(farm.snowman_stage==1,"holding Space does not pack another ball")
	tap(KEY_N)
	tap(KEY_K)
	check(FileAccess.file_exists(w.manual_path),"manual slot records unfinished snowman")
	tap(KEY_N)
	check(outing.snow.stage==1,"same day retains one ball")
	tap(KEY_ENTER)
	click(outing.ACTION.get_center())
	check(farm.snowman_stage==3,"keyboard and mouse finish snowman")
	var finished:=farm.snapshot()
	for stage in [-1,0,4,2.5,"2",true,null]:
		var bad:=finished.duplicate(true)
		bad.snowman_stage=stage
		check(not farm.restore(bad) and farm.snapshot()==finished,"reject malformed snowman %s" % str(stage))
	var clear:=finished.duplicate(true)
	clear.day=86
	check(not farm.restore(clear) and farm.snapshot()==finished,"reject snowman on a dry day")
	tap(KEY_F)
	tap(KEY_SPACE)
	w._physics_process(2.0)
	key(KEY_S,true)
	w._physics_process(1.2)
	key(KEY_S,false)
	check(outing.snow.hits==1 and outing.snow.dodges==1 and farm.snowman_stage==3,"friendly duel and duck leave snowman intact")
	tap(KEY_ESCAPE)
	tap(KEY_L)
	check(farm.day==87 and farm.snowman_stage==1,"real load restores partial snowman")
	tap(KEY_N)
	check(not outing.snow.duel and outing.snow.stage==1 and outing.snow.hits==0,"ordinary visit resumes saved snow and resets the fight")
	farm.minute_of_day=119
	w._physics_process(1.0)
	check(not outing.visible and w.player==w.SLEEP and farm.day==88 and farm.minute_of_day==360 and farm.snowman_stage==0,"forced winter sleep clears snowman")
	var morning:=State.new()
	check(Night.load_game(morning,w.night_path).ok and morning.day==88 and not morning.snapshot().has("snowman_stage"),"morning slot has no stale snowman")
	tap(KEY_L)
	w.player=w.SLEEP
	tap(KEY_E)
	check(farm.day==88 and farm.snowman_stage==0,"voluntary sleep also clears snow")
