extends SceneTree
## The live Main scene drives actions, skill menu, travel, rest and night return.
const Scene=preload("res://scenes/main.tscn")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var w
var area
var farm:Farm
var checks:=0
var errors:=0
var rescued:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func key(code:int,pressed:bool,echo:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	e.echo=echo
	root.push_input(e,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func place(region:String)->void:
	area.open_region(farm,region)
	area.set_process(false)
	area.avatar=Vector2(390,194)
	area.pet_position=area.avatar-Vector2(20,4)
	check(not area.blocked(area.avatar) and not area.blocked(area.wild.pos),"unobstructed trail "+region)

func run()->void:
	var prefix:="user://qa_wild_%d_%d_"%[OS.get_process_id(),Time.get_ticks_usec()]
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
	area.wild_rescued.connect(func():rescued+=1)
	place("backmountain")
	var wild=area.wild
	var before:=farm.snapshot()
	for i in 10: area._process(1.0)
	check(not wild.active and farm.snapshot()==before,"spirit does not aggro outdoors")
	tap(KEY_Q)
	check(not wild.active and farm.snapshot()==before,"Q cannot initiate combat")
	area.avatar=area.HILLSIDE
	tap(KEY_SPACE)
	check(not wild.active and farm.snapshot()==before,"far attack does not start")
	tap(KEY_E)
	check(not farm.hillside_ready(),"normal gathering before challenge")
	area.avatar=Vector2(390,194)
	check(area.hint().contains("Space"),"opt-in prompt")
	before=farm.snapshot()
	tap(KEY_SPACE)
	var after_hit:int=wild.hp
	check(wild.active and wild.phase=="warn" and after_hit==22-5-farm.guardians.attack_bonus(),"first strike is opt-in plus guardian")
	tap(KEY_Q)
	tap(KEY_SPACE)
	check(after_hit==wild.hp and farm.snapshot()==before,"shared cooldown blocks repeated attacks")
	tap(KEY_O)
	var duration:float=wild.remaining
	w._physics_process(91.0)
	area._process(2.0)
	check(w.skills_view.visible and area.suspended and wild.remaining==duration and farm.snapshot()==before,"O pauses combat and clock")
	tap(KEY_ESCAPE)
	check(not area.suspended and area.visible and wild.active,"Esc closes just the skills panel")
	area._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	area._process(1.0)
	check(wild.remaining==duration,"focus loss pauses encounter")
	area._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	key(KEY_W,true)
	for i in 8: area._process(1.0/16.0)
	key(KEY_W,false)
	check(area.avatar.y<162,"movement during combat")
	key(KEY_SPACE,true,true)
	key(KEY_SPACE,false)
	check(wild.hp==after_hit,"key repeat does not auto fire")
	area._process(0.85)
	check(wild.phase=="rest" and farm.vitals.health==30 and wild.pos.x<390,"sidestep a locked dash")
	check(not area.blocked(wild.pos),"dash respects terrain")
	tap(KEY_Q)
	check(wild.hp<after_hit and farm.vitals.mana==32,"ranged magic costs mana")
	area._process(0.65)
	tap(KEY_Q)
	check(not wild.active and farm.wild_days==[1,0] and farm.item_count("shiitake")==1,"forest victory")
	var won:=farm.snapshot()
	check(Farm.new().restore(won),"victory can be saved")
	place("backmountain")
	tap(KEY_SPACE)
	check(not wild.active and farm.snapshot()==won,"no same-day repeats on reopening")
	area.avatar=area.GATES.backmountain[1][1]
	tap(KEY_E)
	check(area.id=="range" and wild.available(area),"independent mountain challenge")
	place("range")
	tap(KEY_SPACE)
	tap(KEY_C)
	tap(KEY_T)
	tap(KEY_E)
	check(farm.snapshot()==won and wild.active,"combat cannot trigger rest, NPC or mine")
	area._process(1.30)
	check(farm.vitals.health==24 and wild.phase=="rest","a crossing dash deals damage once")
	area._process(0.25)
	check(farm.vitals.health==24,"no continual collision damage")
	tap(KEY_X)
	check(area.visible and area.id=="range" and not wild.active and farm.wild_days[1]==0,"X retreats locally")
	farm.vitals.mana=0
	tap(KEY_SPACE)
	area._process(0.45)
	var old:int=wild.hp
	tap(KEY_Q)
	check(wild.hp==old and farm.vitals.mana==0 and wild.cooldown==0,"insufficient mana is safe")
	tap(KEY_ESCAPE)
	check(not area.visible and w.player==w.EXITS.backmountain and not wild.active,"Esc returns to farm")
	place("range")
	farm.vitals.health=4
	tap(KEY_SPACE)
	area._process(1.15)
	check(rescued==1 and not area.visible and w.player==w.EXITS.backmountain and farm.vitals.health==1,"KO safely returns without healing exploit")
	check(farm.wild_days==[1,0] and farm.item_count("quartz")==0,"no reward on failure")
	place("range")
	tap(KEY_SPACE)
	check(not wild.active,"no immediate knockout loop")
	farm.vitals.refill()
	farm.add_item("quartz",Farm.MAX_ITEM_COUNT-1)
	tap(KEY_SPACE)
	check(not wild.active and farm.wild_days[1]==0,"no lost day when bag full")
	farm.remove_item("quartz",Farm.MAX_ITEM_COUNT-1)
	tap(KEY_SPACE)
	for i in 12:
		if not wild.active: break
		area._process(0.46)
		tap(KEY_SPACE)
	check(not wild.active and farm.item_count("quartz")==2 and farm.wild_days==[1,1],"melee-only victory in range")
	area.avatar=area.MINE
	tap(KEY_E)
	check(w.mine_view.visible and not area.visible,"separate mine still opens")
	w.mine_view.force_exit()
	farm.sleep_until_morning()
	place("backmountain")
	tap(KEY_SPACE)
	check(wild.active,"challenge returns tomorrow")
	farm.minute_of_day=119
	w._physics_process(1.1)
	check(not area.visible and not wild.active and farm.day==3 and farm.minute_of_day==360,"02:00 ends battle and sends player home")
	place("village")
	before=farm.snapshot()
	tap(KEY_SPACE)
	check(not wild.active and before==farm.snapshot(),"no skirmishes in town")
	for path in [w.options_path,w.manual_path,w.night_path,w.toolbelt_view._layout_path]:
		for suffix in ["",".bak",".tmp",".rollback"]:
			if FileAccess.file_exists(path+suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	w.queue_free()
	await process_frame
	w=null
	area=null
	farm=null
	wild=null
	Art.clear_cache()
	print("WILD ENCOUNTER ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
