extends SceneTree
## Automated real-render QA walkthrough. Prepared late-game plots and livestock; travel shortened.
const Scene = preload("res://scenes/main.tscn")
const Angling = preload("res://scripts/creek_angling.gd")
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
	world.pet_at = at+Vector2(-18,3)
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
	await wait_frames(60)
	await tap(KEY_ENTER)
	await wait_frames(80)
	await tap(KEY_RIGHT)
	await wait_frames(28)
	await tap(KEY_LEFT)
	await wait_frames(25)
	await tap(KEY_ENTER)
	await wait_frames(36)
	await tap(KEY_J)
	# A genuine fresh-start sow and water action.
	await tap(KEY_U)
	place(world.PLOTS[3]+Vector2(0,12))
	await wait_frames(18)
	await tap(KEY_E)
	await wait_frames(28)
	await tap(KEY_E)
	await wait_frames(30)
	# QA-only staging: populate mature plots and unlock pens so their artwork
	# can be seen in one short preview without waiting several game seasons.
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
	place(Vector2(185,420))
	await wait_frames(35)
	input_key(KEY_S,true)
	await wait_frames(32)
	input_key(KEY_S,false)
	await wait_frames(12)
	place(world.WEST_PLOTS[3]+Vector2(0,15))
	await wait_frames(18)
	await tap(KEY_E)
	await wait_frames(36)
	place(Vector2(1150,365))
	await wait_frames(35)
	input_key(KEY_D,true)
	await wait_frames(36)
	input_key(KEY_D,false)
	await wait_frames(12)
	# Real mount acquire/toggle input; travel between landmarks compressed.
	place(world.BARN_STATION+Vector2(0,14))
	await tap(KEY_H)
	await tap(KEY_H)
	await wait_frames(12)
	place(Vector2(840,410))
	input_key(KEY_D,true)
	await wait_frames(48)
	input_key(KEY_D,false)
	await tap(KEY_H)
	place(world.EXITS["village"])
	await wait_frames(12)
	await tap(KEY_E)
	await wait_frames(25)
	input_key(KEY_D,true)
	await wait_frames(38)
	input_key(KEY_D,false)
	world.regions.avatar = world.RegionMap.NPC["village"][1]+Vector2(0,14)
	await wait_frames(12)
	await tap(KEY_E)
	await wait_frames(40)
	await tap(KEY_ESCAPE)
	place(world.EXITS["creek"])
	await wait_frames(10)
	await tap(KEY_E)
	await wait_frames(34)
	world.regions.avatar = world.RegionMap.FISHING["creek"]
	await wait_frames(20)
	await tap(KEY_E)
	await wait_frames(32)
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
	await wait_frames(70)
	print("PLAY VIDEO: catches=",world.state.fishing.discovered()," remaining=",world.state.fishing.remaining(world.state.day))
	quit(0 if world.state.fishing.remaining(world.state.day) == 2 and not world.state.fishing.discovered().is_empty() else 1)
