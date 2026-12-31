extends SceneTree

const Farm=preload("res://scripts/game_state.gd")
const Life=preload("res://scripts/life_skills.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:
	test_growth()
	test_memories()
	test_work()
	test_save()
	print("LIFE SKILLS ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func test_growth()->void:
	var f:=Farm.new()
	var empty:=f.snapshot()
	check(not empty.has("life") and f.life.rows(f).size()==4,"v10 optional")
	for id in Life.INFO:
		check(not f.life.learned(id) and f.life.points(id,f.progress)==1,"start "+id)
		f.activate_skill(id)
		check(f.life.active=="","locked "+id)
	f.activate_skill("unknown")
	f.learn_lesson("bad")
	check(empty==f.snapshot(),"reading/invalid actions have no impact")
	for id in Life.INFO:
		var food:String=Life.INFO[id].food
		var before:=f.progress.snapshot()
		f.add_item(food,2)
		f.vitals.refill()
		f.eat_food(food)
		check(f.life.points(id,f.progress)==1 and f.item_count(food)==2,"failed meal "+id)
		f.vitals.spend(20)
		check(f.eat_food(food).contains(Life.INFO[id].title) and f.life.points(id,f.progress)==2,"first meal "+id)
		f.vitals.spend(20)
		f.eat_food(food)
		check(f.life.points(id,f.progress)==2 and f.item_count(food)==0,"repeated meal "+id)
		f.activate_skill(id)
		check(f.life.active==id and f.life.cost(id,6,f.progress)==5,"single selection "+id)
		f.learn_lesson(id)
		f.learn_lesson(id)
		check(f.life.learned(id) and f.life.points(id,f.progress)==3 and f.progress.snapshot()==before,"one-time lesson "+id)
		f.life.record(id,4)
		check(f.life.cost(id,6,f.progress)==4,"intermediate threshold "+id)
		f.life.record(id,1000000)
		f.progress.record(id,200)
		check(f.life.points(id,f.progress)==9 and f.life.cost(id,6,f.progress)==3,"max "+id)
		check(f.life.cost(id,2,f.progress)==1 and f.life.cost(id,0,f.progress)==0,"preserve free and floor paid "+id)
		var rows:=f.life.rows(f)
		check(rows.filter(func(r): return r.active).size()==1,"only one "+id)
		for r in rows:
			if r.id==id: check(r.active and r.unlocked and r.tasted and r.lesson and r.value==9,"view "+id)
		check(f.life.remember(id) and f.life.points(id,f.progress)==10,"full score with experience "+id)
	f.activate_skill("explore")
	check(f.life.active=="","toggle off")
	var old:=Farm.new()
	old.progress.record("farm",20)
	check(old.life.rows(old)[0].unlocked,"mastery earns skill without new grind")

func test_memories()->void:
	var f:=Farm.new()
	var before:=f.snapshot()
	check(not f.life.remember("bad") and not f.life.remembered("bad") and before==f.snapshot(),"ignore unknown event")
	var legacy:=f.life.snapshot()
	check(not legacy.has("memories"),"old life layout preserved")
	var earned: Array[String]=[]
	for id in Life.INFO:
		check(f.life.remember(id) and f.life.remembered(id),"new memory "+id)
		earned.append(id)
		check(not f.life.remember(id) and f.life.points(id,f.progress)==2,"only once "+id)
		check(f.snapshot().life.memories==earned,"memory alone saves "+id)
		for row in f.life.rows(f):
			check(row.memory==(row.id in earned) and row.memory==row.unlocked and not row.tasted and not row.lesson and row.value==1+int(row.memory),"independent experience "+row.id)
		f.activate_skill(id)
		check(f.life.active==id and f.life.cost(id,5,f.progress)==4,"memory alone equips "+id)
	var saved:=f.snapshot()
	var clone:=Farm.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(saved))) and clone.snapshot()==saved,"active memory JSON")
	for bad in [null,false,["farm","farm"],["bad"],["farm",3],["farm","ranch","forest","explore","farm"],["farm"]]:
		var data:=saved.duplicate(true)
		data.life.memories=bad
		check(not clone.restore(data) and clone.snapshot()==saved,"reject malformed memories or unearned skill "+str(bad))
	saved.life.memories.clear()
	check(f.life.remembered("farm"),"isolated saved memories")
	check(clone.life.restore(legacy,clone.progress) and clone.snapshot()==before,"old life save clears memories")

