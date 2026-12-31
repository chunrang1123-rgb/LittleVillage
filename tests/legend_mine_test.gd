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
	view.queue_free()
	await process_frame
	Art.clear_cache()
	print("LEGEND MINE ",checks," checks, ",errors," failures")
	quit(int(errors>0))
