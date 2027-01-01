extends SceneTree
const Game=preload("res://scripts/game_state.gd")
const Main=preload("res://scenes/main.tscn")
const Rates=preload("res://scripts/market_rates.gd")
var checks:=0
var failures:=0

func check(ok:bool,tag:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<15:printerr("FAIL ",tag)

func tap(k:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=k
	ev.physical_keycode=k
	for down in [true,false]:
		ev.pressed=down
		root.push_input(ev,true)

func _initialize()->void:
	run.call_deferred()

func decade()->void:
	var f:=Game.new()
	f.start_farm()
	f.fields.seed=1834
	var bases:=f.base_prices()
	var low:={}
	var high:={}
	var totals:={}
	var outcomes:={}
	var under:=0
	var doubles:=0
	var previous:=""
	for d in range(1,1121):
		f.day=d
		var annual:=Rates.news(f,d,true)
		var local:=Rates.news(f,d,false)
		check(annual.id!=local.id,"distinct bulletins")
		if (d-1)%112==0:
			check(annual.id!=previous and annual.phase=="소문" and f.can_plant(annual.id),"annual advance")
			previous=annual.id
		for item in [annual,local]:
			var q:=Rates.quote(f,item.id,d,bases[item.id])
			check(q.order==item.bonus and ((d<item.onset)==(q.order==0)),"lead time")
			if d==item.onset:outcomes[item.phase]=true
		var prices:=f.sale_prices()
		for id in prices:
			if Rates.group(f,id)<0:
				check(prices[id]==bases[id],"fixed "+id)
				continue
			var band:Array=Rates.RANGES[Rates.tier(f,id)]
			var percent:=100.0*int(prices[id])/int(bases[id])
			var p:int=prices[id]
			check(p>=roundi(bases[id]*band[0]/100.0) and p<=roundi(bases[id]*band[1]/100.0),"range "+id)
			low[id]=mini(low.get(id,p),p)
			high[id]=maxi(high.get(id,p),p)
			totals[id]=float(totals.get(id,0))+percent
			if id=="onion":
				under+=int(p<Game.CROPS.onion.seed_price)
				doubles+=int(p>=2*int(bases[id]))
		if d%5==0:
			var stall:=f.stall_prices()
			for id in ["onion","apple","fish_red_bream"]:
				check(stall[id]==roundi(prices[id]*1.2),"daily market premium")
	check(outcomes.size()==3,"all demand outcomes")
	check(under>0 and doubles>0,"onion can fall below seed cost or double")
	print("10 YEARS 1120 days / ",low.size()," traded items / onion below seed ",under," double ",doubles)
	for id in ["carrot","potato","onion","apple","fish_red_bream"]:
		print(id," ",low[id],"..",high[id]," mean % ",snappedf(totals[id]/1120.0,0.01))
		check(absf(totals[id]/1120.0-100)<18,"decade drift "+id)
	var last:=f.sale_prices()
	var clean:=last.duplicate()
	last.onion=0
	check(f.sale_prices()==clean,"price list is detached")
	f.fields.seed+=7
	check(f.sale_prices()!=clean,"new household evicts old prices")
	f.fields.seed-=7
	check(f.sale_prices()==clean,"same day repeatable")
	for id in ["milk","onion_seed","absent"]:
		check(Rates.bids(f,id).is_empty(),"not a bidding item")
	check(Rates.bids(f,"apple")==Rates.bids(f,"apple"),"no bid rerolls")

func run()->void:
	decade()
	var w=Main.instantiate()
	var prefix:="user://quote_%d_"%OS.get_process_id()
	w.options_path=prefix+"prefs.cfg"
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w._present_title()
	await process_frame
	tap(KEY_ENTER)
	tap(KEY_ESCAPE)  # Skip the return to Solnae.
	tap(KEY_1)
	tap(KEY_ENTER)
	var f=w.state
	var a=w.regions
	var board=w.price_board
	var focus:Vector2=w._camera_focus(w.START_POSITION,0.62)
	var view:=Rect2(focus-Vector2(320,180)/0.62,Vector2(640,360)/0.62)
	check(view.encloses(w.Courtyard.BASE_YARD) and w._camera_focus(w.START_POSITION,0.74)==w.START_POSITION,"wide overview covers yard")
	f.tick(180)
	var before:Dictionary=f.snapshot()
	tap(KEY_F9)
	check(board.visible and w._modal_open() and board.reports[0].phase=="소문","F9 on first spring")
	tap(KEY_3)
	tap(KEY_PAGEDOWN)
	check(board.tab==2 and board.index==6,"fish paging")
	tap(KEY_2)
	check("apple" in board.goods and board.prices.apple==f.sale_prices().apple,"fruit")
	tap(KEY_Q)
	check(board.goods[board.index]==board.reports[0].id,"school lookup")
	tap(KEY_E)
	check(board.goods[board.index]==board.reports[1].id,"local lookup")
	tap(KEY_ESCAPE)
	check(not w._modal_open() and before==f.snapshot(),"read only")
	a.open_region(f,"village")
	for who in ["seeds","farmer","market","cook"]:
		var person={"id":who,"name":"주민","pos":a.avatar,"line":"어서 와요."}
		a._talk(person)
		tap(KEY_2)
		tap(KEY_ENTER)
		check(a.chat.turn==2 and a.chat.replies[1][2]==Rates.news(f,1,who in ["seeds","farmer"]).text,"rumor "+who)
		tap(KEY_ENTER)
	a.avatar=a.SHOPS[0][1]
	tap(KEY_E)
	var trade=a.trade
	check(Rates.news(f,1,true).name in trade._note,"heard news before buying")
	var pos:int=trade.stock(a).find("onion_seed")
	check(pos>=0,"seeds exist")
	for i in pos:tap(KEY_DOWN)
	check("변동형" in trade._info(f,"onion_seed") and "안정형" in trade._info(f,"carrot_seed"),"risk before purchase")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.item_count("onion_seed")==1 and f.coins==Game.START_COINS-145,"buy")
	tap(KEY_ESCAPE)
	a.close_region()
	f.select_crop("onion")
	if f.contextual_tool(0)=="hoe":f.use_tool("hoe",0)
	f.use_tool("seed",0)
	for n in 4:
		if f.contextual_tool(0)=="water":
			if f.fields.water==0:f.fields.fill(f)
			f.use_tool("water",0)
		f.sleep_until_morning()
		f.tick(180)
	check(f.harvest_ready(0) and f.day==5,"four day crop")
	f.use_tool("sickle",0)
	var qty:int=f.item_count("onion")
	check(qty>0,"real onion harvest")
	before=f.snapshot()
	var copy:=Game.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(before))) and copy.sale_prices()==f.sale_prices() and Rates.bids(copy,"onion")==Rates.bids(f,"onion"),"reload reproduces day and offers")
	var bids:=Rates.bids(f,"onion")
	var best:int=bids.max()
	f.auction_goods("onion",1,null,f.day,best)
	check(before==f.snapshot(),"must visit")
	a.open_region(f,"village")
	a.avatar=a.SHOPS[0][1]
	tap(KEY_E)
	tap(KEY_TAB)
	for i in trade.stock(a).find("onion"):tap(KEY_DOWN)
	f.auction_goods("onion",1,a,f.day-1,best)
	f.auction_goods("onion",1,a,f.day,best+1)
	f.auction_goods("onion",qty+1,a,f.day,best)
	f.auction_goods("wood",1,a,f.day,999)
	check(before==f.snapshot(),"bad lot, unit, stale price rejected")
	tap(KEY_END)
	tap(KEY_B)
	tap(KEY_B)
	check(trade._bid_open() and before==f.snapshot(),"bids alone don't sell")
	tap(KEY_ESCAPE)
	check(not trade._bid_open() and trade.active(a) and before==f.snapshot(),"reject all")
	tap(KEY_B)
	tap(KEY_ENTER)
	check(f.item_count("onion")==0 and f.coins==before.coins+qty*best,"settle best bid once")
	tap(KEY_ESCAPE)
	a.close_region()
	w.queue_free()
	await process_frame
	print("MARKET RATES ",checks," checks, ",failures," failures")
	quit(int(failures>0))
