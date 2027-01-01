extends SceneTree
## End-to-end purchase route. Only currency/materials and low stamina are fixtures.
const Farm=preload("res://scripts/game_state.gd")
const Garden=preload("res://scripts/garden.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var fails:=0

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL ",what)

func _initialize()->void:
	run.call_deferred()

func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	for down in [true,false]:
		e.pressed=down
		root.push_input(e,true)

func run()->void:
	var w=load("res://scenes/main.tscn").instantiate()
	var tmp:="user://garden_%d_"%OS.get_process_id()
	w.options_path=tmp+"options.cfg"
	w.manual_path=tmp+"manual.json"
	w.night_path=tmp+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_1)
	tap(KEY_ENTER)
	var f=w.state
	var g=f.garden
	var ui=w.garden_view
	var legacy:Dictionary=f.snapshot()
	check(f.frontier and not legacy.has("garden"),"old save stays sparse")
	check(not g.bench_at(Garden.BENCH),"no invisible bench")
	check(not g.cycle("arbor") and not g.toggle("arbor"),"empty slot")
	g.buy(f,"arbor")
	g.buy(f,"unknown")
	check(f.snapshot()==legacy,"missing wood and invalid commission cost nothing")
	f.add_item("wood",50)
	f.coins=0
	g.buy(f,"lane")
	check(g.level("lane")==0 and f.item_count("wood")==50,"cannot borrow cash")
	f.coins=31000
	tap(KEY_PERIOD)
	check(ui.visible and w._modal_open(),"period opens garden")
	tap(KEY_3)
	tap(KEY_ENTER)
	tap(KEY_1)
	tap(KEY_TAB)
	tap(KEY_SPACE)
	tap(KEY_F4)
	check(ui.confirming and ui.selected==2 and not w.household_view.visible,"modal confirmation")
	tap(KEY_ESCAPE)
	check(not ui.confirming and ui.visible and f.item_count("wood")==50,"cancel without collecting")
	var total:int=f.coins
	var wood:int=f.item_count("wood")
	for i in 3:
		var id:String=Garden.IDS[i]
		tap(KEY_1+i)
		for j in 3:
			total-=Garden.COST[i][j]
			wood-=Garden.WOOD[i][j]
			tap(KEY_ENTER)
			check(ui.confirming and g.level(id)==j,"preview "+id)
			await process_frame
			tap(KEY_ENTER)
			check(not ui.confirming and g.level(id)==j+1,"built "+id)
			check(f.coins==total and wood==f.item_count("wood"),"exact payment "+id)
		tap(KEY_ENTER)
		check(not ui.confirming and f.coins==total and wood==f.item_count("wood"),"capped "+id)
		tap(KEY_TAB)
		tap(KEY_SPACE)
		check(g.visible_level(i)==0 and g.styles[i]==1,"stow "+id)
		if i==2:check(not g.bench_at(Garden.BENCH),"no rest after stow")
		var copy:=Farm.new()
		var save:Dictionary=f.snapshot()
		check(copy.restore(JSON.parse_string(JSON.stringify(save))) and copy.garden.snapshot()==g.snapshot(),"roundtrip "+id)
		tap(KEY_SPACE)
		check(g.visible_level(i)==3 and f.coins==total,"free redeploy "+id)
	tap(KEY_PERIOD)
	check(not w._modal_open(),"return to farm")
	check(g.bench_at(Garden.BENCH) and not g.bench_at(w.START_POSITION),"local rest")
	var from:=Vector2(372,240)
	var to:=Vector2(372,396)
	check(w._move_with_collision(from,to-from).is_equal_approx(to),"gate still open")
	for i in 4:
		check(w._target_at(w.PLOTS[i])==i,"starter bed "+str(i))
	for i in 2:
		check(w._target_at(f.fields.trees[i].at+Vector2(0,15))==41+i,"harvest fruit "+str(i))
	check(w._target_at(Vector2(230,257))==39,"well reachable")
	w.player=Garden.BENCH+Vector2(0,11)
	check(not w._is_blocked(w.player),"bench accessible")
	f.vitals.stamina=3
	var minute:int=f.minute_of_day
	tap(KEY_C)
	check(f.vitals.stamina==9 and f.minute_of_day==minute+10,"ten-minute bench rest")
	var full:Dictionary=f.snapshot()
	var malformed:=[null,{},[],{"levels":[0,0,0],"styles":[0,0,0],"shown":[true,true,true]}]
	for bad in [["levels",[1,3,4]],["levels",[2,2.1,1]],["styles",[0,2,-1]],["styles",[0,2]],["shown",[true,1,false]],["shown",""],["extra",1],["levels",[0,1,1]]]:
		var copy:Dictionary=g.snapshot()
		copy[bad[0]]=bad[1]
		malformed.append(copy)
	for v in malformed:
		var data:Dictionary=full.duplicate(true)
		data.garden=v
		check(not f.restore(data) and full==f.snapshot(),"bad save unchanged "+str(v))
	check(f.restore(legacy) and f.garden.snapshot().is_empty(),"legacy load removes prior garden")
	f.add_item("wood",10)
	var before:Dictionary=f.snapshot()
	g.buy(f,"lane")
	check(before==f.snapshot(),"stale state ignored")
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("GARDEN ",checks," checks, ",fails," failures")
	quit(int(fails>0))
