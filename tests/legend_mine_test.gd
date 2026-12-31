extends SceneTree
## Play each encounter through the mine UI, then exercise alternate reactions,
## repeat turns and claim restoration in the underlying combat model.
const Farm=preload("res://scripts/game_state.gd")
const Mine=preload("res://scripts/expedition.gd")
const Arena=preload("res://scripts/mine_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const NAMES:=["어둑시니","타락한 이무기","타락한 호랑이"]
const HEAVIES:=[[2,5,8,11],[2,4,6,8,10,12],[2,5,6,9,10]]
const MOVES:=[[KEY_1,KEY_2,KEY_1],[KEY_1,KEY_5,KEY_1,KEY_5],[KEY_1,KEY_2,KEY_1,KEY_1,KEY_2,KEY_1]]
var errors:=0
var checks:=0

class Probe extends Arena:
	var overflow:={}
	var flashes:={}
	func _text(value:String,x:int,y:int,width:int,px:=12,tint:=TEXT,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
		if _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x>width: overflow[value]=true
		super._text(value,x,y,width,px,tint,align)
	func _blow()->void:
		flashes[_mine.floor_index]=true
		super._blow()

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",why)

func tap(view:Probe,key:Key)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=key
	e.pressed=true
	view._input(e)

func run()->void:
	var view:=Probe.new()
	root.add_child(view)
	for level in 3:
		var f:=Farm.new()
		var m:Mine=f.mine
		check(view.open_mine(f),"enter")
		m._enter_floor(level,"G")
		var point:=m.pos
		check(m.tile(point)=="G" and not m.fighting,"opt in only")
		check(view._hint().contains(NAMES[level]),"named challenge")
		await process_frame
		var before:=f.snapshot()
		tap(view,KEY_E)
		await process_frame
		check(view._seal_open and not m.fighting and m.enemy_hp==0 and f.snapshot()==before,"omen is optional and harmless")
		tap(view,KEY_ESCAPE)
		check(m.tile(point)=="G" and not m.fighting and not view._seal_open and f.snapshot()==before,"seal remains available")
		tap(view,KEY_E)
		tap(view,KEY_E)
		check(m.fighting and m.enemy_name()==NAMES[level],"guardian name")
		for i in MOVES[level].size():
			var n:=m.turn
			var old_hp:=m.hp
			check(n==i+1 and m.fighting,"battle still active")
			tap(view,MOVES[level][i])
			if n==2:
				check(view._heavy_fx>0,"named heavy effect")
				if level==1:
					check(view._cut_wave and m.hp==old_hp and f.vitals.mana==32,"wave cut spends mana exactly once")
				else:
					check(m.empowered and m.attack_power(f)==13,"counter remains +6")
			if level==2 and n==5:
				check(m.stumbled and m._incoming()==0 and not m.heavy_attack(),"counter interrupts second pounce")
				check(m.advice(f).contains("반격"),"stumble advice")
			await process_frame
			await process_frame
		check(not m.fighting and not m.exited and m.hp>0,"survive with starting tools")
		check(m.tile(point)=="." and f.item_count("prism")==1,"single crystal")
		check(f.item_count(Mine.CORE_IDS[level])==1 and f.boss_seasons[level]==1 and not m.core_available(f),"first seasonal trophy")
		check(m.message.contains(Mine.CORE_NAMES[level]) and view._core_won and view._finish>0,"core announcement and finishing blow")
		check(f.progress.xp("explore")==2,"legacy exploration reward")
		m.act(f)
		check(f.item_count("prism")==1,"no duplicate drops")
		var snap:Dictionary=m.snapshot()
		check(snap.exhausted==[level*135+point.y*15+point.x],"legacy claim identity")
		var restored:=Mine.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(snap))),"restore claim")
		restored.begin(f)
		restored._enter_floor(level,"G")
		check(restored.tile(point)=="." and not restored.stumbled,"no replay from old save")
		view.close_mine()
	check(view.flashes.size()==3,"all three counter animations drew")
	check(view.overflow.is_empty(),"labels fit "+str(view.overflow))
	for level in 3:
		var f:=Farm.new()
		var m:Mine=f.mine
		m.begin(f)
		m._enter_floor(level,"G")
		m.act(f)
		for n in range(1,13):
			m.turn=n
			check(m.heavy_attack()==(n in HEAVIES[level]),"rhythm %d on %d"%[level,n])
			check(m.intent().contains("강타")==m.heavy_attack(),"accurate telegraph")
			check(m.intent().contains(str(m._incoming())),"intent reports exact loss")
		m.turn=2
		f.vitals.mana=7
		var msg:=m.intent()
		m.battle(f,"skill")
		check(m.turn==2 and m.intent()==msg and f.vitals.mana==7 and m.hp==30,"insufficient mana does not advance")
		check(m.advice(f).contains("2 방어"),"fallback hint")
		if level==2:
			m.turn=5
			m.battle(f,"attack")
			check(m.turn==6 and m.heavy_attack() and m.hp==18,"missing first guard leaves follow up")
			m.turn=5
			m.battle(f,"guard")
			m.battle(f,"skill")
			check(m.stumbled and m.turn==6,"invalid action preserves opening")
			m.battle(f,"attack")
			check(not m.stumbled and m.turn==7 and m.hp==14,"free counter for one turn only")
			m.turn=5
			m.battle(f,"guard")
			m.battle(f,"flee")
			check(not m.stumbled and not m.empowered and not m.fighting,"retreat clears battle state")
	# The same weapon should be used for the patrol and the challenge.
	for weapon in 4:
		var f:=Farm.new()
		var m:Mine=f.mine
		check(view.open_mine(f),"weapon enter")
		for i in weapon: tap(view,KEY_K)
		check(f.weapon==weapon and view._belt==null,"mine selector independent of toolbelt")
		m.pos=Vector2i(17,15)
		m.mobs[0].pos=Vector2i(17+Mine.Arms.TILES[weapon],15)
		m.mobs[0].prev=m.mobs[0].pos
		tap(view,KEY_SPACE)
		check(m.mobs[0].hp==9-Mine.Arms.BONUS[weapon],"range and damage "+Mine.Arms.NAMES[weapon])
		check(is_equal_approx(m.cooldown,Mine.Arms.DELAY[weapon]),"attack delay")
		tap(view,KEY_K)
		check(f.weapon==weapon,"cannot substitute a weapon mid-swing")
		await process_frame
		m._enter_floor(0,"G")
		tap(view,KEY_E)
		tap(view,KEY_K)
		check(f.weapon==weapon and view._seal_open,"seal choice owns input")
		tap(view,KEY_E)
		tap(view,KEY_5)
		check(m.enemy_hp==9-Mine.Arms.BONUS[weapon] and view._swing_skill and view._swing>0.0,"skill strike")
		await process_frame
		view._process(0.6)
		tap(view,KEY_K)
		check(f.weapon==(weapon+1)%4 and m.turn==2,"between-turn swap does not spend a turn")
		tap(view,KEY_4)
		view.close_mine()
	check(view.overflow.is_empty(),"weapons fit "+str(view.overflow))
	_seasonal_drops()
	view.queue_free()
	await process_frame
	Art.clear_cache()
	print("LEGEND MINE ",checks," checks, ",errors," failures")
	quit(int(errors>0))

