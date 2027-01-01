extends SceneTree
const State=preload("res://scripts/game_state.gd")
const Model=preload("res://scripts/interior.gd")
const Home=preload("res://scripts/home_view.gd")
const Saves=preload("res://scripts/save_store.gd")
const Rest=preload("res://scripts/rest_timer.gd")
var count:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	count+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func key(k:int,echo:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	for down in [true,false]:
		e.pressed=down
		e.echo=down and echo
		root.push_input(e,true)

func click(at:Vector2)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=at
	root.push_input(motion,true)
	for down in [true,false]:
		var mouse:=InputEventMouseButton.new()
		mouse.position=at
		mouse.button_index=MOUSE_BUTTON_LEFT
		mouse.pressed=down
		root.push_input(mouse,true)

func later():
	var f:=State.new()
	check(Saves._restore_file(f,"res://assets/solnae_summer.json").ok,"load later-year farm")
	round_trip(f)
	# The showcase save is already furnished. Exercise the same home from a
	# pre-remodel state, including the exact wood spent by the three stages.
	f.interior=Model.new()
	f.interior.enter(f)
	f.add_item("wood",29)
	return f

func round_trip(f)->void:
	var data:Dictionary=f.snapshot()
	var after:=State.new()
	check(after.restore(JSON.parse_string(JSON.stringify(data,"",true,true))) and data==after.snapshot(),"farm save incl furniture")

func first_day()->void:
	var f:=State.new()
	var p=f.interior
	check(not p.quote(f,"plant").reason.is_empty(),"legacy farm stays unchanged")
	f.start_farm()
	p.enter(f)
	check(p.snapshot().is_empty() and p.comfort()==0 and p.count_placed()==3,"old farm defaults")
	check(not p.store(3) and not p.put(0,1,0,0),"cannot take from or put into unbuilt wing")
	check(not p.put(0,0,7,0) and not p.put(0,0,8,1) and not p.put(0,-1,0,0),"overlap and boundaries")
	check(p.put(0,0,7,2,1,2) and p.store(0) and not p.store(0),"bottom right edge is valid, packing is idempotent")
	round_trip(f)
	check(p.put(0,0,0,1) and p.snapshot().is_empty(),"exact reset")
	f.coins=0
	var before:=f.snapshot()
	p.buy(f,"plant")
	p.buy(f,"missing")
	check(f.snapshot()==before,"invalid order and insufficient funds")
	f.coins=30000
	var wood:=f.item_count("wood")
	if wood>0:f.remove_item("wood",wood)
	p.buy(f,"finish")
	check(p.tier==0 and f.coins==30000,"short material blocks construction")
	f.add_item("wood",55)
	f.add_item("iron",10)
	p.buy(f,"finish")
	check(p.tier==1 and p.finish==1 and f.coins==28200 and f.item_count("wood")==51,"stage one quoted payment")
	before=f.snapshot()
	p.buy(f,"finish")
	p.buy(f,"sofa")
	check(f.snapshot()==before and not p.refinish(2),"upgrade and furniture locks")
	var edit:=p.snapshot()
	edit.items[3].x=4
	check(not Model.new().restore(edit,1),"future starter pieces immutable")
	edit=p.snapshot()
	edit.items.append(Model._piece("tv",-1,0,0,0,0))
	check(not Model.new().restore(edit,1),"locked shop item rejected even in storage")
	f.home_level=2
	p.buy(f,"finish")
	check(p.tier==2 and p.rooms==2 and p.count_placed()==6,"second room and finish")
	check(not p.quote(f,"finish").reason.is_empty(),"top style needs house extension")
	round_trip(f)

func long_term()->void:
	var f=later()
	var p=f.interior
	var start:=Vector4i(f.coins,f.item_count("wood"),f.item_count("iron"),f.item_count("quartz"))
	for t in 3:
		var q:Dictionary=p.quote(f,"finish")
		check(q.reason=="" and q.price==Model.PRICES[t] and q.needs==Model.STOCK[t],"correct tier "+str(t))
		p.buy(f,"finish")
		check(p.finish==t+1 and p.comfort()==t+1,"comfort grows once per stage")
		round_trip(f)
	var cost:=start-Vector4i(f.coins,f.item_count("wood"),f.item_count("iron"),f.item_count("quartz"))
	check(cost==Vector4i(86400,29,6,3),"full quote")
	var money:int=f.coins
	p.buy(f,"finish")
	check(p.refinish(0) and p.comfort()==3 and p.refinish(3) and not p.refinish(4) and f.coins==money,"owned styles free")
	for id in Model.CATALOG:
		var n:int=p.items.size()
		p.buy(f,id)
		money-=Model.CATALOG[id][3]
		check(p.items.size()==n+1 and p.items[n].kind==id and p.items[n].room==-1 and f.coins==money,"order "+id)
	check(p.comfort()==3,"stored furniture gives no benefit")
	for i in Model.START.size():check(p.store(i),"uninstall starter "+str(i))
	for i in Model.CATALOG.size():
		var n:=i+Model.START.size()
		check(p.put(n,i%6,0,0,i%4,i%3) and p.store(n),"install rotate recolor and pack "+str(i))
	for i in 6:
		check(p.put(i+Model.START.size(),i,0,0),"install in room "+str(i))
		check(p.comfort()==3+int(i>=2)+int(i>=5),"comfort threshold "+str(i))
	var rug:=Model.START.size()+Model.CATALOG.keys().find("rug")
	check(p.put(rug,0,0,0) and p.put(rug,0,0,0,1,1),"rug underneath bed")
	p.buy(f,"rug")
	check(not p.put(p.items.size()-1,0,0,0),"rugs cannot overlap")
	p.buy(f,"bed")
	check(not p.put(p.items.size()-1,0,1,1) and p.put(p.items.size()-1,0,3,0),"solid layers collide")
	check(p.store(rug) and p.store(Model.START.size()+1) and p.comfort()==4,"duplicate purchases count once")
	f.vitals.stamina=2
	var recovered:int=Rest.home_stamina(f.home_offer().rest_bonus)+4
	Rest.take(f,"home")
	check(f.vitals.stamina==recovered+2,"ten minute rest includes real decor benefit")
	round_trip(f)
	var orig:Dictionary=p.snapshot()
	for edit in [[0,"x",1],[0,"rotation",4],[0,"palette",3],[0,"x",0.25],[0,"kind","tv"],[1,"room",6],[1,"kind",5],[2,"room",-2],[2,"extra",1],[18,"x",3],[18,"x",8],[18,"kind","unknown"]]:
		var bad:=orig.duplicate(true)
		bad.items[edit[0]][edit[1]]=edit[2]
		check(not p.restore(bad,6) and orig==p.snapshot(),"reject without partial apply "+str(edit))
	for bad in [null,{},{"tier":1,"finish":1,"items":[]},false]:
		check(not p.restore(bad,6) and orig==p.snapshot(),"reject invalid save")
	var data:Dictionary=f.snapshot()
	data.interior.finish=4
	check(not f.restore(data) and orig==p.snapshot(),"bad farm save leaves existing state intact")
	for i in range(p.items.size(),Model.LIMIT):p.buy(f,"plant")
	money=f.coins
	p.buy(f,"plant")
	check(p.items.size()==Model.LIMIT and f.coins==money,"full storage never charges")
	round_trip(f)

func input_test()->void:
	var f=later()
	var p=f.interior
	var panel:=Home.new()
	root.add_child(panel)
	panel.open_home(f)
	await process_frame
	var rooms=panel._rooms
	var ui=rooms.editor
	key(KEY_R)
	key(KEY_I)
	key(KEY_1)
	check(ui.visible and ui.room==0,"view to editor")
	var before:Dictionary=f.snapshot()
	key(KEY_ENTER)
	key(KEY_R)
	key(KEY_C)
	key(KEY_E)
	key(KEY_ESCAPE)
	check(ui.moving<0 and ui.room==1 and f.snapshot()==before,"moving across rooms does not commit until placed")
	key(KEY_Q)
	key(KEY_ENTER)
	key(KEY_R)
	key(KEY_C)
	key(KEY_E)
	key(KEY_ENTER)
	check(p.items[0].room==1 and p.items[0].rotation==1 and p.items[0].palette==1,"move with keyboard")
	key(KEY_SPACE)
	check(p.items[0].room==-1,"pack")
	key(KEY_ENTER)
	key(KEY_1)
	click(Vector2(68,193))
	check(p.items[0].room==0 and p.items[0].x==0 and p.items[0].y==1,"click to install")
	key(KEY_TAB)
	key(KEY_TAB)
	var money:int=f.coins
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(ui.sample==3 and ui.pending.is_empty() and p.estimate(f,3).price==72000 and p.tier==0 and f.coins==money,"future finishes visible but cannot skip tiers")
	key(KEY_LEFT)
	key(KEY_LEFT)
	key(KEY_ENTER)
	key(KEY_ENTER,true)
	check(not ui.pending.is_empty() and f.coins==money,"key repeat cannot spend")
	key(KEY_ESCAPE)
	check(ui.pending.is_empty() and f.coins==money,"cancel quote")
	key(KEY_ENTER)
	f.coins=0
	key(KEY_ENTER)
	check(p.tier==0 and not ui.notice.is_empty(),"recheck quote before payment")
	f.coins=money
	click(ui.OK.get_center())
	click(ui.PAY.get_center())
	check(p.tier==1 and f.coins==money-1800,"mouse remodel")
	click(ui._tab(1).get_center())
	click(ui._product_box(0).get_center())
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(ui.moving==Model.START.size() and f.coins==money-4500,"paid purchase auto-selects new furniture")
	key(KEY_ESCAPE)
	check(p.items.back().room==-1 and not ui.expanded,"cancel placement keeps paid item")
	key(KEY_F)
	key(KEY_E)
	key(KEY_F)
	check(ui.room==1 and ui.visible and not ui.expanded,"full screen room browsing")
	click(ui.EXIT.get_center())
	check(not ui.visible and rooms.choice==1,"return to selected room")
	click(Vector2(580,20))
	check(not rooms.visible and panel.visible,"mouse return to house")
	await process_frame
	check(panel._finish_label.text==Model.FINISH[1],"applied style on home card")
	key(KEY_I)
	check(ui.visible and ui.moving==-1 and ui.pending.is_empty(),"direct house shortcut starts fresh")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	check(not panel.visible,"leave house")
	round_trip(f)
	panel.queue_free()
	await process_frame

func alternate_layout()->void:
	var f=State.new()
	check(Saves._restore_file(f,"res://assets/solnae_summer.json").ok,"model home")
	var plan=f.interior
	var panel:=Home.new()
	root.add_child(panel)
	panel.open_home(f)
	panel._decorate()
	var ui=panel._rooms.editor
	var rooms=panel._rooms
	var full:Dictionary=f.snapshot()
	for i in [3,4,5]:
		rooms.choice=i
		check(rooms._benefit()!=rooms.RECOVER[i],"furnished activity "+str(i))
	key(KEY_B)
	check(plan.side==1 and plan.finish==1 and plan.count_placed()==18,"second design")
	for i in [3,4,5]:
		rooms.choice=i
		check(rooms._benefit()==rooms.RECOVER[i],"only installed benefits "+str(i))
	click(ui.SWAP.get_center())
	check(full==f.snapshot(),"switch twice without losses")
	key(KEY_ENTER)
	key(KEY_B)
	check(ui.moving>=0 and plan.side==0,"block while carrying")
	key(KEY_ESCAPE)
	var cost:int=f.coins
	plan.buy(f,"vase")
	var i:int=plan.items.size()-1
	check(plan.put(i,0,6,3),"new object in A")
	key(KEY_B)
	check(plan.items[i].room==-1 and plan.put(i,1,7,3,1,2),"same object in B")
	key(KEY_B)
	check(plan.items[i].room==0 and f.coins==cost-1500,"no second charge")
	round_trip(f)
	var good:Dictionary=f.snapshot()
	for fault in 4:
		var bad:=good.duplicate(true)
		var layout:Dictionary=bad.interior.layout
		match fault:
			0:layout.items.pop_back()
			1:layout.items[-1].kind="lamp"
			2:layout.side=3
			3:layout.items[-1].x=20
		check(not f.restore(bad) and f.snapshot()==good,"bad second design rejected "+str(fault))
	panel.free()
	var a=State.new()
	a.start_farm()
	var stock:Dictionary=a.interior.items[0].duplicate(true)
	a.interior.change_layout()
	a.interior.store(0)
	a.interior.change_layout()
	check(a.interior.items[0]==stock and a.interior.alternate[0].room==-1,"copy then edit")
	round_trip(a)

func run()->void:
	first_day()
	long_term()
	await input_test()
	alternate_layout()
	preload("res://scripts/minhwa_art.gd").clear_cache()
	print("INTERIOR ",count," checks, ",failures," failures")
	quit(int(failures>0))
