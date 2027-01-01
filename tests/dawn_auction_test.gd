extends SceneTree
const Game=preload("res://scripts/game_state.gd")
const Area=preload("res://scripts/region_map.gd")
var checks:=0
var failures:=0

func check(ok:bool,why:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",why)

func tap(key:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=key
	for down in [true,false]:
		ev.pressed=down
		root.push_input(ev,true)

func _initialize()->void:
	run.call_deferred()

func run()->void:
	var f:=Game.new()
	f.start_farm()
	f.companion.adopt("cat")
	f.fields.seed=6666
	f.add_item("onion",8)
	f.tick(180)
	var a:=Area.new()
	root.add_child(a)
	a.open_region(f,"village")
	a.avatar=a.SHOPS[0][1]
	tap(KEY_E)
	tap(KEY_TAB)
	var t=a.trade
	var pos:int=t.stock(a).find("onion")
	for i in pos:tap(KEY_DOWN)
	var initial:=f.snapshot()
	tap(KEY_END)
	tap(KEY_N)
	check(f.snapshot()==initial and not t._next_open(),"no silent quantity truncation")
	tap(KEY_HOME)
	tap(KEY_RIGHT)
	tap(KEY_N)
	tap(KEY_N)
	check(f.snapshot()==initial and t._next_open(),"requires explicit offer acceptance")
	tap(KEY_ESCAPE)
	check(not t._next_open() and t.active(a) and f.snapshot()==initial,"cancel dispatch")
	tap(KEY_N)
	tap(KEY_B)
	check(t._bid_open() and not t._next_open() and f.snapshot()==initial,"switch to live offers")
	tap(KEY_N)
	tap(KEY_RIGHT)
	check(not t._next_open() and f.snapshot()==initial,"quantity invalidates quote")
	tap(KEY_N)
	a.avatar=Vector2(40,100)
	tap(KEY_ENTER)
	check(f.snapshot()==initial,"must remain at mart")
	a.avatar=a.SHOPS[0][1]
	for n in 2:tap(KEY_RIGHT)
	tap(KEY_N)
	tap(KEY_ENTER)
	check(f.item_count("onion")==5 and f.coins==initial.coins and f.auction.qty==3,"take only tendered crop")
	var saved:=f.snapshot()
	tap(KEY_N)
	check(f.snapshot()==saved and not t._next_open(),"once per day")
	tap(KEY_ESCAPE)
	a.close_region()
	check(not f.auction.settle(f) and f.snapshot()==saved,"no early payment")
	var due:int=3*Game.Rates.bids(f,"onion",2).max()
	var band:=Game.DawnAuction.bounds(f,"onion",3)
	check(due>=band.x and due<=band.y,"payout within preview")
	var g:=Game.new()
	check(g.restore(JSON.parse_string(JSON.stringify(saved))) and g.auction.qty==3,"pending shipment saved")
	for pair in [["qty",6],["qty",1.5],["item","wood"],["item","onion_seed"],["paid",true],["paid",2],["placed",2]]:
		var d:=saved.duplicate(true)
		d.auction[pair[0]]=pair[1]
		var before:=g.snapshot()
		check(not g.restore(d) and g.snapshot()==before,"forged "+str(pair))
	f.sleep_until_morning()
	g.tick(Game.ACTIVE_MINUTES)
	check(f.coins==initial.coins+due and g.coins==f.coins and f.auction.paid and g.auction.paid,"normal and forced sleep settle")
	check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and g.auction.paid and not g.auction.settle(g),"receipt cannot be cashed twice")
	g.sleep_until_morning()
	check(g.coins==initial.coins+due,"one settlement after two sleeps")
	check(g.restore(saved),"reload for cap")
	g.coins=Game.MAX_COINS
	g.sleep_until_morning()
	g.sleep_until_morning()
	check(not g.auction.paid and g.coins==Game.MAX_COINS and g.auction.amount(g)==due,"full wallet holds original offer")
	g.coins-=due
	check(g.auction.settle(g) and g.coins==Game.MAX_COINS and not g.auction.settle(g),"recover exactly once")
	check(g.restore(initial) and g.auction.placed==0,"empty old save clears receipt")
	var up:=0
	var down:=0
	for d in range(1,1121):
		for id in ["onion","carrot","pear","fish_red_bream"]:
			var b:=Game.DawnAuction.bounds(f,id,5)
			var val:int=Game.Rates.bids(f,id,d+1).max()*5
			check(b.x<=val and b.y>=val,"valid range "+id)
			if id=="onion":
				var normal:int=5*Game.Rates.quote(f,id,d,Game.CROPS.onion.price).unit
				up+=int(val>normal)
				down+=int(val<normal)
	check(up>200 and down>200,"neither option dominates every day")
	print("DAWN AUCTION onion 1120 dates / higher ",up," lower ",down," unchanged ",1120-up-down)
	a.queue_free()
	await process_frame
	print("DAWN AUCTION ",checks," checks, ",failures," failures")
	quit(int(failures>0))
