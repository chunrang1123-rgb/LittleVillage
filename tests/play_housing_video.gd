extends SceneTree
## Real render/input capture. Only money, wood, feed and travel are staged
## so the recording can focus on housing rather than a whole farm season.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
var world
var checks := 0
func _initialize() -> void:
	run.call_deferred()
func wait_frames(count: int) -> void:
	for i in range(count): await process_frame
func key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
func tap(code: int) -> void:
	key(code,true)
	await wait_frames(2)
	key(code,false)
	await wait_frames(2)
func button(b: Button) -> void:
	b.grab_focus()
	await tap(KEY_ENTER)
func place(id: String) -> void:
	world.player = world.RANCH_ENTRANCES[id]
	world.pet_at = world.player
	world.move_velocity = Vector2.ZERO
	world.camera.position = world.player
	world.camera.reset_smoothing()
	world.queue_redraw()
func run() -> void:
	world = Scene.instantiate()
	world.options_path = "user://qa_housing_video_prefs.cfg"
	world.manual_path = "user://qa_housing_video_manual.json"
	world.night_path = "user://qa_housing_video_night.json"
	root.add_child(world)
	world.title_screen.hide()
	world.state.coins = 6000
	world.state.add_item("wood",24)
	world.state.add_item("feed",16)
	world.state.minute_of_day = 560
	place("coop")
	await wait_frames(24)
	await tap(KEY_E)
	await wait_frames(16)
	var panel = world.ranch_view
	await button(panel._rows[0].buy)
	await wait_frames(12)
	await button(panel._rows[0].buy)
	await wait_frames(12)
	await button(panel._rows[1].buy)
	await wait_frames(14)
	if world.state.housing_count("coop")==4: checks+=1
	await button(panel._build)
	await wait_frames(18)
	if world.state.housing_capacity("coop")==8: checks+=1
	await button(panel._rows[0].feed)
	await wait_frames(12)
	await button(panel._rows[1].feed)
	await wait_frames(12)
	await tap(KEY_ESCAPE)
	await wait_frames(30)
	# Skip incubation time only: real authoritative production ticks.
	world.state.tick(world.state.production_real_seconds(7.0))
	await tap(KEY_E)
	await wait_frames(16)
	await button(panel._rows[0].collect)
	await wait_frames(14)
	await button(panel._rows[1].collect)
	await wait_frames(18)
	if world.state.item_count("egg")==6 and world.state.item_count("duck_egg")==2: checks+=1
	await tap(KEY_ESCAPE)
	place("grazing")
	await wait_frames(20)
	await tap(KEY_E)
	await wait_frames(16)
	await button(panel._build)
	await wait_frames(14)
	if world.state.housing_built("grazing") and world.state.housing_count("grazing")==0: checks+=1
	await button(panel._rows[0].buy)
	await wait_frames(12)
	await button(panel._rows[0].buy)
	await wait_frames(12)
	await button(panel._rows[1].buy)
	await wait_frames(18)
	if world.state.housing_count("grazing")==3: checks+=1
	await tap(KEY_ESCAPE)
	await wait_frames(38)
	print("HOUSING PLAY VIDEO: ",checks,"/5")
	world.queue_free()
	await process_frame
	world = null
	Art.clear_cache()
	quit(0 if checks==5 else 1)
