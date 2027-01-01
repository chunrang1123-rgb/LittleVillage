extends SceneTree
## A real household, home chores, save boundaries and two outdoor hunts.
const Game=preload("res://scripts/game_state.gd")
const Scene=preload("res://scenes/main.tscn")
var n:=0
var errors:=0

func check(ok:bool,description:String)->void:
	n+=1
	if ok:return
	errors+=1
	printerr("FAIL ",description)

func _initialize()->void:
	run.call_deferred()

func load_game(f,title:String)->void:
	var before:Dictionary=f.snapshot()
	var other:=Game.new()
	check(other.restore(JSON.parse_string(JSON.stringify(before))) and other.snapshot()==before,title)

func grow(f)->void:
	var family=f.family
	var party=f.party
	for d in range(1,29):
		f.day=d
		if d<=8: f.add_item("carrot",1)
		family.talk(f,0)
		if d<=8: family.gift(f,0,"carrot")
		if d==8:
			family.story(f,0)
			family.confess(f,0)
		if d in [9,11,13]:family.date(f,0)
		if d==28:family.story(f,0)
	f.day=64
	family.propose(f,0)
	f.day=65
	family.wedding(f,0)
	f.day=93
	family.welcome(f,"나래")
	f.day=177
	family.welcome(f,"하늘")
	check(family.children.size()==2 and party.snapshot().is_empty() and not f.snapshot().has("party"),"legacy household")
	for age in [111,112,223,224,335,336]:
		f.day=93+age
		var stage: String="어린이" if age<112 else "청소년" if age<224 else "견습생" if age<336 else "성인"
		check(family.child_stage(f,0)==stage and party.adult(f,0)==(age>=336),"stage "+stage)
		party.choose(f,0)
		if age<336:check(party.member==-1 and party.snapshot().is_empty(),"young child at home")
	check(party.member==0 and party.preview_hit(f)==2 and party.used_day[0]==0,"first eligible day, preview pure")
	party.choose(f,1)
	check(party.member==0,"second sibling still learning")
	load_game(f,"fresh follower save")
	f.day=513
	check(party.adult(f,1) and family.helper_indices(f)==[1],"second sibling grows")
	f.vitals.spend(45,9)
	var scene:String=family.help_farm(f,"rest")
	check("하늘" in scene and "나래" not in scene and f.household.child_mask==2,"one at home, one outdoors")
	party.choose(f,1)
	check(party.member==0 and not party.reason(f,1).is_empty(),"manual chore blocks same day hunt")
	load_game(f,"party plus manual work")
	var before:Dictionary=f.snapshot()
	for field in ["member","used_day","wins"]:
		var wrong:=before.duplicate(true)
		wrong.party[field]=1 if field=="member" else [412,0] if field=="used_day" else [0,1]
		check(not f.restore(wrong) and f.snapshot()==before,"invalid member, age or proof "+field)
	var bad:=before.duplicate(true)
	bad.party.used_day=[0,f.day]
	check(not f.restore(bad) and f.snapshot()==before,"same day housework archive")
	for payload in [0,{"member":0}, {"member":-2,"used_day":[0,0],"wins":[0,0]}, {"member":0,"used_day":[514,0],"wins":[0,0]}, {"member":0,"used_day":[0,0],"wins":[1.5,0]}]:
		bad.party=payload
		check(not f.restore(bad) and f.snapshot()==before,"invalid party rejected")

func hunt(area,f)->void:
	var party=f.party
	area.open_region(f,"backmountain")
	area.set_process(false)
	area.avatar=Vector2(390,194)
	area._process(0.05)
	var wild=area.wild
	check(area.hiker.kid==0 and not area.blocked(area.hiker.pos),"physical companion on trail")
	var start:Vector2=area.hiker.pos
	for j in 8:
		area.move(Vector2.LEFT*2)
		area._process(0.05)
	check(not area.hiker.pos.is_equal_approx(start) and not area.blocked(area.hiker.pos),"companion walks independently")
	area.avatar=Vector2(390,194)
	wild.strike(area,false)
	check(wild.active and wild.hp==15 and party.used_day==[513,0] and party.xp(0)==0,"+2 field strike")
	var hp:int=f.vitals.health
	area._process(1.28)
	check(f.vitals.health==hp-3 and wild.phase=="rest","automatic cover")
	area.avatar=wild.pos-Vector2(32,0)
	wild.strike(area,false)
	check(wild.hp==4 and "협공" in wild.note(),"timed coordinated hit after rush")
	area._process(0.6)
	wild.strike(area,false)
	check(wild.phase=="won" and party.xp(0)==1 and "나래" in area.message,"credit after victory")
	wild.strike(area,false)
	check(party.xp(0)==1,"no repeat")
	area.open_region(f,"village")
	check(area.hiker.is_empty(),"party appears only on mountain trails")
	area.close_region()
	party.choose(f,-1)
	check(party.busy(f,0) and party.preview_hit(f)==0 and f.family.helper_indices(f)==[1],"returning hunter rests")
	load_game(f,"dismissed but tired")
	f.day+=1
	check(not party.busy(f,0) and party.reason(f,1)=="","fresh morning")
	party.choose(f,1)
	area.open_region(f,"range")
	area.set_process(false)
	check(area.hiker.kid==1,"switch siblings")
	area.avatar=Vector2(390,194)
	wild.strike(area,false)
	wild.retreat(area)
	check(party.xp(1)==0 and party.busy(f,1),"retreat has no XP")
	area.close_region()
	party.choose(f,-1)
	f.family.help_farm(f,"forage")
	check(f.household.child_mask==1 and party.busy(f,1),"no same day household work after leaving")
	load_game(f,"retreated, other sibling works")
	f.day+=1
	party.choose(f,0)
	for i in range(2,26):
		f.day+=1
		var result:String=party.victory(f)
		check(("Lv." in result)==(i in [4,12,25]),"level milestone")
	check(party.level(0)==4 and party.level(1)==1 and party.assist(f)==5 and party.guard(f)==2,"independent rank bonuses")
	load_game(f,"experienced party save")

