extends SceneTree
## Automated real-render QA walkthrough. Some travel is skipped between scenes.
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
	await tap(KEY_U)
	await wait_frames(20)
	input_key(KEY_D,true)
	await wait_frames(35)
	input_key(KEY_D,false)
	await tap(KEY_Z)
	input_key(KEY_A,true)
	await wait_frames(38)
	input_key(KEY_A,false)
	await tap(KEY_Z)
	place(world.EXITS["village"])
	await wait_frames(16)
	await tap(KEY_E)
	await wait_frames(40)
	input_key(KEY_D,true)
	await wait_frames(40)
	input_key(KEY_D,false)
	await wait_frames(12)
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
