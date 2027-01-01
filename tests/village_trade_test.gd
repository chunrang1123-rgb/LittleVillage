extends SceneTree
const Map=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Book=preload("res://scripts/farm_book.gd")
const Pack=preload("res://scripts/pack_view.gd")
var checks:=0
var failures:=0
var f=Farm.new()
var a=Map.new()
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func tap(k:int)->void:
	var e:=InputEventKey.new()
	e.keycode=k
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
func click(p:Vector2)->void:
	var e:=InputEventMouseButton.new()
	e.pressed=true
	e.position=a.get_global_transform_with_canvas()*p
	e.button_index=MOUSE_BUTTON_LEFT
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
func run()->void:
	root.add_child(a)
	f.frontier=true
	f.coins=12000
	f.add_item("wood",8)
	f.add_item("iron",4)
	f.add_item("carrot",2)
	var before:Dictionary=f.snapshot()
	f.perform_action(4)
	f.perform_action(5)
	f.upgrade_tools()
	f.sell_goods({"carrot":1})
	f.buy_seeds("carrot",2)
	f.buy_supply(null,"saw",1)
	check(f.snapshot()==before,"farm cannot spend or sell")
	var book=Book.new()
	root.add_child(book)
	book.set_seed_shop_allowed(true)
	book.set_market_allowed(true)
	for page in [1,5,6,7]:
		book.open_book(f,page)
		for button in book.find_children("*","Button",true,false):
			if button.is_visible_in_tree():check(not button.text in ["판매","구매","전량 판매 (다시 확인)","2단계로 강화"],"book is read only for commerce")
		book.close_book()
	book.queue_free()
	a.open_region(f,"village")
	a.avatar=a.SHOPS[0][1]
	tap(KEY_E)
	var t=a.trade
	check(t.active(a),"mart")
	for crop in Farm.CROPS.values():check(t.stock(a).has(crop.seed)==(crop.source=="shop"),"seed catalog")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	check(f.snapshot()==before,"pending")
	tap(KEY_ESCAPE)
	check(t.active(a) and f.snapshot()==before,"cancel")
	tap(KEY_ENTER)
	a.avatar=Vector2(144,260)
	tap(KEY_ENTER)
	check(f.snapshot()==before,"location changed")
	a.avatar=a.SHOPS[0][1]
	click(t._slot(1).get_center())
	click(t.PLUS.get_center())
	click(t.ACCEPT.get_center())
	click(t.ACCEPT.get_center())
	check(f.item_count("fruit_sapling")==2 and f.coins==11440,"nursery purchase")
	tap(KEY_UP)
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.item_count("carrot_seed")==6 and f.coins==11240,"seed qty")
	tap(KEY_TAB)
	var idx:int=t.stock(a).find("carrot")
	var sales:int=2*f.sale_prices().carrot
	for i in idx:tap(KEY_DOWN)
	tap(KEY_END)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.item_count("carrot")==0 and f.coins==11240+sales,"batch sale")
	f.trade_in(a,"fruit_sapling",1)
	check(f.item_count("fruit_sapling")==1 and f.coins==11380+sales,"half price nursery return")
	before=f.snapshot()
	f.upgrade_tools(a)
	f.buy_supply(a,"saw",1)
	f.buy_seeds("moonroot",1,a)
	check(f.snapshot()==before,"wrong vendor and wild seed")
	tap(KEY_ESCAPE)
	a.avatar=a.SHOPS[1][1]
	tap(KEY_E)
	check(t.active(a) and t.stock(a).has("new_grade"),"ironmonger")
	tap(KEY_UP)
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.tool_grade==2 and f.item_count("wood")==8 and f.can_capacity()==12 and f.coins==9730+sales,"full price upgrade")
	f.add_item("copper",3)
	f.upgrade_tools(a)
	check(f.tool_grade==3 and f.item_count("wood")==4 and f.can_capacity()==24,"trade in upgrade")
	f.buy_supply(a,"saw",1)
	f.buy_supply(a,"irrigator",1)
	check(f.item_count("saw")==1 and f.item_count("irrigator")==1,"tools")
	f.auto_reap=true
	before=f.snapshot()
	f.buy_supply(a,"saw",1)
	f.buy_supply(a,"separator",2)
	f.trade_in(a,"irrigator",2)
	f.buy_seeds("carrot",1,a)
	f.sell_goods({"wood":1},a)
	check(f.snapshot()==before and f.auto_reap,"no duplicate and invalid quantity")
	f.trade_in(a,"irrigator",1)
	check(not f.auto_reap and f.item_count("irrigator")==0,"sell device disables automation")
	a.close_region()
	before=f.snapshot()
	f.trade_in(a,"saw",1)
	check(f.snapshot()==before,"no stale counter")
	f.day=5
	a.open_region(f,"village")
	a.avatar=a.SHOPS[3][1]
	tap(KEY_E)
	check(a.purchase("seeds"),"market seeds")
	for id in Farm.FRUIT_PRICES:check(f.stall_prices()[id]>f.sale_prices()[id],"fruit sale premiums")
	a.close_region()
	await test_ores()
	a.queue_free()
	var legacy=Farm.new()
	legacy.buy_seeds("carrot",2)
	check(legacy.item_count("carrot_seed")==6 and legacy.coins==200,"legacy")
	await process_frame
	print("TRADE ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func test_ores()->void:
	var original:=Farm.new()
	original.start_farm()
	original.companion.adopt("dog")
	for id in Farm.Expedition.DEEP_ITEMS:original.add_item(id,2)
	var loaded:=Farm.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(original.snapshot()))),"ore save")
	var ledger:=Book.new()
	var pack:=Pack.new()
	root.add_child(ledger)
	root.add_child(pack)
	ledger.open_book(loaded,1)
	await process_frame
	var captions:=[]
	for l in ledger.find_children("*","Label",true,false):captions.append(l.text)
	ledger.close_book()
	pack.open_pack(loaded,Farm.Belt.new(),ledger)
	for id in Farm.Expedition.DEEP_ITEMS:
		var label:String=Farm.Expedition.LABEL[Farm.Expedition.DEEP_ITEMS[id]]
		check((label+"  ×2") in captions,"book "+id)
		check(id in pack._ids and pack._category(id)=="광물" and pack._name(id)==label,"pack "+id)
	pack.close_view()
	pack.queue_free()
	ledger.queue_free()
	a.open_region(loaded,"village")
	a.avatar=a.SHOPS[0][1]
	tap(KEY_E)
	tap(KEY_TAB)
	var t=a.trade
	for id in Farm.Expedition.DEEP_ITEMS:
		var sym:String=Farm.Expedition.DEEP_ITEMS[id]
		check(t._label(id)==Farm.Expedition.LABEL[sym],"mart name "+id)
		var i:="abcdefghij".find(sym)
		if i>=0:
			var source:="지하" if i<5 else "지상"
			check(t._info(loaded,id)=="%s %d층 전용 광물"%[source,19+20*(i%5)],"origin "+id)
		var idx:int=t.stock(a).find(id)
		check(idx>=0,"on shelf "+id)
		if idx<0:continue
		t._choose(a,idx)
		var before:=loaded.coins
		tap(KEY_ENTER)
		check(loaded.coins==before and loaded.item_count(id)==2,"quote "+id)
		tap(KEY_ENTER)
		check(loaded.coins==before+Farm.Expedition.VALUES[id] and loaded.item_count(id)==1,"sell one "+id)
	a.close_region()
	var replay:=Farm.new()
	check(replay.restore(JSON.parse_string(JSON.stringify(loaded.snapshot()))) and replay.coins==loaded.coins,"payment saved")
	for id in Farm.Expedition.DEEP_ITEMS:check(replay.item_count(id)==1,"remaining stock "+id)
