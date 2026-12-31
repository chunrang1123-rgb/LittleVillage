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
func stage(day:int,minute:int,p:=Vector2(218,192)) -> void:
	var s=world.state
	s.day=day
	s.minute_of_day=minute
	s._clock_fraction=0.0
	var r=world.regions
	r.avatar=p
	r.pet_position=p-Vector2(0,25)
	r.message=""
	r._speech_left=0.0
	r._conversing=""

func run() -> void:
	world=Scene.instantiate()
	world.options_path="user://qa24_demo.cfg"
	world.manual_path="user://qa24_demo.json"
	world.night_path="user://qa24_auto.json"
	root.add_child(world)
	var s=world.state
	world.toolbelt_view.setup(world.toolbelt,"user://qa24_movie_tools.json")
	s.guardians.choose("baekho",1)
	world.title_screen.hide()
	var r=world.regions
	r.open_region(s,"village")
	stage(1,465)
	var start:Vector2=r.avatar
	var origin:=Vector2.ZERO
	for person in r.residents():
		if person.id=="mail": origin=person.pos
	await frames(106)
	var delivered:=false
	for person in r.residents():
		if person.id=="mail" and person.pos!=origin and person.spot=="post" and not person.walking: delivered=true
	mark(delivered,"mail arrives while avatar is still")
	await frames(186)
	mark(r.avatar==start and s.minute_of_day>=476,"clock and neighbours advance without player input")
	stage(2,533)
	await frames(108)
	mark(s.weather_name()=="Rain","spring rain")
	stage(3,373)
	for person in r.residents():
		if person.id=="farmer":
			r.avatar=person.pos+Vector2(18,4)
			r.pet_position=r.avatar+Vector2(0,-25)
	await frames(42)
	await tap(KEY_T)
	mark(s.life.remembered("farm"),"a shared first furrow")
	await frames(54)
	await tap(KEY_Q)
	mark(s.life.learned("farm"),"the farmer's lesson")
	await frames(50)
	await tap(KEY_O)
	await tap(KEY_1)
	await frames(38)
	await tap(KEY_ENTER)
	mark(s.life.active=="farm","equip tilling skill")
	await frames(59)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	world.message_time=0.0
	place(world.WEST_PLOTS[2]+Vector2(0,11))
	await frames(24)
	var before:int=s.vitals.stamina
	await tap(KEY_E)
	mark(s.tilled[6] and s.vitals.stamina==before-3,"reduced hoe cost (4 to 3)")
	await frames(25)
	await tap(KEY_E)
	await frames(19)
	await tap(KEY_E)
	await frames(32)
	place(world.WEST_PLOTS[3]+Vector2(0,11))
	await tap(KEY_E)
	await frames(37)
	mark(s.life.points("farm",s.progress)>=4 and s.life.rows(s)[0].detail.contains("4/8"),"four successful tasks")
	await tap(KEY_O)
	await frames(53)
	await tap(KEY_ESCAPE)
	r.open_region(s,"village")
	stage(30,710,Vector2(346,282))
	await frames(54)
	await tap(KEY_T)
	mark(s.life.remembered("forest"),"seasonal lunch at the pavilion")
	await frames(86)
	stage(65,959)
	await frames(109)
	mark(r.market_day(),"autumn market")
	await tap(KEY_ESCAPE)
	s.minute_of_day=1032
	s.add_item("shiitake",1)
	s.vitals.spend(36,7)
	place(world.SLEEP)
	world.message_time=0.0
	await frames(11)
	await tap(KEY_Y)
	await frames(15)
	await tap(KEY_F)
	for i in range(12):
		if world.porch.dish=="cook_shiitake_rice": break
		await tap(KEY_RIGHT)
	mark(world.porch.dish=="cook_shiitake_rice","select shiitake rice")
	await frames(25)
	await tap(KEY_SPACE)
	await frames(17)
	await tap(KEY_SPACE)
	await frames(51)
	await tap(KEY_SPACE)
	mark(s.item_count("cook_shiitake_rice")==1,"meal made")
	await frames(24)
	await tap(KEY_SPACE)
	mark(s.life.rows(s)[2].tasted,"first bite grants forest insight")
	await frames(38)
	await tap(KEY_ESCAPE)
	if world.porch.visible: await tap(KEY_Y)
	await tap(KEY_O)
	await tap(KEY_3)
	mark(world.skills_view.visible and world.skills_view.selected==2,"check two forest memories")
	await frames(66)
	await tap(KEY_ESCAPE)
	r.open_region(s,"village")
	stage(85,555)
	await frames(100)
	mark(s.weather_name()=="Snow","snowy village")
	stage(85,1115)
	await frames(78)
	stage(85,1320)
	await frames(51)
	mark(r.residents().is_empty(),"home for the night")
	print("VILLAGE VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(8)
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors>0 else 0)
