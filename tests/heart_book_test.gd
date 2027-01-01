extends SceneTree
## Exercise the live Main input stack, not separate instances of the overlays.
## Set dates and positions, then use the same buttons as in a desktop session.
const Scene:=preload("res://scenes/main.tscn")
const State:=preload("res://scripts/game_state.gd")
const Art:=preload("res://scripts/minhwa_art.gd")
var w
var farm:State
var area
var checks:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	errors+=1
	if errors<=15: printerr("FAIL ",note)

func key(code:int,pressed:bool)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=pressed
	root.push_input(event,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func run()->void:
	var prefix:="user://qa_heart_book_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	w=Scene.instantiate()
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"dawn.json"
	w.options_path=prefix+"options.cfg"
	root.add_child(w)
	w.set_physics_process(false)
	w.toolbelt_view._layout_path=prefix+"tools.json"
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	farm=w.state
	area=w.regions
	var ui=w.hearts
	var kin=farm.family
	farm.minute_of_day=600
	farm.add_item("carrot",18)
	var initial:=farm.snapshot()
	tap(KEY_F2)
	check(ui.visible and ui.page=="list" and ui._buttons.size()==6,"farm album")
	tap(KEY_3)
	tap(KEY_ENTER)
	check(ui.who==2,"third portrait")
	tap(KEY_1)
	check(not ui.note.is_empty() and kin.points(2)==0,"cannot talk remotely")
	tap(KEY_F2)
	check(not ui.visible and initial==farm.snapshot(),"browse safely")
	check(area.open_region(farm,"village"),"enter village")
	area.set_process(false)
	area.avatar=Vector2(63,240)
	tap(KEY_F2)
	check(ui.visible and ui.page=="list","village album")
	tap(KEY_1)
	tap(KEY_ENTER)
	tap(KEY_6)
	check(not ui.visible and area.guide.goal!="" and not area.suspended,"set tracking pin")
	area.avatar=area.heart_location(farm,0).pos+Vector2(-18,2)
	tap(KEY_T)
	check(ui.visible and ui.who==0 and ui.page=="person" and area.browsing(),"hello at school")
	w._physics_process(8)
	check(farm.minute_of_day==600,"no time leak")
	tap(KEY_1)
	check(ui.page=="scene" and kin.points(0)==2,"greet")
	tap(KEY_ENTER)
	tap(KEY_1)
	check(ui.page=="person" and kin.points(0)==2,"daily limit")
	tap(KEY_2)
	tap(KEY_1)
	check(ui.page=="ask" and not ui._confirm,"gift pending")
	tap(KEY_ENTER)
	check(ui.page=="gifts" and farm.item_count("carrot")==18,"confirmation defaults to later")
	tap(KEY_1)
	tap(KEY_Y)
	check(farm.item_count("carrot")==17 and kin.points(0)==5,"one gift")
	tap(KEY_ENTER)
	tap(KEY_4)
	check(ui.page=="person" and kin.partner==-1,"too early")
	tap(KEY_F2)
	for day in range(2,65):
		farm.day=day
		area.avatar=area.heart_location(farm,0).pos
		tap(KEY_F2)
		check(ui.visible and ui.who==0 and ui.page=="person","meet again day %d"%day)
		tap(KEY_1)
		tap(KEY_ENTER)
		if day<=14:
			tap(KEY_2)
			tap(KEY_1)
			tap(KEY_Y)
			tap(KEY_ENTER)
		if day==4 or day==12:
			tap(KEY_3)
			check(ui.page=="scene" and kin.stories(0)==(1 if day==4 else 2),"memory")
			tap(KEY_ENTER)
		if day==8:
			tap(KEY_4)
			tap(KEY_ESCAPE)
			check(kin.partner==-1,"cancel confession")
			tap(KEY_4)
			tap(KEY_Y)
			check(kin.partner==0 and ui.page=="scene","steady couple")
			tap(KEY_ENTER)
		if day in [9,10,11]:
			tap(KEY_5)
			check(ui.page=="scene","shared outing")
			tap(KEY_ENTER)
		if day in [22,63,64]:
			tap(KEY_4)
			if day<64: check(ui.page=="person" and kin.proposed==-1 and "56일" in ui.note,"wait two seasons")
			else:
				tap(KEY_Y)
				check(ui.page=="scene" and kin.proposed==0 and kin.spouse==-1,"proposal")
		tap(KEY_F2)
	farm.day=65
	area.avatar=area.heart_location(farm,0).pos
	tap(KEY_F2)
	tap(KEY_4)
	tap(KEY_Y)
	check(kin.spouse==0 and ui.page=="scene" and ui._image==0,"wedding")
	tap(KEY_ENTER)
	tap(KEY_2)
	check(kin.help_day==0,"no remote family work")
	tap(KEY_F2)
	area.close_region()
	farm.day=93
	farm.minute_of_day=600
	tap(KEY_F2)
	check(ui.page=="home","household after marriage")
	tap(KEY_4)
	check(ui.page=="home" and not ui.note.is_empty(),"spouse working")
	tap(KEY_F2)
	farm.minute_of_day=1050
	tap(KEY_F2)
	tap(KEY_4)
	tap(KEY_1)
	check(ui.page=="ask" and kin.children.is_empty(),"name before welcome")
	tap(KEY_Y)
	check(ui.page=="scene" and kin.children.size()==1 and kin.children[0].name==kin.CHILD_NAMES[0],"welcome")
	tap(KEY_F2)
	farm.day=177
	farm.minute_of_day=1090
	tap(KEY_F2)
	tap(KEY_4)
	tap(KEY_1)
	check(ui.page=="names","reject duplicate")
	tap(KEY_2)
	tap(KEY_Y)
	check(ui.page=="scene" and kin.children.size()==2,"sibling")
	tap(KEY_ENTER)
	tap(KEY_5)
	tap(KEY_1)
	check(ui.page=="scene" and "어린이" in ui._heading,"first child")
	tap(KEY_ENTER)
	tap(KEY_2)
	check(ui.page=="scene" and "아기" in ui._heading,"second child")
	tap(KEY_ESCAPE)
	tap(KEY_ESCAPE)
	tap(KEY_2)
	check(ui.page=="scene" and kin.help_day==177 and kin.help_kind=="forage","forage")
	tap(KEY_ENTER)
	var saved:=farm.snapshot()
	tap(KEY_2)
	tap(KEY_7)
	check(ui.page=="scene" and kin.spouse==0 and saved==farm.snapshot(),"album readonly and one activity")
	tap(KEY_F2)
	check(not ui.visible and not w._modal_open(),"close")
	var reloaded:=State.new()
	check(reloaded.restore(saved) and reloaded.snapshot()==saved,"family roundtrip")
	w.queue_free()
	await process_frame
	await process_frame
	Art.clear_cache()
	print("HEART BOOK ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
