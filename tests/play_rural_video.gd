extends SceneTree
## Live inputs in the game renderer. Stock, locations, dates, one ripe bed
## and production time are staged to show a year's highlights in a minute.
## Test save paths are distinct. The final seasonal calls use ordinary sleep.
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
const Angling = preload("res://scripts/creek_angling.gd")
var errors := 0
func mark(ok: bool,title: String) -> void:
	print("SHOT ",Engine.get_process_frames()," ",title," ",ok)
	if not ok: errors += 1
func walk_to(i: int) -> void:
	var room = world.ranch_visit
	# Only the pilot chooses a destination. Movement and interactions run
	# through the same keys as an interactive player.
	for j in range(58):
		if not room.visible or room.occupants.size()<=i: break
		var delta: Vector2 = room.approach(i)-room.avatar
		if delta.length()<41 and room.nearest()==i: break
		key(KEY_W,delta.y< -6)
		key(KEY_S,delta.y>6)
		key(KEY_A,delta.x< -6)
		key(KEY_D,delta.x>6)
		await process_frame
	for code in [KEY_W,KEY_S,KEY_A,KEY_D]: key(code,false)
	await frames(3)
func visit(id: String) -> void:
	place(world.RANCH_ENTRANCES[id])
	await frames(21)
	await tap(KEY_V)
	mark(world.ranch_visit.visible and world.ranch_visit.house_id==id,id)
	await frames(19)
func run() -> void:
	world = Scene.instantiate()
	world.options_path = "user://qa_rural_video_prefs.cfg"
	world.manual_path = "user://qa_rural_video_manual.json"
	world.night_path = "user://qa_rural_video_night.json"
	root.add_child(world)
	var s = world.state
	world.title_screen.hide()
	s.guardians.choose("cheongryong",1)
	s.coins = 28000
	s.add_item("wood",40)
	s.add_item("feed",18)
	s.minute_of_day = 502
	for t in [15,32,33]: s.housing_buy(t)
	s.housing_upgrade("cow")
	for j in range(5): s.housing_buy(7)
	s.housing_build("grazing")
	for t in [13,14,17,13]: s.housing_buy(t)
	place(world.PLOTS[3]+Vector2(0,15))
	await frames(19)
	await tap(KEY_J)
	mark(world.book.visible,"spring diary")
	await frames(52)
	await tap(KEY_J)
	await tap(KEY_E)
	await frames(12)
	await tap(KEY_E)
	await frames(22)
	mark(s.crop_states[3]==s.CropState.WATERED,"bed")
	await visit("cow")
	await walk_to(0)
	await tap(KEY_E)
	mark(s.animal_state(7)==1,"single cow meal")
	await frames(28)
	s.tick(s.production_real_seconds(6.1))
	await tap(KEY_E)
	mark(s.item_count("milk")==1,"milk")
	await frames(30)
	await tap(KEY_ESCAPE)
	await visit("coop")
	await walk_to(0)
	await tap(KEY_E)
	mark(s.animal_state(12)==1,"feed chicken")
	await frames(29)
	await tap(KEY_V)
	mark(world.ranch_view.visible,"batch panel")
	await frames(30)
	await tap(KEY_ESCAPE)
	await visit("grazing")
	await walk_to(0)
	await tap(KEY_E)
	mark(s.animal_state(13)==1,"feed sheep")
	await frames(26)
	await tap(KEY_ESCAPE)
	s.day = 33
	s.minute_of_day = 640
	await tap(KEY_V)
	await frames(38)
	await tap(KEY_ESCAPE)
	place(world.FISHING_SPOT)
	await frames(12)
	await tap(KEY_E)
	mark(world.angling.visible,"pond")
	await frames(30)
	await tap(KEY_ESCAPE)
	world.regions.open_region(s,"reservoir")
	world.regions.avatar = world.RegionMap.FISHING["reservoir"]
	await frames(23)
	await tap(KEY_E)
	mark(world.angling.visible and world.angling._heading.text=="호수와 댐","reservoir")
	await frames(30)
	await tap(KEY_SPACE)
	for i in range(100):
		if world.angling.stage==Angling.Stage.BITE: break
		await process_frame
	await frames(7)
	key(KEY_SPACE,true)
	for i in range(365):
		if world.angling.stage==Angling.Stage.RESULT: break
		var hold: bool = world.angling.tension<0.68
		if world.angling.held!=hold: key(KEY_SPACE,hold)
		await process_frame
	key(KEY_SPACE,false)
	await frames(44)
	mark(s.fishing.remaining(s.day)==2 and not s.fishing.discovered().is_empty(),"landed")
	await tap(KEY_ESCAPE)
	s.day=54
	s.minute_of_day=1250
	place(world.FISHING_SPOT+Vector2(-26,14))
	world.message_time = 0
	key(KEY_A,true)
	await frames(15)
	key(KEY_A,false)
	await frames(24)
	s.day=65
	s.minute_of_day=630
	place(world.RANCH_ENTRANCES.grazing)
	await tap(KEY_V)
	await frames(46)
	await tap(KEY_ESCAPE)
	s.crop_ids[1]="ember_pumpkin"
	s.crop_states[1]=s.CropState.RIPE
	s.crop_timers[1]=0.0
	place(world.PLOTS[1]+Vector2(0,12))
	await frames(21)
	await tap(KEY_E)
	mark(s.item_count("ember_pumpkin")>0,"harvest")
	await frames(20)
	for k in ["ember_pumpkin","moonroot","wool"]: s.add_item(k,2)
	s.complete_seasonal_order(0)
	s.complete_seasonal_order(1)
	place(world.EXITS.village)
	await frames(9)
	await tap(KEY_E)
	world.regions.avatar=Vector2(217,186)
	await frames(12)
	await tap(KEY_E)
	mark(world.regions.visible and s.seasonal_order_completed(1),"village "+world.regions.message)
	await frames(53)
	await tap(KEY_ESCAPE)
	place(world.SLEEP)
	s.day=97
	s.minute_of_day=1034
	await frames(27)
	await tap(KEY_E)
	mark(world.phone.visible and s.day==98,"winter solstice")
	await frames(63)
	await tap(KEY_ENTER)
	await frames(30)
	mark(s.item_count("redbean_porridge")==1,"grandmother's gift")
	s.day=99
	s.minute_of_day=550
	key(KEY_S,true)
	await frames(16)
	key(KEY_S,false)
	key(KEY_A,true)
	await frames(23)
	key(KEY_A,false)
	await frames(11)
	await visit("grazing")
	key(KEY_D,true)
	await frames(14)
	key(KEY_D,false)
	await frames(25)
	await tap(KEY_ESCAPE)
	place(world.SLEEP)
	s.day=112
	s.minute_of_day=1130
	await frames(25)
	await tap(KEY_E)
	await frames(34)
	await tap(KEY_J)
	mark(s.day==113 and world.book.visible,"another spring")
	await frames(62)
	print("RURAL YEAR VIDEO failures ",errors)
	world.queue_free()
	await process_frame
	world=null
	s=null
	Art.clear_cache()
	quit(1 if errors>0 else 0)
