extends SceneTree
## Replay the family story with --fixed-fps 12 --script res://tools/record_family_day.gd
## or add --write-movie <path.avi>. The script uses separate save slots.
## Days between visits are condensed with real sleep, chats, gifts and dates.
## The test pantry, clock at arrival and player position are staged. No
## relationship values, child stages, memories or assisted plots are injected.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
const Farm = preload("res://scripts/game_state.gd")
var w
var s
var r
var book
var f
var checks:=0
var errors:=0
var rehearsal:=false

func _initialize()->void:
	run.call_deferred()

func frames(n:int)->void:
	for i in (mini(n,3) if rehearsal else n): await process_frame

func key(code:int,down:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	root.push_input(event,true)

func press(code:int,hold:=10)->void:
	key(code,true)
	await process_frame
	key(code,false)
	await frames(hold)

func click(point:Vector2,hold:=10)->void:
	for state in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.position=book.get_global_transform_with_canvas()*point
		event.pressed=state
		root.push_input(event,true)
	await frames(hold)

func check(ok:bool,what:String)->void:
	print("FAMILY ",Engine.get_process_frames()," D",s.day," ",what," ",ok)
	checks+=1
	if ok: return
	errors+=1
	printerr("FAIL ",what," ",book.page," ",book.note)

func scene(action:String)->void:
	check(book.visible and book.page=="scene" and book._choice==action,action+"  "+book._line)

func reach_day(to:int,visits:=false)->void:
	while s.day<to:
		s.sleep_until_morning()
		s.minute_of_day=600
		if visits:
			f.talk(s,0)
			f.gift(s,0,"carrot")
			if f.partner==0 and s.day<to and f.dates(0)<3: f.date(s,0)
	r.queue_redraw()
	w.queue_redraw()

func visit(day:int)->void:
	await press(KEY_F2,1)
	reach_day(day,true)
	await frames(10)
	await press(KEY_T,9)
	check(book.page=="person" and book.who==0 and book._near(),"at school")

func commit(number:int,action:String,wait_frames:=46)->void:
	await press(number,21)
	check(book.page=="ask" and book._choice==action,action+" confirmation")
	await press(KEY_Y,wait_frames)
	scene(action)

func home(day:int)->void:
	reach_day(day)
	s.minute_of_day=432
	w.player=w.START_POSITION
	w.facing=Vector2.RIGHT
	w.camera.position=w.player
	w.pet_at=w.player-Vector2(22,0)
	w._update_hud()
	w.queue_redraw()

func finish()->void:
	print("FAMILY REPLAY ",checks," checks, ",errors," failures, ",Engine.get_process_frames()," frames")
	w.queue_free()
	await process_frame
	book=null
	f=null
	w=null
	r=null
	s=null
	Art.clear_cache()
	quit(int(errors>0))

func run()->void:
	w=Scene.instantiate()
	var base:="user://family_replay_%d_"%OS.get_process_id()
	w.options_path=base+"options.cfg"
	w.manual_path=base+"manual.json"
	w.night_path=base+"dawn.json"
	root.add_child(w)
	w.toolbelt_view.setup(w.toolbelt,base+"belt.json")
	w.title_screen.hide()
	s=w.state
	r=w.regions
	f=s.family
	book=w.hearts
	s.start_farm()
	s.companion.adopt("dog")
	w._refresh_land()
	s.minute_of_day=600
	s.add_item("carrot",20)
	s.add_item("carrot_seed",1)
	r.open_region(s,"village")
	r.avatar=r.heart_location(s,0).pos-Vector2(76,0)
	r.pet_position=r.avatar-Vector2(22,0)
	r.message=""
	r.queue_redraw()
	await frames(23)
	await press(KEY_F2,34)
	check(book.visible and book.page=="list" and book._buttons.size()==6,"neighbours")
	await press(KEY_F2,3)
	check(not book.visible and not r.suspended,"close list")
	key(KEY_D,true)
	for tick in 7: await process_frame
	key(KEY_D,false)
	await frames(15)
	check(r.heart_near(0),"school door "+str(r.avatar))
	await press(KEY_T,25)
	check(book.visible and book.page=="person" and book.who==0,"first meeting")
	if not book.visible or book.page!="person":
		await finish()
		return
	await press(KEY_1,43)
	scene("talk")
	await click(book.NEXT.get_center(),6)
	check(book.page=="person","continue by mouse")
	await press(KEY_2,22)
	check(book.page=="gifts","gifts")
	await click(book._box_for(0).get_center(),19)
	check(book.page=="ask" and book._choice=="gift","select by mouse")
	await click(book.YES.get_center(),39)
	scene("gift")
	check(f.points(0)==5 and s.item_count("carrot")==19,"one gift")
	await visit(4)
	await press(KEY_3,51)
	scene("story")
	check(f.stories(0)==1,"first memory")
	await visit(8)
	await commit(KEY_4,"confess")
	check(f.partner==0 and f.dating_day==8,"dating")
	await visit(9)
	await press(KEY_5,49)
	scene("date")
	check(f.dates(0)==1,"first outing")
	await visit(11)
	await press(KEY_3,50)
	scene("story")
	check(f.stories(0)==2,"second memory")
	await visit(64)
	await commit(KEY_4,"propose")
	check(f.proposed==0 and f.spouse==-1,"engaged")
	await visit(65)
	await commit(KEY_4,"wedding",70)
	check(f.spouse==0 and f.married_day==65,"wedding")
	await press(KEY_F2,1)
	await press(KEY_ESCAPE,1)
	check(not book.visible and not r.visible,"back to farm")
	home(93)
	await frames(26)
	await press(KEY_F2,22)
	check(book.page=="home" and book.visible,"home album")
	await press(KEY_4,21)
	check(book.page=="names","child names")
	await commit(KEY_1,"welcome",51)
	check(f.children.size()==1 and f.child_stage(s,0)=="아기","baby")
	await press(KEY_F2,1)
	home(107)
	await frames(16)
	await press(KEY_F2,10)
	await press(KEY_5,13)
	await press(KEY_1,40)
	scene("child")
	check(f.child_stage(s,0)=="유아","toddler")
	await press(KEY_F2,1)
	home(177)
	await frames(18)
	await press(KEY_F2,14)
	await press(KEY_4,10)
	await commit(KEY_3,"welcome",42)
	check(f.children.size()==2 and f.helpers(s)==1,"little sibling")
	await press(KEY_F2,1)
	home(225)
	for i in Farm.LEGACY_PLOT_COUNT:
		var target:=Farm.plot_target(i)
		if not s.tilled[i]: s.perform_action(target)
		s.perform_action(target)
	await frames(24)
	check(s.crop_states.count(Farm.CropState.PLANTED)==Farm.LEGACY_PLOT_COUNT and f.helpers(s)==2,"two children, the four starter plots")
	await press(KEY_F2,18)
	await press(KEY_5,13)
	await press(KEY_1,41)
	scene("child")
	await press(KEY_ENTER,5)
	await press(KEY_ESCAPE,10)
	await press(KEY_1,44)
	scene("help_farm")
	check(s.crop_states.count(Farm.CropState.WATERED)==Farm.LEGACY_PLOT_COUNT and f.help_kind=="water","watering complete")
	await press(KEY_F2,9)
	for step in 3: await press(KEY_EQUAL,3)
	await frames(51)
	check(is_equal_approx(w.zoom_target,1.19),"yard zoom")
	check(not book.visible and f.help_day==225,"family in the yard")
	await finish()
