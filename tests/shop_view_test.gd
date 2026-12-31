extends SceneTree
## Real key and pointer dispatch on an owned counter. Save paths are never opened.
const Farm=preload("res://scripts/game_state.gd")
const ShopPanel=preload("res://scripts/shop_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var panel:=ShopPanel.new()
var closes:=0
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,title:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",title)

func key(code:int,echo:=false)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.echo=echo
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func click(rect:Rect2,twice:=false)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=panel.get_global_transform_with_canvas()*rect.get_center()
	e.double_click=twice
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func run()->void:
	check(ShopPanel._won(0)=="0원" and ShopPanel._won(-2000)=="−2,000원" and ShopPanel._won(1000000000)=="1,000,000,000원","money and commission formatting")
	var f:=Farm.new()
	root.add_child(panel)
	panel.closed.connect(func(): closes+=1)
	await process_frame
	panel.open_view(f)
	check(not panel.visible,"cannot hire before purchase")
	f.day=225
	f.coins=300000
	for i in 8:
		f.coop.act(f,4)
		f.sleep_until_morning()
	f.coop.upgrade(f,4)
	check(f.coop.stage(4)==1,"store purchased")
	var shop=f.coop.shop
	panel.open_view(f)
	check(panel.visible and panel.staffing and panel.candidate==0,"go to hiring first")
	var old:=f.snapshot()
	key(KEY_ENTER,true)
	click(panel._hire_button(0),true)
	check(f.snapshot()==old,"ignore echo and double click")
	key(KEY_TAB)
	key(KEY_RIGHT)
	check(panel.basket.is_empty() and panel._goods.is_empty(),"empty shelf")
	key(KEY_ENTER)
	check(panel.staffing and f.snapshot()==old,"no staff returns to hiring")
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(shop.staff==[1] and panel._staff==[1],"hire forager")
	key(KEY_UP)
	key(KEY_ENTER)
	check(shop.staff==[1],"cannot exceed capacity")
	click(panel._hire_button(1))
	check(shop.staff.is_empty(),"release forager by pointer")
	click(panel._hire_button(0))
	check(shop.staff==[0],"hire farmer by pointer")
	click(ShopPanel.CLOSE)
	check(not panel.visible and closes==1 and not panel.listed and shop.staff==[0],"close retains hire")
	f.add_item("carrot",4)
	f.add_item("shiitake",1)
	f.add_item("milk",1)
	f.add_item("wood",6)
	panel.open_view(f)
	check(not panel.staffing and panel._goods.size()==3 and panel._goods[0].id=="carrot","staffed shop shows eligible inventory")
	old=f.snapshot()
	key(KEY_LEFT)
	check(panel.basket.is_empty(),"never negative")
	key(KEY_RIGHT)
	key(KEY_RIGHT,true)
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(panel.basket=={"carrot":1,"shiitake":1},"mix two goods by keyboard")
	var q:Dictionary=shop.quote(f,panel.basket)
	check(q.ok and q==panel._quote and q.net==q.gross-q.wages and q.net>q.base,"displayed quote matches the sale")
	key(KEY_RIGHT)
	check(panel.basket=={"carrot":1,"shiitake":1},"capacity enforced")
	key(KEY_X)
	check(panel.basket.is_empty(),"clear draft")
	click(panel._sign(2,true))
	click(panel._sign(2,true))
	check(panel.basket=={"milk":1},"cannot exceed inventory by pointer")
	click(panel._sign(2,false))
	check(panel.basket.is_empty(),"unlist by pointer")
	key(KEY_ESCAPE)
	check(not panel.visible and closes==2 and f.snapshot()==old,"draft is free to cancel")
	panel.open_view(f)
	key(KEY_RIGHT)
	f.remove_item("carrot",1)
	old=f.snapshot()
	key(KEY_ENTER)
	check(panel.visible and f.snapshot()==old and panel.basket.is_empty(),"changed stock invalidates displayed quote")
	click(panel._sign(0,true))
	click(panel._sign(1,true))
	click(ShopPanel.SEND,true)
	check(panel.visible and f.snapshot()==old,"double-click does not sell")
	var cash:=f.coins
	click(ShopPanel.SEND)
	check(not panel.visible and panel.listed and closes==3,"one accepted listing closes the view")
	check(f.item_count("carrot")==2 and f.item_count("shiitake")==0 and f.item_count("milk")==1,"only confirmed units used")
	check(shop.basket=={"carrot":1,"shiitake":1} and f.coins==cash,"items committed, payment due later")
	f.tick(q.minutes)
	f.coop.act(f,4)
	check(f.coins==cash+q.net,"receipt matches quote")
	f.coop.upgrade(f,4)
	check(f.coop.stage(4)==2,"expand with actual sale")
	for id in f.CROPS: f.add_item(id,2)
	panel.open_view(f)
	check(not panel.listed and panel.selected==0,"reopen clears transient state")
	key(KEY_TAB)
	key(KEY_DOWN)
	key(KEY_ENTER)
	check(shop.staff==[0,1],"two workers after expanding")
	click(ShopPanel.STOCK)
	click(ShopPanel.NEXT)
	check(panel.selected==ShopPanel.PAGE,"next page")
	click(panel._sign(ShopPanel.PAGE,true))
	var item:String=panel._goods[ShopPanel.PAGE].id
	key(KEY_PAGEUP)
	check(panel.selected==0 and panel.basket=={item:1},"move pages without losing selections")
	key(KEY_RIGHT)
	key(KEY_RIGHT)
	key(KEY_TAB)
	key(KEY_ENTER)
	check(panel.basket.is_empty() and shop.staff==[0],"capacity reduction cannot submit excess items")
	key(KEY_TAB)
	key(KEY_RIGHT)
	key(KEY_ENTER)
	check(panel.listed and not panel.visible and shop.basket=={"carrot":1},"submit by keyboard")
	panel.queue_free()
	await process_frame
	Art.clear_cache()
	print("SHOP VIEW ",checks," checks, ",failures," failures")
	quit(int(failures>0))
