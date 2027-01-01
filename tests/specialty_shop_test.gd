extends SceneTree
## Sell to the same local shop with different career paths. Date jumps stand
## for passing seasons only. Staff, stock, permits and transactions are real.
const Farm=preload("res://scripts/game_state.gd")
const ShopPanel=preload("res://scripts/shop_view.gd")
var checks:=0
var failures:=0

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<14:printerr("FAIL ",why)
	return ok

func tap(key:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=key
	for down in [true,false]:
		ev.pressed=down
		root.push_input(ev,true)

func _initialize()->void:
	run.call_deferred()

func owner(focus:String)->Farm:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("cat")
	f.day=113
	f.fields.seed=1874
	f.coins=300000
	check(f.pathways.choose(f,focus),"enrol "+focus)
	for i in 42:
		f.pathways.record(focus,f.day)
		f.sleep_until_morning()
	check(f.pathways.grade()==3,"mastered "+focus)
	f.day=217
	for i in 8:
		f.coop.act(f,4)
		if i<7:f.sleep_until_morning()
	check(not f.coop.rows(f)[4].can_upgrade,"no new deed before year three")
	f.sleep_until_morning()
	f.coop.upgrade(f,4)
	check(f.coop.stage(4)==1 and f.day==225,"first shop year three")
	return f

func specialization()->void:
	var products:={"forest":"wood","hunt":"shiitake","farm":"onion","ranch":"milk","water":"fish_red_bream","dive":"river_shell","mine":"gold_ore","dungeon":"dragon_core"}
	for id in products:
		var f:=owner(id)
		var shop=f.coop.shop
		var key:String=products[id]
		var track:String=f.pathways.domain()
		f.add_item(key,3)
		shop.hire(f,shop.category(f,key))
		var stock:=shop.goods(f)
		check(stock.any(func(it):return it.id==key and it.track==track and it.focus_pct==12),"offer for "+id)
		var ordinary:=shop.quote(f,{key:2})
		if not check(ordinary.ok and ordinary.gross==roundi(ordinary.base*1.67),"focus and staff "+id):continue
		f.council.industry=track
		f.council.won_year=2
		f.council.chosen_on=211
		var q:=shop.list_goods(f,{key:2})
		check(q.ok and q.gross==roundi(q.base*1.77),"district premium "+id)
		check(q.wages==roundi(q.base*.1) and f.item_count(key)==1,"commission and stock "+id)
		# Policy expires and career switches before collection.
		f.council.industry=""
		f.council.won_year=0
		f.council.chosen_on=0
		f.sleep_until_morning()
		f.pathways.choose(f,"water" if track!="water" else "mine")
		var g:=Farm.new()
		if not check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"roundtrip "+id):continue
		check(g.coop.shop.receipt(g).net==q.net,"honor the listed terms "+id)
		var saved:=g.snapshot()
		for v in [{"grade":4,"focus":track,"direction":track},{"grade":1,"focus":"fake","direction":track},{"grade":0,"focus":track,"direction":track},{"grade":1,"focus":track,"direction":"unknown"},{"grade":1,"focus":track,"coins":99}]:
			var bad:=saved.duplicate(true)
			bad.coop.store.shop.terms=v
			check(not g.restore(bad) and g.snapshot()==saved,"reject forged compensation")
		var coins:=g.coins
		g.coop.act(g,4)
		g.coop.act(g,4)
		check(g.coins==coins+q.net and not g.coop.shop.snapshot().has("terms"),"one payment "+id)

func run()->void:
	specialization()
	var f:=owner("water")
	var s=f.coop.shop
	f.add_item("wood",29)
	f.add_item("iron",6)
	f.add_item("fish_red_bream",60)
	s.hire(f,2)
	check(s.capacity(f)==2 and s.capacity(f,2)==8,"two slots with one worker")
	for k in f.StreamFishing.FISH:
		var g:=Farm.new()
		g.start_farm()
		g.add_item(k,1)
		check(g.coop.shop.goods(g).any(func(v):return v.id==k and v.track=="water"),"fish catalogue "+k)
	for k in f.Expedition.ORE.values():
		check(s.category(f,k)==1,"ore selection "+k)
	for grade in [1,2]:
		var cap:int=s.capacity(f)
		for z in grade:
			check(s.list_goods(f,{"fish_red_bream":cap}).ok,"list full shelf")
			f.tick(130.0)
			f.coop.act(f,4)
		f.day=448 if grade==1 else 1008
		check(not f.coop.rows(f)[4].can_upgrade,"respect upgrade year")
		f.sleep_until_morning()
		f.coop.upgrade(f,4)
		s.hire(f,grade-1)
		check(f.coop.stage(4)==grade+1 and s.capacity(f)==(8 if grade==1 else 18),"anniversary capacity")
		check(not s.quote(f,{"fish_red_bream":s.capacity(f)+1}).ok,"reject overflow")
	var panel:=ShopPanel.new()
	root.add_child(panel)
	panel.open_view(f)
	for i in panel._goods.size():
		if panel._goods[panel.selected].id=="fish_red_bream":break
		tap(KEY_DOWN)
	tap(KEY_END)
	await process_frame
	check(panel._count()==18 and panel._quote.ok,"stock all 18 slots")
	tap(KEY_HOME)
	check(panel.basket.is_empty(),"remove whole row")
	tap(KEY_END)
	tap(KEY_ENTER)
	check(panel.listed and s.basket.get("fish_red_bream",0)==18,"sell by keyboard")
	var g:=Farm.new()
	check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and g.coop.shop.receipt(g).count==18,"save full ten-year consignment")
	panel.queue_free()
	await process_frame
	print("SPECIALTY SHOP ",checks," checks, ",failures," failures")
	quit(int(failures>0))
