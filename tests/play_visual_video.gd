extends SceneTree
## Actual rendering and movement capture. Some stock and travel are staged
## solely to frame a number of locations within a short preview.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
var world
func _initialize() -> void:
	run.call_deferred()
func frames(n: int) -> void:
	for i in range(n): await process_frame
func key(code: int,down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)
func tap(code: int) -> void:
	key(code,true)
	await frames(2)
	key(code,false)
	await frames(2)
func place(p: Vector2) -> void:
	world.player = p
	world.pet_at = p+Vector2(-26,8)
	world.move_velocity = Vector2.ZERO
	world.camera.position = p
	world.camera.reset_smoothing()
	world.queue_redraw()
func run() -> void:
	world = Scene.instantiate()
	world.options_path = "user://qa_visual_video_prefs.cfg"
	world.manual_path = "user://qa_visual_video_manual.json"
	world.night_path = "user://qa_visual_video_night.json"
	root.add_child(world)
	world.title_screen.hide()
	world.state.guardians.choose("hyeonmu",world.state.day)
	world.state.coins = 6000
	world.state.add_item("wood",24)
	world.state.minute_of_day=530
	for i in range(4):
		world.state.crop_ids[i] = ["tomato","pepper","carrot","potato"][i]
		world.state.crop_states[i] = world.GameState.CropState.RIPE
	world.state.housing_buy(12)
	world.state.housing_buy(12)
	world.state.housing_buy(15)
	world.state.housing_build("grazing")
	world.state.housing_buy(13)
	world.state.housing_buy(14)
	place(world.START_POSITION)
	await frames(24)
	await tap(KEY_2)
	key(KEY_D,true)
	await frames(20)
	key(KEY_D,false)
	await tap(KEY_3)
	await frames(12)
	await tap(KEY_TAB)
	await frames(18)
	await tap(KEY_TAB)
	place(Vector2(1130,316))
	await frames(40)
	key(KEY_A,true)
	await frames(18)
	key(KEY_A,false)
	await frames(12)
	place(world.RANCH_ENTRANCES.coop)
	await tap(KEY_E)
	await frames(36)
	await tap(KEY_ESCAPE)
	place(world.MINE_GATE+Vector2(0,12))
	await tap(KEY_E)
	await frames(44)
	await tap(KEY_D)
	await frames(18)
	await tap(KEY_ESCAPE)
	place(world.FISHING_SPOT)
	await tap(KEY_E)
	await frames(40)
	await tap(KEY_SPACE)
	await frames(22)
	await tap(KEY_ESCAPE)
	var reduced := 0
	for sheet in Art.SHEETS:
		if Art.world_texture(sheet).get_width()<Art.texture(sheet).get_width():reduced+=1
	print("VISUAL PLAY VIDEO: ", reduced," / ",Art.SHEETS.size()," reduced in real GL")
	world.queue_free()
	await process_frame
	world=null
	Art.clear_cache()
	quit(0 if reduced==Art.SHEETS.size() else 1)
