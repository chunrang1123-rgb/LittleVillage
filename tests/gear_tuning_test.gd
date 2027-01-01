extends SceneTree
## Exercise the four gameplay consumers with identical starting conditions.
const Scene=preload("res://scenes/main.tscn")
const Game=preload("res://scripts/game_state.gd")
const Arms=preload("res://scripts/combat_arms.gd")
const Cast=preload("res://scripts/creek_angling.gd")
var checks:=0
var failed:=0
var w

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func prepare(level:int):
	var f:=Game.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.day=1009
	f.coins=600000
	for id in ["fishing","pick","arms"]:
		for n in level:
			var row:Dictionary=f.improvements.row(f,id)
			var cash:int=f.coins
			for item in row.needs:
				f.add_item(item,row.needs[item])
			f.improvements.buy(f,id)
			check(f.improvements.level(id)==n+1 and f.coins==cash-row.price,"buy "+row.name)
	return f

func fishing(f,i:int)->void:
	var a=w.angling
	a.open_cast(f)
	a.set_process(false)
	check(a.stage==Cast.Stage.READY and a._rod.tune==i,"new tackle on entry")
	if i>0:
		check("릴" in a._gear.text,"spinning reel name")
		a._select_rig(1)
		check("매듭" in a._gear.text and "릴" not in a._gear.text,"gyeonji has ties")
		a._select_rig(0)
	a._press()
	for j in ceili(a.wait_time/.05)+1:a._process(.05)
	check(a.stage==Cast.Stage.BITE,"bite")
	a._press()
	var before:float=a.distance
	var load_:float=a.tension
	a._fight(.05)
	var brake:float=[1.0,.90,.85,.80][i]
	var wind:float=[1.0,1.0,1.08,1.15][i]
	check(is_equal_approx(a.tension-load_,.05*.31*brake),"drag "+str(i))
	check(is_equal_approx(before-a.distance,.05*.31*wind),"retrieve "+str(i))
	load_=a.tension
	a._release_input()
	a._fight(.05)
	check(is_equal_approx(load_-a.tension,.05*.61),"release never stiffens")
	for frame in 600:
		if a.stage!=Cast.Stage.REEL:break
		if a.tension<.38:a._press()
		elif a.tension>.73:a._release_input()
		a._process(.05)
	check(a.outcome==1,"landed "+str(i))
	a.close_cast()

func mining(f,i:int)->void:
	var view=w.mine_view
	check(view.open_mine(f),"enter mine")
	view.set_process(false)
	var m=f.mine
	for k in 3:m.move(Vector2i.RIGHT)
	check(m.tile(m.pos)=="C","copper")
	var count:int=[2,2,3,4][i]
	var cost:int=[6,5,5,4][i]
	check(m.ore_yield(f)==count and m.mining_cost(f)==cost,"yield and fee")
	f.vitals.stamina=cost-1
	var copper:int=f.item_count("copper")
	view._act()
	check(m.tile(m.pos)=="C" and f.item_count("copper")==copper and view._chip==0,"no unpaid swing")
	f.vitals.stamina=cost
	view._act()
	check(f.vitals.stamina==0 and f.item_count("copper")==copper+count and view._chip>0,"checked swing")
	view._act()
	check(f.item_count("copper")==copper+count,"one vein once")
	view.close_mine()

func combat(f,i:int,weapon:int)->void:
	f.weapon=weapon
	var m=f.mine
	var required:int=[8,8,7,6][i]
	m.begin(f)
	m.pos=Vector2i(17,3)
	var damage:int=m.BASE_DAMAGE+Arms.BONUS[weapon]+i
	check(m.attack_power(f)==damage and m.skill_cost(f)==required,"power and cost")
	f.vitals.mana=required-1
	check(m.strike(f,true).is_empty() and f.vitals.mana==required-1,"field spell denied")
	f.vitals.mana=required
	var remaining:int=m.mobs[0].hp
	var hit:Dictionary=m.strike(f,true)
	check(hit.damage==mini(remaining,damage+4) and f.vitals.mana==0,"field spell")
	m.end()
	m.begin(f)
	m._enter_floor(0,"G")
	m.act(f)
	var old:int=m.enemy_hp
	f.vitals.mana=required-1
	m.battle(f,"skill")
	check(m.enemy_hp==old and f.vitals.mana==required-1,"boss spell denied")
	f.vitals.mana=required
	m.battle(f,"skill")
	check(m.enemy_hp==old-damage-4 and f.vitals.mana==0,"boss spell")
	m.end()

func outdoor(f,i:int)->void:
	var region=w.regions
	region.open_region(f,"backmountain")
	region.set_process(false)
	region.avatar=Vector2(390,194)
	var wild=region.wild
	var before:int=wild.hp
	wild.strike(region,false)
	check(before-wild.hp==5+i,"trail attack")
	wild.cooldown=0
	var required:int=[8,8,7,6][i]
	f.vitals.mana=required-1
	before=wild.hp
	wild.strike(region,true)
	check(wild.hp==before and f.vitals.mana==required-1,"trail spell denied")
	f.vitals.mana=required
	wild.strike(region,true)
	check(wild.hp==before-10-i and f.vitals.mana==0,"trail spell")
	region.close_region()

func run()->void:
	w=Scene.instantiate()
	var base:="user://gear_%d_"%OS.get_process_id()
	w.options_path=base+"prefs.cfg"
	w.manual_path=base+"manual.json"
	w.night_path=base+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	for i in 4:
		var f=prepare(i)
		var saved:=Game.new()
		check(saved.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and saved.snapshot()==f.snapshot(),"gear persistence "+str(i))
		fishing(saved,i)
		mining(prepare(i),i)
		outdoor(prepare(i),i)
		for weapon in 4:combat(prepare(i),i,weapon)
	w.free()
	print("GEAR TUNING ",checks," checks, ",failed," failures")
	quit(int(failed>0))
