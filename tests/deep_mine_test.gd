extends SceneTree
## Real time must coexist with both the peaceful mine and the paused guardian.
const Farm=preload("res://scripts/game_state.gd")
const Mine=preload("res://scripts/expedition.gd")
const View=preload("res://scripts/mine_view.gd")
const Belt=preload("res://scripts/toolbelt.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var failures:=0
var returns:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<20: printerr("FAIL ",why)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	map_and_legacy()
	field_battle()
	claim_guards()
	await play_view()
	Art.clear_cache()
	print("DEEP MINE ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func map_and_legacy()->void:
	var f:=Farm.new()
	var m:=f.mine
	var old:={"day":1,"exhausted":[19,102,157,241,294,298]}
	check(m.restore(old) and m.snapshot()==old,"v025 original numeric IDs roundtrip, unmodified")
	m.begin(f)
	var visited:={}
	for floor_id in 3:
		m._enter_floor(floor_id,"S")
		check(m.pos==Vector2i.ONE and m.mobs.size()==3,"safe arrival on every floor")
		check(m.tile([Vector2i(4,1),Vector2i(7,1),Vector2i(9,1)][floor_id])==".","spent old ore")
		check(m.tile([Vector2i(12,6),Vector2i(1,7),Vector2i(13,1)][floor_id])==".","spent old guardian")
		var seen:={m.pos:true}
		var queue:=[m.pos]
		var tail:=0
		var deposits:=0
		while tail<queue.size():
			var p:Vector2i=queue[tail]
			tail+=1
			for offset in Mine.STEPS:
				var cell:Vector2i=p+offset
				if seen.has(cell) or m.tile(cell) in ["#","T"]: continue
				seen[cell]=true
				queue.append(cell)
			var code:int=m._id(p)
			check(not visited.has(code),"no two tiles share a claim")
			visited[code]=true
			if (p.x>=15 or p.y>=9) and Mine.ORE.has(m.tile(p)):
				deposits+=1
				check(code>=Mine.EXTENSION_ID and m._claimable(code),"new deposit save ID")
		check(deposits>=7 and seen.size()>290,"connected, expanded galleries")
		for home in Mine.HOMES: check(seen.has(home) and m.field_zone(home),"reachable patrol")
		m.advance_field(60)
		check(m.hp==30 and m.mobs[0].charge==0,"no spawn attack")
		m.pos=Vector2i(16,3)
		m.act(f)
		check(m.tile(m.pos)=="." and f.item_count(Mine.ORE[Mine.DROPS[floor_id]])==2,"additional ore for local industry")
	var loaded:=Farm.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and loaded.mine.snapshot()==m.snapshot(),"mixed old and extended claims")
	for id in [405,Mine.EXTENSION_ID+Mine.WIDTH+4,Mine.MOB_ID-1,Mine.MOB_ID+9]:
		var before:=loaded.snapshot()
		check(not loaded.mine.restore({"day":1,"exhausted":[id]}) and loaded.snapshot()==before,"invalid claim or second ID for old vein")

func field_battle()->void:
	var f:=Farm.new()
	var m:=f.mine
	m.begin(f)
	m.pos=Vector2i(17,3)
	m.advance_field(0.01)
	check(m.mobs[0].charge>0 and m.hp==30 and not m.fighting,"visible warning before damage")
	m.move(Vector2i.DOWN)
	m.advance_field(1.0)
	check(m.hp==30 and m.mobs[0].charge==0 and m.mobs[1].pos!=m.mobs[1].prev,"evade the marked square while another beast walks")
	m.move(Vector2i.UP)
	var hit:=m.strike(f,false)
	check(not hit.is_empty() and hit.damage==7 and m.mobs[0].hp==9,"Space equivalent hits once")
	check(m.strike(f,true).is_empty() and f.vitals.mana==40,"cooldown blocks second attack without spending")
	m.advance_field(0.5)
	f.vitals.mana=7
	check(m.strike(f,true).is_empty() and f.vitals.mana==7 and m.mobs[0].hp==9,"not enough mana")
	f.vitals.mana=40
	f.add_item("copper",Farm.MAX_ITEM_COUNT)
	check(m.strike(f,true).is_empty() and f.vitals.mana==40 and m.mobs[0].hp==9,"bag full blocks finishing blow")
	f.remove_item("copper",Farm.MAX_ITEM_COUNT)
	hit=m.strike(f,true)
	check(not hit.is_empty() and hit.killed and f.item_count("copper")==1 and f.vitals.mana==32,"mana and one daily drop")
	var back:=Farm.new()
	check(back.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"killed patrol save")
	back.mine.begin(back)
	check(back.mine.mobs[0].hp==0 and back.mine.mobs[1].hp>0,"same-day re-entry keeps only claimed enemy away")
	back.sleep_until_morning()
	back.mine.begin(back)
	check(back.mine.mobs[0].hp==16,"renewal at dawn")

func claim_guards()->void:
	var f:=Farm.new()
	var m:=f.mine
	m.begin(f)
	for level in 3:
		m._enter_floor(level,"S")
		m.pos=Vector2i(17,3)
		m.advance_field(0.05)
		m.advance_field(1.0)
		check(m.hp==30-3-level,"telegraphed field damage by floor")
		f.vitals.refill()
		for i in 3:
			var hit:=m.strike(f,true)
			if hit.get("killed",false): break
			m.advance_field(0.5)
		check(f.item_count(Mine.ORE[Mine.DROPS[level]])==1 and m.mobs[0].hp==0,"correct reward by floor")
	check(f.item_count("prism")==0,"field creatures never pay guardian rewards")
	m._enter_floor(0,"S")
	m.pos=Vector2i(26,12)
	m.advance_field(0.05)
	var frozen:=m.mobs.duplicate(true)
	m.pos=Vector2i(12,6)
	m.act(f)
	m.advance_field(2)
	check(m.fighting and m.mobs==frozen and m.strike(f,true).is_empty(),"paused throughout turn combat")
	m.battle(f,"flee")
	check(not m.fighting and f.item_count("prism")==0,"leave optional encounter")

func key(view:View,code:int)->void:
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=code
		e.pressed=down
		view._input(e)

func capture(label:String)->void:
	await process_frame
	await process_frame
	if "--capture-mine" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://mine_"+label+".png")

func play_view()->void:
	var view:=View.new()
	var f:=Farm.new()
	var m:=f.mine
	root.add_child(view)
	view.set_toolbelt(Belt.new(),"user://qa_deep_mine_%s.json"%OS.get_process_id())
	view.returned.connect(func(): returns+=1)
	check(view.open_mine(f),"mine opens")
	view.set_process(false)
	await capture("spawn")
	m.pos=Vector2i(16,3)
	view._process(0.4)
	key(view,KEY_E)
	key(view,KEY_D)
	view._process(0.2)
	view._process(0.35)
	check(view._camera().x>0 and m.mobs[0].charge>0,"camera follows into warning area")
	await capture("aim")
	var still:=m.mobs.duplicate(true)
	key(view,KEY_B)
	key(view,KEY_Q)
	view._process(1.5)
	check(view._editing() and m.mobs==still and m.hp==30 and f.vitals.mana==40,"editing toolbelt pauses danger and combat keys")
	key(view,KEY_ESCAPE)
	view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	view._process(1.5)
	view._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check(m.mobs==still,"focus loss pauses a warning")
	key(view,KEY_S)
	view._process(0.7)
	key(view,KEY_W)
	key(view,KEY_SPACE)
	view._process(0.5)
	key(view,KEY_Q)
	view._process(0.1)
	check(m.mobs[0].hp==0 and m.hp==30 and f.item_count("copper")==3 and f.vitals.mana==32,"live dodge, strike and skill kill")
	await capture("bolt")
	m._enter_floor(2,"S")
	m.pos=Vector2i(25,12)
	view._process(0.1)
	check(view._camera().y>0 and m.mobs[1].charge>0,"camera follows both axes on lower floors")
	await capture("lower")
	m.hp=1
	view._process(1.0)
	check(not view.visible and m.exited and returns==1 and f.vitals.health==0 and f.item_count("copper")==3,"fatal hit returns to farm with loot once")
	view.queue_free()
	await process_frame
