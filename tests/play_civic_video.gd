extends SceneTree
## Filmed in the running main scene. Cuts stage the clock, start positions
## and an injured player. No patrol, artwork or dialogue is composited.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
var world
var r
var s
var errors:=0

func _initialize()->void:
	run.call_deferred()

func frames(n:int)->void:
	for i in n: await process_frame

func key(k:int,down:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	root.push_input(e,true)

func press(k:int,n:=2)->void:
	key(k,true)
	await frames(n)
	key(k,false)
	await frames(2)

func mark(ok:bool,title:String)->void:
	print("CIVIC ",Engine.get_process_frames()," ",title," ",ok)
	if not ok: errors+=1

func cut(minute:int,p:Vector2)->void:
	s.minute_of_day=minute
	s._clock_fraction=0
	r.open_region(s,"village")
	r.avatar=p
	r.pet_position=p+Vector2(32,12)
	r.message=""
	r._speech_left=0
	r.queue_redraw()

func run()->void:
	world=Scene.instantiate()
	world.options_path="user://qa26_civic.cfg"
	world.manual_path="user://qa26_civic_save.json"
	world.night_path="user://qa26_civic_dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,"user://qa26_civic_belt.json")
	world.title_screen.hide()
	s=world.state
	r=world.regions
	s.guardians.choose("baekho",1)
	cut(490,Vector2(369,-152))
	var old:int=s.item_count("rice_ball")
	await frames(45)
	await press(KEY_A,8)
	await frames(38)
	mark(r._nearest().get("id","")=="courier","mail arrives by the tiled house")
	await press(KEY_T)
	mark(s.item_count("rice_ball")==old+1,"hand delivery")
	await frames(34)
	cut(504,Vector2(517,274))
	await frames(54)
	var seen:=[]
	for p in r.residents():
		if r.view.has_point(p.pos): seen.append(p.id)
	mark("constable" in seen and "firefighter" in seen,"both rounds by market "+str(seen))
	await press(KEY_M)
	await press(KEY_TAB)
	await press(KEY_5)
	mark(r.guide.civic and r.guide.selected==4,"locate the patrol")
	await frames(36)
	await press(KEY_4)
	mark(r.guide.selected==3,"locate the fire inspection")
	await frames(34)
	await press(KEY_ESCAPE)
	await press(KEY_D,12)
	await frames(28)
	s.vitals.stamina=2
	s.sleep_until_morning()
	s.vitals.damage(12)
	cut(679,Vector2(414,478))
	await frames(24)
	await press(KEY_M)
	await press(KEY_TAB)
	await press(KEY_6)
	mark(r.guide.civic and r.guide.selected==5,"find the clinic")
	await frames(39)
	await press(KEY_ENTER)
	await press(KEY_D,9)
	await frames(19)
	await press(KEY_E)
	mark(r.counter.visible and r.counter.office==5 and s.civic.sick,"examination")
	await frames(35)
	await press(KEY_ENTER)
	mark(s.vitals.health==s.vitals.max_health and not s.civic.sick,"care")
	await frames(37)
	await press(KEY_ESCAPE)
	await frames(26)
	print("CIVIC VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(4)
	s=null
	r=null
	world=null
	Art.clear_cache()
	quit(int(errors>0))
