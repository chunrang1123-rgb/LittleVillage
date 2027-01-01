extends SceneTree
## Exercise the bound village keys and screen-space buttons, including save/reload.
const Scene = preload("res://scenes/main.tscn")
const Farm = preload("res://scripts/game_state.gd")
const Play = preload("res://scripts/market_play.gd")
const Store = preload("res://scripts/save_store.gd")
var checks := 0
var errors := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		errors += 1
		printerr("FAIL ",note)

func tap(code: int) -> void:
	for pressed in [true,false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = pressed
		root.push_input(event,true)

func click(where: Vector2) -> void:
	for pressed in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = where
		event.pressed = pressed
		root.push_input(event,true)

func _run() -> void:
	var counts := [0,0,0,0,0]
	var total := 0
	for mask in 16:
		var flat := Play.flat_count(mask)
		counts[flat] += 1
		total += Play.RETURNS[flat]
	check(counts == Play.ODDS and total == 760, "published 16 outcomes and expected return")
	var prefix := "user://qa_yut_%d_%d_" % [OS.get_process_id(),Time.get_ticks_usec()]
	var world = Scene.instantiate()
	world.manual_path = prefix+"manual.json"
	world.night_path = prefix+"night.json"
	world.options_path = prefix+"options.cfg"
	root.add_child(world)
	world.set_physics_process(false)
	world.toolbelt_view._layout_path = prefix+"tools.json"
	world._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if world.guardians_view.choosing_friend: tap(KEY_ENTER)
	var farm: Farm = world.state
	var area = world.regions
	var ui: Play = area.market_play
	check(area.open_region(farm,"village"),"open village")
	area.set_process(false)
	area.avatar = area.SHOPS[3][1]
	farm.minute_of_day = 479
	tap(KEY_Y)
	check(not ui.visible and not area.suspended, "before hours")
	farm.minute_of_day = 480
	area.avatar += Vector2(60,0)
	tap(KEY_Y)
	check(not ui.visible, "outside central market")
	area.avatar = area.SHOPS[3][1]
	farm.coins = 49
	tap(KEY_Y)
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(ui.visible and ui.phase == Play.PREVIEW and farm.coins == 49 and farm.game_day == 0, "cannot spend absent coins")
	tap(KEY_ESCAPE)
	farm.coins = 500
	farm.fields.seed = 1
	var before := farm.snapshot()
	check("윷" in area.hint(), "market shortcut is discoverable")
	tap(KEY_Y)
	check(ui.visible and area.suspended and area.browsing(), "live game opens preview")
	await process_frame
	tap(KEY_ENTER)
	check(ui.phase == Play.PREVIEW and before == farm.snapshot(), "no single confirm payment")
	tap(KEY_SPACE)
	check(ui.phase == Play.ARMED and before == farm.snapshot(), "arm for free")
	tap(KEY_ESCAPE)
	check(not ui.visible and not area.suspended and before == farm.snapshot(), "safe cancellation")
	tap(KEY_Y)
	tap(KEY_SPACE)
	farm.minute_of_day = 1080
	tap(KEY_ENTER)
	check(ui.phase != Play.TOSS and farm.coins == 500, "check hours at settlement")
	tap(KEY_ESCAPE)
	farm.minute_of_day = 1079
	tap(KEY_Y)
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	var roll := Play.mask_for(farm)
	var expected: int = 500 - Play.FEE + Play.RETURNS[Play.flat_count(roll)]
	check(ui.phase==Play.TOSS and farm.coins==expected and farm.game_day==1, "deduct and credit exactly once")
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	await process_frame
	ui._process(1.4)
	await process_frame
	check(ui.phase == Play.RESULT and farm.coins == expected, "toss settles and input spam pays nothing")
	tap(KEY_ESCAPE)
	check(Store.save_game(farm,Vector2(-85,286),world.manual_path).is_empty(), "store cast in normal slot")
	var ledger := farm.snapshot()
	check(farm.restore(before) and farm.game_day==0 and Play.mask_for(farm)==roll, "pre-cast reload gives same result")
	check(Store.load_game(farm,world.manual_path).ok and farm.snapshot()==ledger, "persisted daily lock")
	tap(KEY_Y)
	check(ui.phase==Play.RESULT and ui._cast==roll, "reopen shows last toss")
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(ledger==farm.snapshot() and not ui.visible, "no second sale after reload")
	farm.day = 2
	tap(KEY_Y)
	check(not ui.visible, "closed on a regular day")
	farm.day = 5
	farm.minute_of_day = 530
	tap(KEY_E)
	check(area._shop=="market", "regular shop remains available")
	tap(KEY_Y)
	check(ui.visible and area._shop.is_empty() and ui.phase==Play.PREVIEW, "next market permits a fresh cast")
	click(Play.START.get_center())
	check(ui.phase==Play.ARMED, "click arm")
	click(Play.START.get_center())
	check(ui.phase==Play.ARMED and farm.game_day==1, "repeated same-place click cannot pay")
	click(Play.CONFIRM.get_center())
	check(ui.phase==Play.TOSS and farm.game_day==5, "explicit second button confirms")
	tap(KEY_ESCAPE)
	tap(KEY_Y)
	check(ui.phase==Play.RESULT, "interrupted flight still settled")
	tap(KEY_ESCAPE)
	var latest := farm.snapshot()
	for bad in [0,-1,1.25,true,3,10,"5"]:
		var damaged := latest.duplicate(true)
		damaged["game_day"] = bad
		check(not farm.restore(damaged) and farm.snapshot()==latest, "reject malformed cast day %s" % bad)
	farm.day = 10
	farm.coins = Farm.MAX_COINS
	tap(KEY_Y)
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(farm.coins==Farm.MAX_COINS and farm.game_day==5, "wallet overflow prevented")
	area.close_region()
	check(not ui.visible, "region teardown closes the minigame")
	world.queue_free()
	await process_frame
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with(prefix.get_file()): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://"+f))
	print("MARKET PLAY %d checks, %d failures" % [checks,errors])
	quit(0 if errors==0 else 1)
