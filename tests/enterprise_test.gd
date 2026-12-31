extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const View=preload("res://scripts/estate_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var errors:=0
var count:=0
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,note:String)->void:
	count+=1
	if not ok:
		errors+=1
		printerr("FAIL ",note)
func tap(k:int)->void:
	for press in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.pressed=press
		root.push_input(e,true)
func copy(farm:Farm)->Farm:
	var other:=Farm.new()
	check(other.restore(JSON.parse_string(JSON.stringify(farm.snapshot()))),"restore")
	check(other.snapshot()==farm.snapshot(),"state identical")
	return other
func run()->void:
	var f:=Farm.new()
	f.coins=100000
	f.day=106
	for i in 8:
		for j in [4,5]: f.coop.act(f,j)
		if i<7: f.sleep_until_morning()
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==1 and f.day==113,"first deed")
	var v:=View.new()
	root.add_child(v)
	await process_frame
	v.open_view(f,5)
	tap(KEY_TAB)
	check(v.large,"large field tab")
	await process_frame
	var prev:=f.snapshot()
	tap(KEY_SPACE)
	tap(KEY_ESCAPE)
	check(v.large and prev==f.snapshot(),"cancel purchase of seeds")
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(f.coop.field.planted() and f.coop.field.crop=="potato" and f.coins==prev.coins-1200,"buy and plant 12 seed potatoes")
	prev=f.snapshot()
	tap(KEY_SPACE)
	check(f.snapshot()==prev,"no simultaneous care or double planting")
	for i in 2:
		f.sleep_until_morning()
		tap(KEY_SPACE)
		check(f.coop.field.info(f)["yield"]==10+i*2,"care affects actual harvest")
		prev=f.snapshot()
		tap(KEY_SPACE)
		check(prev==f.snapshot(),"care once per day")
	v.close_view()
	f=copy(f)
	for i in 5: f.sleep_until_morning()
	v.open_view(f,5)
	tap(KEY_TAB)
	await process_frame
	tap(KEY_F)
	check(f.coop.field.ready(f),"direct shipping unavailable before enterprise")
	tap(KEY_SPACE)
	check(f.item_count("potato")==12 and f.coop.field.cycles==1 and not f.coop.field.planted(),"full first harvest")
	tap(KEY_ESCAPE)
	check(v.visible and not v.large,"returns to daily patch")
	tap(KEY_ESCAPE)
	f.day=138
	f.coop.field.act(f)
	f.day=169
	f.coop.upgrade(f,4)
	f.coop.shop.hire(f,0)
	check(f.coop.shop.list_goods(f,{"potato":2}).ok,"stock home harvest in own shop")
	f=copy(f)
	check(f.coop.field.ready(f) and f.coop.field.crop=="potato" and f.coop.shop.basket=={"potato":2},"two enterprises in progress across seasons")
	f.coop.field.act(f)
	check(f.item_count("potato")==18,"unattended crop yields eight")
	f.add_item("wood",13)
	f.add_item("iron",3)
	for i in 3:
		f.coop.act(f,5)
		if i!=1: f.coop.upgrade(f,5)
		f.sleep_until_morning()
	check(f.coop.stage(5)==3 and f.coop.field.level(f)==1,"mechanization waits for third year")
	f.day=224
	f.coop.field.act(f)
	f.sleep_until_morning()
	check(f.coop.field.level(f)==3 and f.coop.field.info(f).size==12,"mid-cycle size locked")
	for i in 6: f.sleep_until_morning()
	f.coop.field.act(f)
	f.coop.field.act(f)
	check(f.coop.field.info(f).size==48 and f.coop.field.info(f).care==2,"automatic care and expanded acreage")
	for i in 7: f.sleep_until_morning()
	f=copy(f)
	v.open_view(f,5)
	tap(KEY_TAB)
	await process_frame
	tap(KEY_F)
	tap(KEY_ESCAPE)
	var old:=f.coins
	check(f.coop.field.ready(f),"shipping confirmation cancel")
	tap(KEY_F)
	tap(KEY_ENTER)
	check(f.coins==old+15840 and f.coop.field.cycles==4 and not f.coop.field.planted(),"one delivery at 110 percent")
	tap(KEY_ENTER)
	check(f.coins==old+15840,"no double shipping")
	v.close_view()
	f.vitals.refill()
	f.coop.field.act(f)
	f.wild_days=[1,113]
	f=copy(f)
	var data:=f.snapshot()
	for k in ["start","tier","visits","crop","cut","cycles","last"]:
		var bad:=data.duplicate(true)
		bad.coop.land.field[k]=-1
		check(not f.restore(bad) and f.snapshot()==data,"invalid crop save "+k)
	for bad_days in [[],null,[0,true],[99999,1],[0,-1]]:
		var bad:=data.duplicate(true)
		bad.wild_days=bad_days
		check(not f.restore(bad) and f.snapshot()==data,"invalid outdoor day")
	f.day+=8
	f.add_item("potato",Farm.MAX_ITEM_COUNT-f.item_count("potato"))
	f.coins=Farm.MAX_COINS
	prev=f.snapshot()
	f.coop.field.act(f,true)
	f.coop.field.act(f)
	check(f.snapshot()==prev,"full inventory or money leaves harvest intact")
	v.queue_free()
	await process_frame
	Art.clear_cache()
	print("ENTERPRISE ",count," checks ",errors," failures")
	quit(int(errors>0))
