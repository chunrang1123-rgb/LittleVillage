extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Skills=preload("res://scripts/skills_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var fail:=0
var checks:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	fail+=1
	if fail<15: printerr("FAIL ",note)

func tap(code:int)->void:
	for on in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.pressed=on
		root.push_input(e,true)

func run()->void:
	for i in 4:
		var f=Farm.new()
		var id:String=f.career.IDS[i]
		for day in range(1,101):
			f.coop.act(f,i)
			f.coop.act(f,i)
			check(f.career.xp(id)==day*2 and f.career.today(id,day)==2,"one shift for "+id)
			check(f.career.bonus(id)==int(day>=30)+int(day>=60)+int(day>=100),"tier "+id)
			check(f.career.level()==1+floori(day/10.0),"overall level")
			f.sleep_until_morning()
		check(f.career.total()==200 and f.career.rank(id)==5 and f.day==101,"one year mastery "+id)
		check(f.vitals.stamina==130 and f.vitals.mana==60 and f.vitals.health==50,"level caps on rest")
		check(f.train_class(id,2)==0,"no extra for capped class")
		if id=="farm":
			f.perform_action(0)
			f.perform_action(0)
			for j in 3: f.sleep_until_morning()
			f.perform_action(0)
			check(f.item_count("carrot")>=5,"additional yield")
		var other:=Farm.new()
		check(other.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and other.snapshot()==f.snapshot(),"carry dynamic caps across load")
		check(other.vitals.max_health==50,"restore maximum HP")
	var a=Farm.new()
	for day in range(1,201):
		var cast:Dictionary=a.fishing.attempt(a,true,1)
		check(cast.caught and a.career.xp("water")==mini(day*2,200),"fish mastery "+str(day))
		check(a.train_class("water",2)==0,"daily water cap shared with dive")
		a.mine.begin(a)
		a.mine.pos=Vector2i(12,6)
		a.mine.act(a)
		for step in 6:
			if a.mine.fighting: a.mine.battle(a,"attack")
		a.mine.end()
		check(a.career.xp("hunt")>=day and a.career.xp("hunt")<=mini(200,day+maxi(0,day-100)),"actual dungeon win under shared cap")
		a.sleep_until_morning()
	check(a.career.bonus("hunt")==3 and a.career.bonus("water")==3,"dual classes")
	var b=Farm.new()
	for d in range(1,501):
		b.day=d
		var previous:int=b.career.total()
		for id in b.career.IDS:
			b.train_class(id,100000000)
			b.train_class(id,1)
		check(b.career.total()-previous<=3,"shared daily limit")
	b.vitals.refill()
	check(b.career.level()==61 and b.vitals.health==150 and b.vitals.stamina==280 and b.vitals.mana==160,"all six mastered")
	check(b.mine.attack_power(b)==10 and b.mine.ore_yield(b)==5,"combat and mining bonuses")
	b.vitals.damage(8)
	b.add_item("milk",1)
	b.eat_food("milk")
	check(b.vitals.health==150 and b.item_count("milk")==0,"food works above original max")
	var baseline:=b.snapshot()
	for bad in [[201,99,2],[11,0,0],[3,1,2],[200,100,1],[1,501,1],[-1,1,1],[20,12,3],[20,12,true],[1.1,1,1]]:
		var changed=baseline.duplicate(true)
		changed.career.hunt=bad
		check(not b.restore(changed) and b.snapshot()==baseline,"transactional rejection")
	var forgery=baseline.duplicate(true)
	forgery.erase("career")
	check(not b.restore(forgery),"vitals must have earned capacity")
	var v:=Skills.new()
	root.add_child(v)
	await process_frame
	v.open_view(b)
	tap(KEY_TAB)
	for i in 6:
		tap(KEY_1+i)
		await process_frame
		check(v.career_page and v.focus_class==i,"class navigation")
	tap(KEY_ENTER)
	check(b.snapshot()==baseline,"viewing skills never pays out")
	tap(KEY_TAB)
	check(not v.career_page,"return to old skills")
	v.queue_free()
	await process_frame
	Art.clear_cache()
	print("CAREER ",checks," checks ",fail," failures")
	quit(int(fail>0))
