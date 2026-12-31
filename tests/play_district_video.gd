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
	world.options_path="user://qa25_demo.cfg"
	world.manual_path="user://qa25_record.json"
	world.night_path="user://qa25_night.json"
	root.add_child(world)
	var s=world.state
	world.toolbelt_view.setup(world.toolbelt,"user://qa25_movie.json")
	s.guardians.choose("hyeonmu",1)
	world.title_screen.hide()
	var r=world.regions
	s.day=1
	s.minute_of_day=1101
	s.vitals.spend(42,5)
	r.open_region(s,"village")
	visit(Vector2(120,180))
	await frames(22)
	await tap(KEY_M)
	await tap(KEY_4)
	await frames(31)
	await tap(KEY_ENTER)
	mark(r.guide.goal=="돌담찌개","directions")
	var door:=D.entrance(D.DINERS[3])
	# Derive the input window from the current village and walking pace. Wait
	# for actual arrival on each axis so a wall still fails the shot.
	var step:float=s.rider.speed(false)/24.0
	key(KEY_D,true)
	for i in range(ceili((door.x-r.avatar.x)/step)+24):
		if r.avatar.x>=door.x-7: break
		await frames(1)
	key(KEY_D,false)
	key(KEY_W,true)
	for i in range(ceili((r.avatar.y-door.y)/step)+24):
		if r.avatar.y<=door.y+6: break
		await frames(1)
	key(KEY_W,false)
	await frames(13)
	mark(r.avatar.distance_to(door)<=10.0 and r.id=="village","cross town "+str(r.avatar))
	await tap(KEY_E)
	mark(r.dining.visible and r.dining.shop==3,"kimchi")
	await frames(30)
	await tap(KEY_ENTER)
	mark(s.coins==210,"meal served")
	await frames(21)
	await tap(KEY_ESCAPE)
	s.minute_of_day=1170
	visit(D.entrance(D.DINERS[2]))
	await frames(28)
	await tap(KEY_E)
	await tap(KEY_2)
	await frames(21)
	await tap(KEY_ESCAPE)
	await tap(KEY_ESCAPE)
	s.sleep_until_morning()
	s.minute_of_day=505
	r.open_region(s,"westfield")
	visit(D.entrance(D.SITES[0]))
	await frames(19)
	await tap(KEY_M)
	await tap(KEY_1)
	await frames(24)
	await tap(KEY_ENTER)
	for i in 6:
		visit(D.entrance(D.SITES[i]))
		s.minute_of_day=506+i*88
		await frames(14 if i==0 else 12)
		var before=s.coins
		await tap(KEY_E)
		if i==0: await frames(21)
		await tap(KEY_SPACE)
		if i==0: await frames(16)
		await tap(KEY_SPACE)
		mark(s.coins==before+s.coop.SITES[i].wage,"shift "+str(i))
		await frames(20 if i==0 else 6)
		await tap(KEY_ESCAPE)
	s.sleep_until_morning()
	s.minute_of_day=619
	# Revisit this shoot after the first-year apprenticeship added in 0.2.6.
	for i in 6:
		s.coop.act(s,0)
		s.sleep_until_morning()
	s.day=113
	s.coins=20000
	s.add_item("carrot",4)
	s.add_item("wood",3)
	visit(D.entrance(D.SITES[0]))
	await frames(21)
	await tap(KEY_E)
	await frames(18)
	await tap(KEY_SPACE)
	await frames(16)
	await tap(KEY_SPACE)
	mark(s.coop.rows(s)[0].can_upgrade,"second day")
	await frames(19)
	await tap(KEY_U)
	mark(r.estate.confirming,"buy prompt")
	await frames(27)
	await tap(KEY_ENTER)
	mark(s.coop.stage(0)==1,"bought")
	await frames(23)
	await tap(KEY_SPACE)
	mark(s.coop.rows(s)[0].processing,"juice")
	await frames(20)
	await tap(KEY_ESCAPE)
	await frames(16)
	s.tick(60)
	await tap(KEY_E)
	await frames(18)
	await tap(KEY_SPACE)
	mark(s.coop.rows(s)[0].can_upgrade,"sold")
	await frames(21)
	await tap(KEY_U)
	await frames(22)
	await tap(KEY_ENTER)
	mark(s.coop.stage(0)==2,"upgrade")
	await frames(22)
	await tap(KEY_ESCAPE)
	await frames(36)
	print("DISTRICT VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(8)
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors else 0)
