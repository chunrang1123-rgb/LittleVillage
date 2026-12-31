extends SceneTree
## Live Godot inputs and workshop actions. Resources, dates and positions are staged.
## This film uses isolated QA save paths.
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
var errors := 0
func mark(ok: bool, title: String) -> void:
	print("SHOT ", Engine.get_process_frames(), " ", title, " ", ok)
	if not ok: errors += 1

func run() -> void:
	world=Scene.instantiate()
	world.options_path="user://qa23_demo.cfg"
	world.manual_path="user://qa23_demo.json"
	world.night_path="user://qa23_auto.json"
	root.add_child(world)
	var s=world.state
	world.toolbelt_view.setup(world.toolbelt,"user://qa23_movie_tools.json")
	s.guardians.choose("baekho",1)
	world.title_screen.hide()
	s.coins=6800
	s.add_item("wood",18)
	s.add_item("iron",6)
	s.add_item("copper",4)
	s.minute_of_day=471
	place(world.START_POSITION)
	world.message_time=0.0
	await frames(35)
	key(KEY_D,true)
	await frames(20)
	key(KEY_D,false)
	await frames(6)
	mark(world._target()==0,"walking to vegetable bed")
	await tap(KEY_2)
	await tap(KEY_R)
	await frames(13)
	await tap(KEY_3)
	await tap(KEY_R)
	await frames(25)
	mark(s.crop_states[0]==2,"seed and water")
	await tap(KEY_I)
	await frames(23)
	await tap(KEY_TAB)
	await frames(8)
	await tap(KEY_TAB)
	mark(world.pack.visible and world.pack.tab==2,"tools")
	await frames(34)
	await tap(KEY_ESCAPE)
	await tap(KEY_N)
	await frames(13)
	await tap(KEY_SPACE)
	await frames(51)
	await tap(KEY_ESCAPE)
	# The cabin workshop and the western field.
	world._open_book(6)
	await frames(28)
	for action in ["mushrooms","tools","tools"]:
		world.book._workshop_action(action,world.book._page_generation)
		await frames(21)
	mark(s.tool_grade==3 and s.mushroom_day==1,"workshop")
	await tap(KEY_ESCAPE)
	place(world.WEST_PLOTS[2]+Vector2(0,12))
	await frames(15)
	await tap(KEY_X)
	mark(s.tilled[11],"powered plough")
	await frames(29)
	s.day=5
	s.minute_of_day=600
	world._open_book(6)
	await frames(23)
	world.book._workshop_action("mushrooms",world.book._page_generation)
	await frames(24)
	await tap(KEY_ESCAPE)
	mark(s.item_count("shiitake")==2,"grown mushrooms")
	s.add_item("carrot",7)
	s.add_item("milk",3)
	world.regions.open_region(s,"village")
	world.regions.avatar=world.regions.SHOPS[3][1]
	await frames(32)
	await tap(KEY_F)
	mark(world.stall.visible,"market day")
	await frames(23)
	await tap(KEY_RIGHT)
	await frames(16)
	await tap(KEY_ENTER)
	await frames(19)
	await tap(KEY_LEFT)
	await frames(13)
	var old_cash: int=s.coins
	await tap(KEY_ENTER)
	mark(s.coins==old_cash+720,"two carrots with 20 percent premium")
	await frames(26)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	s.day=29
	s.minute_of_day=733
	world.regions.open_region(s,"creek")
	await frames(17)
	await tap(KEY_N)
	await tap(KEY_SPACE)
	await frames(22)
	await tap(KEY_SPACE)
	await frames(21)
	await tap(KEY_F)
	await frames(10)
	await tap(KEY_SPACE)
	for i in range(94):
		if world.outing.creek.skip_window(): await tap(KEY_SPACE)
		await frames(1)
	mark(world.outing.creek.skips>=3,"water skips")
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	s.day=31
	s.minute_of_day=670
	world.regions.open_region(s,"coast")
	world.regions.avatar=Vector2(208,255)
	await frames(10)
	await tap(KEY_E)
	await frames(57)
	await tap(KEY_ESCAPE)
	s.day=57
	s.minute_of_day=953
	world.regions.open_region(s,"backmountain")
	world.regions.avatar=Vector2(312,230)
	await frames(21)
	await tap(KEY_E)
	mark(s.item_count("shiitake")==3,"autumn forest")
	await frames(31)
	await tap(KEY_ESCAPE)
	place(world.START_POSITION)
	await tap(KEY_N)
	await frames(8)
	await tap(KEY_SPACE)
	await frames(60)
	await tap(KEY_ESCAPE)
	s.day=87
	s.minute_of_day=776
	await frames(23)
	await tap(KEY_N)
	for i in range(3):
		await tap(KEY_SPACE)
		await frames(23)
	mark(s.snowman_stage==3,"snowman")
	await tap(KEY_F)
	await tap(KEY_SPACE)
	await frames(44)
	key(KEY_S,true)
	await frames(29)
	key(KEY_S,false)
	await frames(8)
	mark(world.outing.snow.hits>0,"snow fight")
	await tap(KEY_ESCAPE)
	await frames(26)
	# Finish the day with the mushrooms we did not sell.
	s.minute_of_day=1026
	s.vitals.spend(45,15)
	place(world.SLEEP)
	await frames(18)
	await tap(KEY_Y)
	await frames(33)
	await tap(KEY_F)
	for i in range(12):
		if world.porch.dish=="cook_shiitake_rice": break
		await tap(KEY_RIGHT)
	mark(world.porch.dish=="cook_shiitake_rice","choose supper")
	await frames(26)
	await tap(KEY_SPACE)
	await frames(25)
	await tap(KEY_SPACE)
	await frames(54)
	await tap(KEY_SPACE)
	mark(s.item_count("cook_shiitake_rice")==1,"supper served")
	await frames(64)
	await tap(KEY_SPACE)
	mark(s.item_count("cook_shiitake_rice")==0,"supper shared")
	await frames(39)
	await tap(KEY_ESCAPE)
	await frames(62)
	print("SEASONS VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(8)
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors>0 else 0)