func _seasonal_drops()->void:
	var f:=Farm.new()
	f.day=27
	for d in [27,28,29,113]:
		f.day=d
		var expected:int={27:1,28:1,29:2,113:3}[d]
		for level in 3:
			f.vitals.refill()
			var m:Mine=f.mine
			m.begin(f)
			m._enter_floor(level,"G")
			var before:int=f.item_count("prism")
			check(m.core_available(f)==(d!=28),"repeat bonus boundary")
			m.act(f)
			m.enemy_hp=1
			m.battle(f,"attack")
			check(f.item_count("prism")==before+1 and f.item_count(Mine.CORE_IDS[level])==expected,"independent boss seasons")
			check(m.message.contains(Mine.CORE_NAMES[level])==(d!=28),"no false reward notice")
			m.end()
		var loaded:=Farm.new()
		check(loaded.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and loaded.boss_seasons==f.boss_seasons,"season reward stamps reload")
		f=loaded
	f=Farm.new()
	var cave:Mine=f.mine
	cave.begin(f)
	cave._enter_floor(1,"G")
	cave.act(f)
	cave.enemy_hp=1
	f.add_item("dragon_core",Farm.MAX_ITEM_COUNT)
	var before:=f.snapshot()
	cave.battle(f,"skill")
	check(cave.fighting and cave.enemy_hp==1 and cave.turn==1 and f.snapshot()==before,"no partial claim with full core stack")
	f.remove_item("dragon_core",Farm.MAX_ITEM_COUNT)
	for j in range(Farm.MAX_ITEM_TYPES-f._inventory.size()-1): f.add_item("test_slot_%d"%j,1)
	before=f.snapshot()
	cave.battle(f,"skill")
	check(cave.fighting and f.snapshot()==before and f.item_count("prism")==0,"one spare slot cannot fit two prizes")
	f.remove_item("test_slot_0",1)
	cave.battle(f,"skill")
	check(not cave.fighting and f.item_count("dragon_core")==1 and f.item_count("prism")==1 and f.boss_seasons==[0,1,0],"last strike can be retried safely")
