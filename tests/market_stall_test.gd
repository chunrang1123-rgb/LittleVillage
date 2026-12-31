extends SceneTree
const Stall = preload("res://scripts/market_stall.gd")
const Book = preload("res://scripts/farm_book.gd")
const Farm = preload("res://scripts/game_state.gd")
var checks := 0
var errors := 0
var closed := 0
var receipts: Array[String] = []
var stall := Stall.new()

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, why: String) -> void:
	checks += 1
	if not condition:
		errors += 1
		printerr("FAIL ",why)

func key(code: Key, echo:=false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func click(rect: Rect2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = stall.get_global_transform_with_canvas()*rect.get_center()
	event.pressed = true
	root.push_input(event,true)
	event.pressed = false
	root.push_input(event,true)

func run() -> void:
	var farm = Farm.new()
	var book := Book.new()
	root.add_child(stall)
	stall.changed.connect(func(note: String): receipts.append(note))
	stall.closed.connect(func(): closed+=1)
	farm.add_item("carrot",7)
	var cash: int = farm.coins
	stall.open_stall(farm,book)
	await process_frame
	key(KEY_ENTER)
	click(Stall.SELL)
	check(stall.selected_id().is_empty() and not stall.pending and farm.coins==cash,"closed day")
	stall.close_view()
	stall.close_view()
	check(closed==1,"no double close")
	farm.day = 5
	stall.open_stall(farm,book)
	await process_frame
	check(stall.selected_id()=="carrot" and stall.quantity==1,"stocked goods only")
	check(stall._prices.get("carrot")==360,"premium on the quoted unit")
	key(KEY_LEFT)
	check(stall.quantity==1,"minimum one")
	key(KEY_END)
	check(stall.quantity==7,"all stock")
	key(KEY_HOME)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(stall.pending and stall.quantity==2 and farm.coins==cash,"review without spending")
	key(KEY_LEFT)
	key(KEY_ENTER,true)
	check(stall.pending and farm.coins==cash,"ignore repeated keys")
	key(KEY_ESCAPE)
	check(not stall.pending and stall.visible and stall.quantity==2,"cancel retains quantity")
	key(KEY_ENTER)
	key(KEY_ENTER)
	check(not stall.pending and farm.coins==cash,"duplicate Enter safe")
	key(KEY_ENTER)
	key(KEY_LEFT)
	key(KEY_ENTER)
	check(receipts.size()==1 and not receipts[0].is_empty() and farm.coins==cash+720 and farm.item_count("carrot")==5,"keyboard sale paid once")
	cash = farm.coins
	click(Stall.PLUS)
	click(Stall.MINUS)
	click(Stall.ALL)
	check(stall.quantity==5,"mouse quantity")
	click(Stall.SELL)
	click(Stall.SELL)
	check(farm.coins==cash and not stall.pending,"second click on same button cancels")
	click(Stall.SELL)
	farm.remove_item("carrot",1)
	click(Stall.CONFIRM)
	check(farm.coins==cash and farm.item_count("carrot")==4 and not stall.pending,"stock changed before commit")
	click(Stall.SELL)
	farm.day = 6
	click(Stall.CONFIRM)
	check(farm.coins==cash and not stall.pending and stall.selected_id().is_empty(),"market day expired")
	farm.day = 10
	stall.open_stall(farm,book)
	click(Stall.ALL)
	click(Stall.SELL)
	click(Stall.CONFIRM)
	click(Stall.CONFIRM)
	check(farm.coins==cash+1440 and receipts.size()==2 and stall.selected_id().is_empty(),"empty stall after last sale")
	click(Stall.SELL)
	check(not stall.pending,"nothing left to sell")
	await process_frame
	for id in ["carrot","milk","egg","wool","goat_milk","potato","cucumber","tomato","pepper","truffle"]:
		farm.add_item(id,2)
	stall.open_stall(farm,book)
	check(stall._pages()>=2,"multi-page display")
	click(Stall.NEXT)
	check(stall._page()==1,"click next")
	click(stall._row(1))
	check(stall._index==6,"mouse selects row on second page")
	key(KEY_PAGEUP)
	check(stall._index==1 and stall.quantity==1,"page up keeps row")
	key(KEY_PAGEDOWN)
	check(stall._index==6,"page down keeps row")
	key(KEY_UP)
	key(KEY_DOWN)
	check(stall._index==6,"select with arrows")
	farm.coins = Farm.MAX_COINS
	var stock: int = farm.item_count(stall.selected_id())
	click(Stall.SELL)
	click(Stall.CONFIRM)
	check(receipts.size()==2 and farm.item_count(stall.selected_id())==stock and farm.coins==Farm.MAX_COINS,"wallet cap reports no sale")
	await process_frame
	click(Stall.CLOSE)
	check(not stall.visible and closed==2,"clean exit")
	stall.queue_free()
	book.free()
	await process_frame
	print("MARKET STALL %d checks, %d failures" % [checks,errors])
	quit(int(errors>0))
