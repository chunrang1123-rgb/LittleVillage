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
var errors := 0
func mark(ok: bool, title: String) -> void:
	print("SHOT ", Engine.get_process_frames(), " ", title, " ", ok)
	if not ok: errors += 1
const D=preload("res://scripts/district.gd")
func visit(p:Vector2)->void:
	world.regions.avatar=p
	world.regions.pet_position=p+Vector2(-27,3)
func run()->void:
	world=Scene.instantiate()
	world.options_path="user://qa26_demo.cfg"
	world.manual_path="user://qa26_manual.json"
	world.night_path="user://qa26_night.json"
	root.add_child(world)
	var s=world.state
	world.toolbelt_view.setup(world.toolbelt,"user://qa26_movie.json")
	s.guardians.choose("hyeonmu",1)
	world.title_screen.hide()
	var r=world.regions
	var v=r.estate
	s.minute_of_day=540
	r.open_region(s,"westfield")
	visit(D.entrance(D.SITES[4]))
	await frames(19)
	await tap(KEY_E)
	await frames(21)
	await tap(KEY_SPACE)
	await frames(14)
	await tap(KEY_SPACE)
	mark(s.coins==580,"apprentice")
	await frames(18)
	await tap(KEY_ESCAPE)
	for i in 7:
		s.sleep_until_morning()
		s.coop.act(s,4)
		s.coop.act(s,5)
	s.sleep_until_morning()
	s.coop.act(s,5)
	s.day=111
	s.minute_of_day=690
	s.coins=54000
	await frames(15)
	await tap(KEY_E)
	await tap(KEY_U)
	mark(not v.confirming and s.coop.stage(4)==0,"year one")
	await frames(25)
	await tap(KEY_ESCAPE)
	s.day=113
	s.minute_of_day=573
	s.add_item("carrot",1)
	s.add_item("springbell",1)
	s.add_item("shiitake",2)
	s.add_item("egg",5)
	s.add_item("milk",2)
	await frames(18)
	await tap(KEY_E)
	await tap(KEY_U)
	mark(v.confirming,"deed")
	await frames(22)
	await tap(KEY_ENTER)
	await frames(14)
	await tap(KEY_SPACE)
	mark(v.shop_view.visible and v.shop_view.staffing,"hiring")
	await frames(18)
	await tap(KEY_DOWN)
	await tap(KEY_ENTER)
	mark(s.coop.shop.staff==[1],"darae")
	await frames(25)
	await tap(KEY_TAB)
	await frames(14)
	await tap(KEY_RIGHT)
	await tap(KEY_DOWN)
	await tap(KEY_DOWN)
	await tap(KEY_RIGHT)
	await frames(27)
	await tap(KEY_ENTER)
	mark(s.coop.rows(s)[4].processing and s.coop.rows(s)[4].payout==956,"display "+str(s.coop.shop.basket)+" "+str(s.coop.rows(s)[4].payout))
	await frames(12)
	await tap(KEY_ESCAPE)
	await frames(24)
	s.tick(60)
	await frames(14)
	await tap(KEY_E)
	await frames(20)
	await tap(KEY_SPACE)
	mark(s.coins==30956,"staff paid")
	await frames(18)
	await tap(KEY_ESCAPE)
	s.day=169
	s.minute_of_day=662
	visit(D.entrance(D.SITES[5]))
	await frames(21)
	await tap(KEY_E)
	await tap(KEY_U)
	await tap(KEY_ENTER)
	await tap(KEY_TAB)
	mark(v.large,"land")
	await frames(16)
	await tap(KEY_SPACE)
	await frames(17)
	await tap(KEY_ENTER)
	mark(s.coop.field.crop=="buckwheat","first acreage")
	await frames(17)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	for j in 3:
		s.sleep_until_morning()
		s.coop.act(s,5)
		if j<2: s.coop.field.act(s)
	s.minute_of_day=634
	await frames(15)
	for j in 4: s.sleep_until_morning()
	s.minute_of_day=602
	await frames(21)
	s.coop.field.act(s)
	s.add_item("wood",18)
	s.add_item("iron",4)
	s.coins=31510
	s.coop.upgrade(s,5)
	s.coop.upgrade(s,5)
	s.day=225
	s.minute_of_day=534
	s.coop.field.act(s)
	mark(s.coop.field.size_tier==2,"mechanization")
	await frames(22)
	for j in 7: s.sleep_until_morning()
	s.coop.field.act(s)
	s.day=254
	s.minute_of_day=643
	s.coop.field.act(s)
	mark(s.coop.field.size_tier==3,"enterprise")
	await frames(20)
	for j in 7: s.sleep_until_morning()
	s.minute_of_day=633
	await frames(24)
	await tap(KEY_E)
	await tap(KEY_TAB)
	await frames(22)
	await tap(KEY_F)
	mark(v.field_confirm=="ship","direct shipping")
	await frames(23)
	var prior=s.coins
	await tap(KEY_ENTER)
	mark(s.coins==prior+22176 and not s.coop.field.planted(),"large sale")
	await frames(23)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	await frames(16)
	print("ENTERPRISE VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(6)
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors else 0)
