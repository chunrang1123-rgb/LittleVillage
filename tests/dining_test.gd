extends SceneTree
const Food=preload("res://scripts/eateries.gd")
const Counter=preload("res://scripts/dining_view.gd")
const Farm=preload("res://scripts/game_state.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var checks:=0
var errors:=0
var closes:=0
var view:=Counter.new()

func check(condition:bool,reason:String)->void:
	checks+=1
	if not condition:
		errors+=1
		printerr("FAIL ",reason)

func _initialize()->void:
	run.call_deferred()

func key(code:Key,echo:=false)->void:
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	event.echo=echo
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func click(box:Rect2,button:=MOUSE_BUTTON_LEFT,twice:=false)->void:
	var event:=InputEventMouseButton.new()
	event.button_index=button
	event.position=view.get_global_transform_with_canvas()*box.get_center()
	event.double_click=twice
	event.pressed=true
	root.push_input(event,true)
	event.pressed=false
	root.push_input(event,true)

func check_service()->void:
	var s:=Farm.new()
	var names:={}
	check(Food.PLACES.size()==6,"five local restaurants and a cafe")
	for shop in range(Food.PLACES.size()):
		var item:Dictionary=Food.PLACES[shop]
		check(item.menu.size()==(11 if shop==Food.CAFE else 3) and not item.host.is_empty() and not item.hours.is_empty(),"menu size, host and opening hours")
		for minute in [item.start-1,item.start,item.end-1,item.end,0,119]:
			s.minute_of_day=minute
			check(Food.is_open(shop,s)==(minute>=item.start and minute<item.end),"hours "+item.title+str(minute))
		s.minute_of_day=item.start
		for slot in range(item.menu.size()):
			var meal:Dictionary=item.menu[slot]
			if meal.has("tea"):
				check(shop==Food.CAFE and not names.has(meal.name) and meal.price==0,"free brewing with own ingredients")
				names[meal.name]=true
				continue
			check(not names.has(meal.name) and meal.price>0 and meal.price<=Farm.START_COINS,"unique and affordable "+meal.name)
			names[meal.name]=true
			s.coins=Farm.START_COINS
			s.vitals.refill()
			var full:=s.snapshot()
			check(not Food.order(shop,slot,s).ok and full==s.snapshot(),"full pools decline "+meal.name)
			s.vitals.spend(93,35)
			s.vitals.damage(26)
			var before:=s.snapshot()
			var q:=Food.preview(shop,slot,s)
			check(q.ok and q.gain==meal.gain and s.snapshot()==before,"purchase preview "+meal.name)
			s.minute_of_day=item.end%1440
			var closed:=s.snapshot()
			check(not Food.order(shop,slot,s).ok and s.snapshot()==closed,"closing time race "+meal.name)
			s.minute_of_day=item.start
			s.coins=meal.price-1
			var poor:=s.snapshot()
			check(not Food.order(shop,slot,s).ok and s.snapshot()==poor,"insufficient funds "+meal.name)
			s.coins=meal.price
			var sale:=Food.order(shop,slot,s)
			check(sale.ok and s.coins==0 and s.vitals.stamina==7+meal.gain.x and s.vitals.health==4+meal.gain.y and s.vitals.mana==5+meal.gain.z,"payment and recovery "+meal.name)
			check(s.snapshot().inventory==before.inventory and s.life.empty(),"no item or recipe mutation "+meal.name)
			s.coins=Farm.START_COINS
			s.vitals.refill()
			s.vitals.spend(1)
			var actual:=Food.order(shop,slot,s)
			check(actual.ok and actual.gain==Vector3i(1,0,0) and s.vitals.stamina==100,"capped recovery "+meal.name)
	var before:=s.snapshot()
	for pair in [[-1,0],[6,0],[5,11],[2,3],[1,-1]]:
		check(not Food.order(pair[0],pair[1],s).ok and before==s.snapshot(),"invalid venue or dish")
	s.minute_of_day=1000
	s.vitals.spend(0,20)
	check(not Food.order(0,2,s).ok and s.vitals.mana==20,"wrong pool")
	check(Food.order(1,2,s).ok and s.vitals.mana==33,"specialized recovery")
	var copy:=Farm.new()
	check(copy.restore(s.snapshot()) and copy.snapshot()==s.snapshot(),"saved meal result")

func run()->void:
	check_service()
	root.add_child(view)
	view.closed.connect(func(): closes+=1)
	var f:=Farm.new()
	f.minute_of_day=1000
	f.vitals.spend(95,38)
	f.vitals.damage(15)
	var original:=f.snapshot()
	view.open_view(f,-1)
	key(KEY_ENTER)
	check(not view.visible and f.snapshot()==original,"not a valid eatery")
	for i in range(Food.PLACES.size()):
		view.open_view(f,i)
		await process_frame
		check(view.visible and view.shop==i,"open counter")
		key(KEY_ESCAPE)
	check(closes==6 and f.snapshot()==original,"visiting all venues without paying")
	view.open_view(f,1)
	key(KEY_E)
	key(KEY_E,true)
	check(view.visible and view._notice.is_empty() and f.snapshot()==original,"opening key cannot place an order")
	key(KEY_UP)
	check(view.selected==2,"wrap around")
	key(KEY_DOWN)
	check(view.selected==0,"return to first")
	key(KEY_2)
	key(KEY_3,true)
	check(view.selected==1,"number and repeat")
	key(KEY_KP_3)
	check(view.selected==2,"keypad")
	click(Counter.ORDER,MOUSE_BUTTON_WHEEL_UP)
	check(view.selected==1,"wheel")
	click(view._row(2))
	click(Counter.ORDER,MOUSE_BUTTON_LEFT,true)
	key(KEY_ENTER,true)
	check(view.selected==2 and f.snapshot()==original,"preview and duplicate input")
	click(Counter.ORDER)
	var paid:=f.snapshot()
	check(view.visible and view._notice.ok and f.coins==Farm.START_COINS-60,"first payment")
	key(KEY_ENTER)
	check(not view.visible and f.snapshot()==paid,"receipt closes without repeat sale")
	view.open_view(f,0)
	key(KEY_ENTER)
	check(f.coins==Farm.START_COINS-60-220 and f.vitals.stamina==62,"keyboard order")
	click(Counter.CLOSE)
	check(not view.visible and closes==8,"mouse dismissal")
	view.open_view(f,2)
	f.minute_of_day=0
	var midnight:=f.snapshot()
	key(KEY_ENTER)
	check(not view._notice.ok and f.snapshot()==midnight,"rechecking time in modal")
	view.close_view()
	key(KEY_2)
	click(Counter.ORDER)
	check(f.snapshot()==midnight and closes==9,"no stale orders")
	view.queue_free()
	await process_frame
	Art.clear_cache()
	print("DINING ",checks," checks, ",errors," failures")
	quit(int(errors!=0))
