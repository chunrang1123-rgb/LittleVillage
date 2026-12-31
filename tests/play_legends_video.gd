extends SceneTree
## Capture at 16 fps. Cuts set the calendar, approach positions and supplies.
## All greetings, gifts, attacks, dodges and guardian challenges use live input.
const Scene=preload("res://scenes/main.tscn")
const Art=preload("res://scripts/minhwa_art.gd")
const NAMES:=["어둑시니","이무기","호랑이"]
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
	print("LEGENDS ",Engine.get_process_frames()," ",title," ",ok)
	if not ok: errors+=1

func cut(region:String,day:int,minute:int,p:Vector2)->void:
	s.day=day
	s.minute_of_day=minute
	s._clock_fraction=0
	r.open_region(s,region)
	r.avatar=p
	r.pet_position=p+Vector2(-27,8)
	r.message=""
	r.queue_redraw()

func goblin()->void:
	var stones:int=s.item_count("quartz")
	for i in 3:
		cut("backmountain",[1,57,85][i],[482,904,1028][i],Vector2(146 if i==0 else 172,185))
		await press(KEY_D,10 if i==0 else 4)
		await press(KEY_E)
		mark(s.goblin.visits==i+1,"greeting "+s.season_name()+" "+str(r.avatar))
		await frames(33 if i==2 else 29)
	mark(s.goblin.gift_claimed and s.item_count("quartz")==stones+1,"gift of quartz")

func outdoors()->void:
	cut("range",107,716,r.wild.HOME-Vector2(110,0))
	var target=r.wild
	var hp:int=s.vitals.health
	var held:int=s.item_count(target.LOOT[1])
	await press(KEY_D,13)
	await frames(5)
	await press(KEY_SPACE)
	mark(target.active and target.TITLE[1].contains("호랑이"),"encounter "+target.TITLE[1])
	await press(KEY_W,5)
	await press(KEY_Q)
	await frames(7)
	mark(target.phase=="rest" and hp==s.vitals.health,"dodge tiger")
	var old:int=target.hp
	await press(KEY_SPACE)
	mark(target.hp<old,"counter")
	await frames(5)
	await press(KEY_Q)
	mark(s.wild_days[1]==s.day and s.item_count(target.LOOT[1])==held+2,"victory")
	await frames(10)

func guardian(level:int)->void:
	var m=s.mine
	var before:int=s.item_count("prism")
	s.vitals.refill()
	m._enter_floor(level,"G")
	var dir:=Vector2i.DOWN if level==1 else Vector2i.RIGHT
	m.pos-=dir*2
	for step in 2: await press(KEY_S if level==1 else KEY_D)
	mark(m.tile(m.pos)=="G" and m.enemy_name().contains(NAMES[level]),"approach "+m.enemy_name())
	await frames(5)
	await press(KEY_E)
	mark(world.mine_view._seal_open and not m.fighting,"seal "+m.SEAL[level])
	await frames(58)
	await press(KEY_E)
	mark(m.fighting and m.turn==1,"challenge "+m.enemy_name())
	await frames(8)
	await press(KEY_1)
	mark(m.fighting and m.turn==2 and m.heavy_attack() and m.enemy_hp<m.enemy_max(),"intent "+m.intent())
	await frames(11)
	var hp:int=m.hp
	await press(KEY_5 if level==1 else KEY_2)
	mark(m.fighting and m.turn==3 and (m.hp==hp if level==1 else m.empowered),"counter "+m.message)
	await frames(10)
	if level==2:
		await press(KEY_1)
		await frames(6)
		await press(KEY_1)
		mark(m.first_pounce(),"double pounce "+m.intent())
		await frames(10)
		await press(KEY_2)
		mark(m.stumbled and m.empowered,"block double pounce")
		await frames(12)
		await press(KEY_1)
	else: await press(KEY_5)
	mark(not m.fighting and s.item_count("prism")==before+1,"guardian reward "+m.message)
	await frames(14 if level==2 else 8)

func run()->void:
	world=Scene.instantiate()
	world.options_path="user://qa26_legends.cfg"
	world.manual_path="user://qa26_legends_save.json"
	world.night_path="user://qa26_legends_dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,"user://qa26_legends_belt.json")
	world.title_screen.hide()
	s=world.state
	r=world.regions
	s.guardians.choose("baekho",1)
	await goblin()
	await outdoors()
	r.avatar=r.MINE
	r.pet_position=r.avatar+Vector2(24,0)
	await frames(10)
	await press(KEY_E)
	mark(world.mine_view.visible,"enter mine")
	if world.mine_view.visible:
		for level in 3: await guardian(level)
	print("LEGENDS VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(5)
	s=null
	r=null
	world=null
	Art.clear_cache()
	quit(int(errors>0))