func test_work()->void:
	var f:=Farm.new()
	for target in [0,0,1,1]: f.perform_action(target)
	check(f.life.points("farm",f.progress)==2 and f.progress.xp("farm")==0,"plant and water")
	f.activate_skill("farm")
	var before:=f.snapshot()
	f.perform_action(0)
	check(f.snapshot()==before,"repeat water unchanged")
	f.perform_action(2)
	check(f.vitals.stamina==before.vitals.stamina-1 and f.item_count("carrot")==0,"seed cost only")
	check(f.work_cost(8)==3 and f.forage_cost()==3,"unrelated jobs")
	f.learn_lesson("ranch")
	f.activate_skill("ranch")
	before=f.snapshot()
	f.housing_feed(7)
	check(before==f.snapshot(),"failed feed")
	f.add_item("feed",2)
	f.housing_care(7,0)
	f.housing_feed(12)
	check(f.life.snapshot().practice.ranch==2 and f.vitals.stamina==before.vitals.stamina-2,"successful care")
	f.tick(Farm.production_real_seconds(7.0))
	var energy:=f.vitals.stamina
	f.housing_collect(7)
	check(f.item_count("milk")==1 and f.vitals.stamina==energy-2,"care quantity unaffected")
	f.learn_lesson("forest")
	f.activate_skill("forest")
	energy=f.vitals.stamina
	f.perform_action(8)
	before=f.snapshot()
	f.perform_action(8)
	check(f.vitals.stamina==energy-2 and before==f.snapshot(),"plant, then wait")
	f.tick(Farm.production_real_seconds(11.0))
	f.perform_action(8)
	check(f.vitals.stamina==energy-9 and f.item_count("wood")==2,"axe cost")
	f.mushroom_action()
	check(f.life.snapshot().practice.forest==3,"woodlot mushroom log")
	f.learn_lesson("explore")
	f.activate_skill("explore")
	check(f.forage_cost()==2,"hillside preview")
	energy=f.vitals.stamina
	f.collect_seed(0)
	f.gather_hillside()
	check(f.vitals.stamina==energy-4 and f.life.snapshot().practice.explore==2,"hillside and seed")
	before=f.snapshot()
	f.gather_hillside()
	f.collect_seed(0)
	check(before==f.snapshot(),"duplicate collection")
	f.mine.begin(f)
	for i in range(3): f.mine.move(Vector2i.RIGHT)
	energy=f.vitals.stamina
	f.mine.act(f)
	check(f.item_count("copper")==2 and f.vitals.stamina==energy-5 and f.life.snapshot().practice.explore==3,"mine cost")
	before=f.snapshot()
	f.mine.act(f)
	check(before==f.snapshot(),"spent vein")
	var copied:=Farm.new()
	check(copied.restore(JSON.parse_string(JSON.stringify(before))) and copied.snapshot()==before,"roundtrip after combined work")

func test_save()->void:
	var f:=Farm.new()
	var old:=f.snapshot()
	f.learn_lesson("farm")
	f.activate_skill("farm")
	var saved:=f.snapshot()
	var clone:=Farm.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(saved))) and clone.snapshot()==saved,"JSON")
	var corruptions:=[null,[],{},{"active":"farm"}]
	for bad in [-1,9,1.5,INF,NAN,"4",true]:
		var a:Dictionary=saved.life.duplicate(true)
		a.practice.farm=bad
		corruptions.append(a)
	for key in ["lessons","tasted","active","practice"]:
		var a:Dictionary=saved.life.duplicate(true)
		a.erase(key)
		corruptions.append(a)
	for id in ["ranch","unknown",7]:
		var a:Dictionary=saved.life.duplicate(true)
		a.active=id
		corruptions.append(a)
	for label in [["farm","farm"],["bogus"],[1],false]:
		var a:Dictionary=saved.life.duplicate(true)
		a.lessons=label
		corruptions.append(a)
	for item in corruptions:
		var broken:=saved.duplicate(true)
		broken.life=item
		broken.coins=7
		check(not clone.restore(broken) and clone.snapshot()==saved,"atomic invalid restore "+str(item))
	var old_schema:=saved.duplicate(true)
	old_schema.schema_version=9
	old_schema.erase("crop_care")
	check(not clone.restore(old_schema) and clone.snapshot()==saved,"v9 cannot claim new skills")
	check(clone.restore(old) and clone.snapshot()==old and clone.life.active.is_empty(),"old save clears new state")
	saved.life.lessons.clear()
	saved.life.practice.farm=5
	check(f.life.learned("farm") and f.life.snapshot().practice.farm==0,"detached save")
