extends SceneTree
## 16 fps. Prior practice days, the starting point and the cut to the creek
## are staged. Swimming, the full catch and the notebook use real keys.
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
	print("WATER ",Engine.get_process_frames()," ",title," ",ok)
	if not ok: errors+=1

func dive()->void:
	var d=r.diving
	var quartz:int=s.item_count("quartz")
	await press(KEY_D,10)
	await press(KEY_V)
	mark(d.visible and not d.started and d.capacity==16.0,"dive with rank 4")
	if not d.visible: return
	await frames(4)
	key(KEY_S,true)
	await frames(17)
	mark(d.carried==1,"collect first crystal")
	key(KEY_D,true)
	await frames(10)
	key(KEY_S,false)
	await frames(24)
	key(KEY_D,false)
	mark(d.carried==2,"collect second crystal "+str(d.swimmer))
	key(KEY_A,true)
	await frames(6)
	key(KEY_W,true)
	await frames(34)
	key(KEY_W,false)
	key(KEY_A,false)
	mark(d.finished and d.paid and s.dive_day==s.day and s.item_count("quartz")==quartz+2,"surface with quartz "+str(d.swimmer))
	mark(s.career.xp("water")==200 and s.career.level()==11 and s.vitals.max_stamina==130,"master water")
	await frames(11)
	await press(KEY_ENTER)
	mark(not d.visible,"exit")

func fish()->void:
	r.open_region(s,"creek")
	r.avatar=Vector2(388,171)
	r.pet_position=Vector2(366,171)
	await press(KEY_D,7)
	await press(KEY_E)
	var cast=world.angling
	mark(cast.active and cast.stage==cast.Stage.READY,"at pier "+str(r.avatar))
	if not cast.active: return
	await press(KEY_SPACE)
	mark(cast.stage==cast.Stage.WAIT,"cast")
	for i in 55:
		if cast.stage==cast.Stage.BITE: break
		await process_frame
	mark(cast.stage==cast.Stage.BITE,"bite")
	await frames(4)
	key(KEY_SPACE,true)
	mark(cast.stage==cast.Stage.REEL,"hook")
	for i in 160:
		if cast.stage!=cast.Stage.REEL: break
		if not cast.held and cast.tension<0.54: key(KEY_SPACE,true)
		elif cast.held and cast.tension>0.90: key(KEY_SPACE,false)
		await process_frame
	key(KEY_SPACE,false)
	mark(cast.stage==cast.Stage.RESULT and cast.outcome==1,"fish on line")
	await frames(21)
	mark(not cast.active and s.fishing.discovered().size()==1 and s.career.xp("water")==200,"fish awarded, capped skill")

func run()->void:
	world=Scene.instantiate()
	world.options_path="user://qa26_water.cfg"
	world.manual_path="user://qa26_water_save.json"
	world.night_path="user://qa26_water_dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,"user://qa26_water_belt.json")
	world.title_screen.hide()
	s=world.state
	r=world.regions
	s.guardians.choose("cheongryong",1)
	for i in range(1,100):
		s.day=i
		s.train_class("water",2)
	s.day=110
	s.vitals.refill()
	s.minute_of_day=646
	r.open_region(s,"coast")
	r.avatar=Vector2(342,213)
	r.pet_position=Vector2(310,213)
	mark(s.career.xp("water")==198 and s.career.level()==10,"99 days of practice")
	await frames(2)
	await dive()
	await fish()
	await press(KEY_O)
	await frames(2)
	await press(KEY_TAB)
	await press(KEY_6)
	var book=world.skills_view
	mark(book.visible and book.career_page and book.focus_class==5,"show mastery sheet")
	await frames(25)
	print("WATER VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(4)
	s=null
	r=null
	world=null
	Art.clear_cache()
	quit(int(errors>0))
