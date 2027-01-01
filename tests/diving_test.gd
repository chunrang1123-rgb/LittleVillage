extends SceneTree
## Run the real map and diving key handlers. The only commit is a return to the float.
const Scene=preload("res://scenes/main.tscn")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var w
var r
var d
var f:Farm
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.keycode=code
	e.pressed=pressed
	root.push_input(e,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func swim(code:int,seconds:float)->void:
	key(code,true)
	d._process(seconds)
	key(code,false)

func enter(id:String)->void:
	r.open_region(f,id)
	r.set_process(false)
	tap(KEY_V)
	d.set_process(false)

func run()->void:
	var prefix:="user://qa_dive_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
	w=Scene.instantiate()
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"night.json"
	w.options_path=prefix+"settings.cfg"
	root.add_child(w)
	w.set_physics_process(false)
	w.toolbelt_view._layout_path=prefix+"belt.json"
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_ENTER)
	if w.guardians_view.choosing_friend:tap(KEY_ENTER)
	f=w.state
	r=w.regions
	d=r.diving
	enter("village")
	check(not d.visible and not r.suspended,"no dive in town")
	enter("coast")
	check(d.visible and r.suspended and r.browsing() and d.capacity==12,"coast dive")
	var before:=f.snapshot()
	var origin:Vector2=r.avatar
	w._physics_process(151)
	d._process(9.0)
	tap(KEY_E)
	tap(KEY_O)
	tap(KEY_C)
	tap(KEY_K)
	check(not d.started and d.oxygen==12 and not w.skills_view.visible,"time waits for first movement")
	check(f.snapshot()==before and r.avatar==origin and not FileAccess.file_exists(w.manual_path),"map clock and shortcuts suspended")
	swim(KEY_S,1.2)
	check(d.carried==1 and not d.finished and f.item_count("quartz")==0,"pickup is provisional")
	d._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var air:float=d.oxygen
	d._process(3.0)
	d._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(d.oxygen==air,"alt-tab pauses oxygen")
	tap(KEY_ESCAPE)
	check(f.snapshot()==before and r.visible and not r.browsing() and not r.suspended,"abort returns safely with no claim")
	enter("creek")
	swim(KEY_DOWN,1.20)
	d._process(20)
	check(d.finished and not d.paid and d.oxygen==0 and before==f.snapshot(),"no treasure without oxygen")
	tap(KEY_ENTER)
	enter("reservoir")
	key(KEY_S,true)
	d._process(0.2)
	key(KEY_S,false)
	d.swimmer=d.hazard(0)
	air=d.oxygen
	d._process(0.01)
	check(is_equal_approx(d.oxygen,air-2.01),"swirling water costs two seconds")
	d._process(0.1)
	check(is_equal_approx(d.oxygen,air-2.11),"hazard grace period")
	tap(KEY_ESCAPE)
	f.add_item("quartz",f.MAX_ITEM_COUNT)
	before=f.snapshot()
	enter("coast")
	swim(KEY_S,1.2)
	swim(KEY_W,1.2)
	check(d.finished and not d.paid and before==f.snapshot(),"full bags retain daily opportunity")
	tap(KEY_ESCAPE)
	f.remove_item("quartz",f.MAX_ITEM_COUNT)
	enter("creek")
	var now:int=f.minute_of_day
	swim(KEY_DOWN,1.2)
	swim(KEY_UP,1.2)
	check(d.finished and d.paid and f.dive_day==f.day and f.career.xp("water")==2,"return claims and trains")
	check(f.minute_of_day==now and f.item_count("quartz")==1,"actual loot and no clock leak")
	d._process(8)
	tap(KEY_ENTER)
	check(f.item_count("quartz")==1 and not d.visible and r.visible,"settle exactly once")
	enter("coast")
	check(not d.visible and not r.suspended,"daily cap shared across regions")
	var copy:=Farm.new()
	check(copy.restore(f.snapshot()) and copy.dive_day==f.day,"dive record persisted")
	f.sleep_until_morning()
	var miss:=f.fishing.attempt(f,false,-1)
	check(miss.ok and not miss.caught and f.career.xp("water")==2,"fishing miss has no mastery")
	var hit:=f.fishing.attempt(f,true,1)
	check(hit.caught and f.career.xp("water")==4,"fishing catches train water")
	enter("reservoir")
	check(d.visible,"next morning reopens")
	tap(KEY_ESCAPE)
	for i in 150:
		f.day+=1
		f.train_class("water",2)
		f.train_class("hunt",2)
	enter("coast")
	check(d.capacity==18 and f.career.bonus("water")==3,"master diver gets six extra seconds")
	swim(KEY_S,1.2)
	swim(KEY_D,2.05)
	swim(KEY_S,0.36)
	swim(KEY_D,2.05)
	swim(KEY_W,0.40)
	check(d.carried==3 and not d.finished,"three distinct crystals")
	swim(KEY_A,4.10)
	swim(KEY_W,1.2)
	check(d.paid and f.item_count("quartz")==4,"all crystals credited")
	tap(KEY_ENTER)
	w.angling.open_cast(f)
	check(is_equal_approx(w.angling.hook_time,1.55+w.angling.support*0.027),"three tenths more hook window")
	w.angling.close_cast()
	r.open_region(f,"range")
	r.avatar=Vector2(390,194)
	tap(KEY_SPACE)
	check(r.wild.hp==34-5-3-f.guardians.attack_bonus(),"hunter strike bonus")
	r._process(0.45)
	tap(KEY_Q)
	check(r.wild.hp==34-5-3-10-3-2*f.guardians.attack_bonus(),"hunter magic bonus")
	for path in [w.options_path,w.manual_path,w.night_path,w.toolbelt_view._layout_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	d=null
	r=null
	f=null
	Art.clear_cache()
	print("DIVING ",checks," checks, ",failures," failures")
	quit(int(failures>0))