func dungeon(f)->void:
	var m=f.mine
	var p=f.party
	f.day+=1
	p.choose(f,1)
	f.vitals.refill()
	m.begin(f)
	var receipt:Dictionary=p.snapshot()
	check(m.strike(f,false).is_empty() and p.snapshot()==receipt,"no nearby mob, no assist")
	m.pos=Vector2i(17,3)
	var first:Dictionary=m.mobs[0]
	var hp:int=m.hp
	var mana:int=f.vitals.mana
	var full:int=first.hp
	var total:int=m.attack_power(f)+p.preview_hit(f)+m.SKILL_BONUS
	var result:Dictionary=m.strike(f,true)
	check(result.damage==total and first.hp==full-total and f.vitals.mana==mana-m.SKILL_MANA,"one dungeon assist on skill")
	check(p.xp(1)==0 and p.used_day[1]==f.day and "협공" in m.message,"credit awaits kill")
	check(m.strike(f,false).is_empty() and first.hp==full-total,"real-time cooldown")
	m.advance_field(0.03)
	m.advance_field(m.WARNING_TIME+0.1)
	check(m.hp==hp-m.field_damage()+1,"one real-time guard")
	f.add_item("copper",f.MAX_ITEM_COUNT-f.item_count("copper"))
	check(m.strike(f,true).is_empty() and first.hp==full-total and p.xp(1)==0 and f.vitals.mana==mana-m.SKILL_MANA,"blocked real-time loot")
	f.remove_item("copper",f.MAX_ITEM_COUNT)
	result=m.strike(f,false)
	check(result.killed and p.xp(1)==1 and "하늘" in m.message and f.item_count("copper")==1,"field victory once")
	m.end()
	m.begin(f)
	check(m.mobs[0].hp==0 and p.xp(1)==1,"no repeat on field reload")
	m._enter_floor(0,"G")
	m.act(f)
	hp=m.hp
	full=m.enemy_hp
	total=m.attack_power(f)+p.preview_hit(f)
	var incoming:int=m._incoming()
	m.battle(f,"attack")
	check(m.enemy_hp==full-total and m.hp==hp-incoming+1 and p.xp(1)==1,"turn hit and defense counted once")
	m.battle(f,"guard")
	check(m.empowered and m.hp==hp-incoming+1-1 and p.xp(1)==1,"ordinary guard stacks with ally guard once")
	f.add_item("prism",f.MAX_ITEM_COUNT-f.item_count("prism"))
	receipt=p.snapshot()
	mana=f.vitals.mana
	m.battle(f,"skill")
	check(m.fighting and m.enemy_hp==full-total and m.empowered and p.snapshot()==receipt and f.vitals.mana==mana,"blocked boss loot keeps turn intact")
	f.remove_item("prism",f.MAX_ITEM_COUNT)
	m.battle(f,"skill")
	check(not m.fighting and p.xp(1)==2 and "하늘" in m.message and f.item_count("prism")==1 and f.item_count("shadow_core")==1,"boss victory once")
	m.act(f)
	m.battle(f,"attack")
	check(p.xp(1)==2 and not m.fighting and p.xp(0)==25,"claim stays spent and only attending sibling learns")
	m.end()
	load_game(f,"dungeon claims and party save")

func run()->void:
	var w=Scene.instantiate()
	var prefix:="user://qa_family_party_%d_"%OS.get_process_id()
	w.options_path=prefix+"prefs.cfg"
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	var f=w.state
	f.start_farm()
	f.companion.adopt("dog")
	grow(f)
	hunt(w.regions,f)
	dungeon(f)
	w.free()
	print("FAMILY PARTY ",n," checks, ",errors," failures")
	quit(int(errors>0))
