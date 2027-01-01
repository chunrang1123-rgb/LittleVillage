extends SceneTree
## Captures a real Godot playthrough using keyboard events. The staged crops,
## late livestock and guardian care days are QA-only; some travel is shortened.
const Scene = preload("res://scenes/main.tscn")
const Angling = preload("res://scripts/creek_angling.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var world
func _initialize() -> void:
	run.call_deferred()
func wait_frames(count: int) -> void:
	for i in range(count):
		await process_frame
func input_key(code: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
func tap(code: int) -> void:
	input_key(code,true)
	await wait_frames(2)
	input_key(code,false)
	await wait_frames(2)
func place(at: Vector2) -> void:
	world.player = at
	world.pet_at = at+Vector2(-26,5)
	world.move_velocity = Vector2.ZERO
	world.camera.position = at
	world.camera.reset_smoothing()
	world.queue_redraw()
func run() -> void:
	world = Scene.instantiate()
	world.options_path = "user://qa_video_preferences.cfg"
	world.manual_path = "user://qa_video_manual.json"
	world.night_path = "user://qa_video_night.json"
	root.add_child(world)
	world._present_title()
	await wait_frames(40)
	await tap(KEY_ENTER)
	await tap(KEY_ESCAPE)  # Skip the return to Solnae.
	await wait_frames(48)
	await tap(KEY_ENTER)
	await wait_frames(35)
	world.book._show_page(7)
	await wait_frames(48)
	await tap(KEY_J)
	place(world.PLOTS[3]+Vector2(0,12))
	await tap(KEY_E)
	await wait_frames(18)
	await tap(KEY_E)
	await wait_frames(22)
	var planted: bool = world.state.crop_states[3] == world.GameState.CropState.WATERED
	# Staging only: care on nine distinct days, crops ready to harvest, full ranch.
	for i in range(1,10): world.state.guardians.care(i)
	world.state.day=9
	world.state.minute_of_day = 660
	var ids := ["carrot","springbell","potato","lettuce","corn","buckwheat","honeybean","ember_pumpkin","tomato","cucumber","pepper","zucchini"]
	for i in range(12):
		world.state.crop_ids[i] = ids[i]
		world.state.crop_states[i] = world.GameState.CropState.RIPE
		world.state.tilled[i] = true
		world.state.crop_timers[i] = 0.0
	world.state.add_item("wood",40)
	world.state.vitals.refill()
	world.state.perform_action(11)
	for target in world.RANCH_TARGETS:
		if not world.state.animal_owned(target): world.state.perform_action(target)
	world.state.vitals.refill()
	world.state.tree_states[0] = world.GameState.TreeState.MATURE
	world.state.tree_states[1] = world.GameState.TreeState.MATURE
	place(world.WEST_PLOTS[3]+Vector2(0,15))
	await wait_frames(18)
	await tap(KEY_E)
	await wait_frames(35)
	place(Vector2(1150,370))
	await wait_frames(30)
	input_key(KEY_D,true)
	await wait_frames(35)
	input_key(KEY_D,false)
	await tap(KEY_P)
	await wait_frames(34)
	await tap(KEY_P)
	# Full game mine: keyboard entry, actual mining followed by an opt-in fight.
	place(world.MINE_GATE+Vector2(0,12))
	await tap(KEY_E)
	await wait_frames(20)
	for i in range(3):
		await tap(KEY_D)
		await wait_frames(5)
	await tap(KEY_E)
	await wait_frames(24)
	var mined: bool = world.state.item_count("copper") > 0
	world.state.mine.pos = Vector2i(12,6)
	await wait_frames(12)
	await tap(KEY_E)
	await wait_frames(30)
	await tap(KEY_2)
	await wait_frames(21)
	await tap(KEY_1)
	await wait_frames(25)
	await tap(KEY_1)
	await wait_frames(31)
	var fought: bool = world.state.item_count("prism") > 0
	await tap(KEY_ESCAPE)
	place(world.EXITS["village"])
	await tap(KEY_E)
	await wait_frames(23)
	input_key(KEY_D,true)
	await wait_frames(26)
	input_key(KEY_D,false)
	world.regions.avatar = world.RegionMap.NPC["village"][1]+Vector2(0,14)
	await tap(KEY_E)
	await wait_frames(32)
	await tap(KEY_ESCAPE)
	place(world.EXITS["creek"])
	await tap(KEY_E)
	await wait_frames(34)
	world.regions.avatar = world.RegionMap.FISHING["creek"]
	await wait_frames(16)
	await tap(KEY_E)
	await wait_frames(22)
	await tap(KEY_SPACE)
	for i in range(240):
		if world.angling.stage == Angling.Stage.BITE: break
		await process_frame
	input_key(KEY_SPACE,true)
	for i in range(600):
		if world.angling.stage == Angling.Stage.RESULT: break
		var should_hold: bool = world.angling.tension < 0.68
		if world.angling.held != should_hold:
			input_key(KEY_SPACE,should_hold)
		await process_frame
	input_key(KEY_SPACE,false)
	await wait_frames(56)
	var caught: bool = world.state.fishing.remaining(world.state.day) == 2 and not world.state.fishing.discovered().is_empty()
	var adult: bool = world.state.guardians.stage(world.state.guardians.active)==2
	print("PLAY VIDEO: planted=",planted," mined=",mined," victory=",fought," adult=",adult," caught=",caught)
	var ok := planted and mined and fought and adult and caught
	world.queue_free()
	await process_frame
	world=null
	Art.clear_cache()
	await process_frame
	quit(0 if ok else 1)
