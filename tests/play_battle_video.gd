extends SceneTree
## 16 fps. The autumn date and approach positions are staged. Gate use,
## dodges, hits, seal choices and rewards use live main-scene input.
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
	print("BATTLE ",Engine.get_process_frames()," ",title," ",ok)
	if not ok: errors+=1

func outdoor(idx:int)->void:
	var target=r.wild
	var supply:String=target.LOOT[idx]
	var hp:int=s.vitals.health
	var held:int=s.item_count(supply)
	await press(KEY_D,13)
	await frames(4)
	await press(KEY_SPACE)
	mark(target.active and target.hp<target.HEALTH[idx],"draw out "+target.TITLE[idx]+" "+str(r.avatar))
	await press(KEY_W,5)
	if idx==1: await press(KEY_Q)
	await frames(11 if idx==0 else 7)
	mark(target.phase=="rest" and hp==s.vitals.health,"dodge "+str(target.pos))
	var old:int=target.hp
	await press(KEY_Q if idx==0 else KEY_SPACE)
	mark(target.hp<old,"counter")
	await frames(7 if idx==0 else 5)
	await press(KEY_SPACE if idx==0 else KEY_Q)
	mark(s.wild_days[idx]==s.day and s.item_count(supply)==held+idx+1,"gain "+supply)
	await frames(14)

func dungeon()->void:
	var m=s.mine
	var view=world.mine_view
	mark(view.visible and m.pos==Vector2i(1,1),"mine entrance")
	if not view.visible: return
	await frames(8)
	for i in 3: await press(KEY_D)
	var copper:int=s.item_count("copper")
	await press(KEY_E)
	mark(s.item_count("copper")>copper,"ore at first junction")
	await frames(11)
	m.pos=Vector2i(12,3)
	await frames(6)
	for i in 4: await press(KEY_D)
	mark(m.pos==Vector2i(16,3) and view._camera().x>160,"cross lantern line and scroll")
	copper=s.item_count("copper")
	await press(KEY_E)
	mark(s.item_count("copper")>copper,"ore at eastern gallery")
	await frames(9)
	var life:int=m.hp
	copper=s.item_count("copper")
	await press(KEY_D)
	var foe:Dictionary=m.mobs[0]
	mark(foe.charge>0.0,"incoming")
	await frames(5)
	await press(KEY_S)
	await frames(6)
	mark(m.hp==life and foe.charge==0 and foe.recover>0 and m.pos==Vector2i(17,4),"step off marked tile")
	await press(KEY_W)
	await press(KEY_SPACE)
	mark(foe.hp>0 and foe.hp<foe.max,"strike")
	await frames(5)
	var mana:int=s.vitals.mana
	await press(KEY_Q)
	mark(foe.hp==0 and s.item_count("copper")==copper+1 and s.vitals.mana==mana-8,"skill and drop")
	await frames(14)
	for i in 4: await press(KEY_A)
	for i in 3: await press(KEY_S)
	await press(KEY_A)
	mark(m.pos==Vector2i(12,6),"return to guardian")
	await frames(8)
	await press(KEY_E)
	mark(view._seal_open and not m.fighting,"read the omen")
	await frames(51)
	await press(KEY_E)
	mark(m.fighting and m.turn==1,"opt into turn battle")
	await frames(17)
	await press(KEY_1)
	mark(m.turn==2 and m.enemy_hp<m.enemy_max(),"attack")
	await frames(15)
	await press(KEY_2)
	mark(m.empowered and m.turn==3,"guard")
	await frames(15)
	var prism:int=s.item_count("prism")
	await press(KEY_5)
	mark(not m.fighting and s.item_count("prism")==prism+1,"guardian bonus")
	await frames(21)

func run()->void:
	world=Scene.instantiate()
	world.options_path="user://qa26_fight.cfg"
	world.manual_path="user://qa26_fight_save.json"
	world.night_path="user://qa26_fight_dawn.json"
	root.add_child(world)
	world.toolbelt_view.setup(world.toolbelt,"user://qa26_fight_belt.json")
	world.title_screen.hide()
	s=world.state
	r=world.regions
	s.day=57
	s.minute_of_day=537
	s.guardians.choose("baekho",1)
	r.open_region(s,"backmountain")
	r.avatar=r.wild.HOME-Vector2(110,0)
	r.pet_position=Vector2(295,194)
	await frames(11)
	await press(KEY_J)
	mark(r.tales.visible and r.tales.page==0,"mountain tales")
	await frames(42)
	await press(KEY_ESCAPE)
	await outdoor(0)
	r.avatar=r.GATES.backmountain[1][1]
	r.pet_position=r.avatar+Vector2(24,0)
	await frames(10)
	await press(KEY_E)
	mark(r.id=="range","mountain pass "+str(r.avatar))
	if r.id=="range":
		r.avatar=r.wild.HOME-Vector2(110,0)
		r.pet_position=r.avatar-Vector2(26,8)
		await frames(8)
		await outdoor(1)
		r.avatar=r.MINE
		r.pet_position=r.avatar+Vector2(24,0)
		await frames(10)
		await press(KEY_E)
		await dungeon()
	print("BATTLE VIDEO failures ",errors," frames ",Engine.get_process_frames())
	world.queue_free()
	await frames(5)
	s=null
	r=null
	world=null
	Art.clear_cache()
	quit(int(errors>0))
