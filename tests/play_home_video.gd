extends SceneTree
## Live input replay for the house and henhouse. The calendar, stock and
## starting positions are staged. Construction uses the player controls.
## Save paths are isolated from normal play.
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

func visit_porch(quarter: int, length: int) -> void:
	await tap(KEY_Y)
	mark(world.porch.visible and world.porch.season == quarter and world.porch.has_ambience(), "porch %d" % quarter)
	await frames(length)
	await tap(KEY_Y)
	mark(not world._modal_open(),"stand up")

func expand_home(level: int) -> void:
	await tap(KEY_V)
	mark(world.home_view.visible,"house register")
	await frames(49)
	await tap(KEY_ENTER)
	await frames(11)
	await tap(KEY_LEFT)
	await frames(16)
	await tap(KEY_ENTER)
	mark(world.state.home_level==level,"home %d" % level)
	await frames(22)
	await tap(KEY_ESCAPE)
	await frames(40)

func run() -> void:
	world = Scene.instantiate()
	world.options_path = "user://qa_home_video_prefs.cfg"
	world.manual_path = "user://qa_home_video_manual.json"
	world.night_path = "user://qa_home_video_night.json"
	root.add_child(world)
	var s = world.state
	world.title_screen.hide()
	s.guardians.choose("baekho",1)
	s.coins = 5600
	s.add_item("wood",30)
	s.add_item("iron",3)
	s.minute_of_day = 506
	place(world.SLEEP+Vector2(0,53))
	world.message_time=0
	await frames(14)
	key(KEY_W,true)
	await frames(15)
	key(KEY_W,false)
	await frames(22)
	mark(world._target()==19, "arrive on foot")
	await tap(KEY_J)
	mark(world.book.visible, "open diary")
	await frames(60)
	await tap(KEY_J)
	await visit_porch(0,106)
	await expand_home(2)
	s.day = 31
	s.minute_of_day = 905
	await frames(18)
	await visit_porch(1,114)
	place(world.RANCH_ENTRANCES.coop)
	s.day = 35
	s.minute_of_day = 615
	await frames(38)
	await tap(KEY_E)
	mark(world.ranch_view.visible and s.housing_capacity("coop")==4,"small coop")
	await frames(12)
	world.ranch_view._build.grab_focus()
	await frames(38)
	await tap(KEY_ENTER)
	mark(s.housing_capacity("coop")==8 and s.housing_count("coop")==1,"new wings and original hen")
	await frames(37)
	await tap(KEY_ESCAPE)
	await frames(42)
	s.day = 66
	s.minute_of_day = 1058
	place(world.SLEEP)
	await frames(18)
	await expand_home(3)
	await visit_porch(2,112)
	s.day = 85
	s.minute_of_day = 956
	await frames(37)
	await visit_porch(3,130)
	await frames(13)
	await tap(KEY_K)
	await frames(21)
	mark(FileAccess.file_exists(world.manual_path),"save")
	print("HOME VIDEO failures ",errors)
	world.queue_free()
	await frames(10)
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors>0 else 0)
