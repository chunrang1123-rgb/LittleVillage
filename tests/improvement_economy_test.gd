extends SceneTree
## Check actual farm transactions and timers with and without each upgrade.
## Dates, raw supplies and funds serve as fixtures. Never assign upgrade ranks.
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const Save=preload("res://scripts/save_store.gd")
const Rest=preload("res://scripts/rest_timer.gd")
var checks:=0
var failed:=0
var map=Region.new()

func _initialize()->void:run.call_deferred()

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failed+=1
		printerr("FAIL ",what)

func fresh(day:=1009):
	var f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.day=day
	f.coins=2000000
	return f

func tap(key:int)->void:
	var e:=InputEventKey.new()
	e.keycode=key
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)

func visit(f,shop:int)->void:
	map.open_region(f,"village")
	map.set_process(false)
	map.avatar=map.SHOPS[shop][1]
	tap(KEY_E)
	check(map.trade.active(map),"entered village store "+str(shop))

func buy(f,id:String,n:int)->void:
	for i in n:
		var offer:Dictionary=f.improvements.row(f,id)
		var cash:int=f.coins
		var previous:={}
		for item in offer.needs:
			previous[item]=f.item_count(item)
			f.add_item(item,offer.needs[item])
		f.improvements.buy(f,id)
		check(f.improvements.level(id)==i+1 and cash-f.coins==offer.price,"purchase "+offer.name)
		for item in offer.needs:check(f.item_count(item)==previous[item],"paid "+item+" for "+offer.name)

func roundtrip(f):
	var loaded=Farm.new()
	# Compare against the encoded save to allow normal JSON timer precision.
	var data:=JSON.stringify(f.snapshot())
	check(loaded.restore(JSON.parse_string(data)) and JSON.stringify(loaded.snapshot())==data,"full save round trip "+str(f.improvements.snapshot()))
	return loaded

func canteen(n:int)->void:
	var f=fresh()
	buy(f,"canteen",n)
	for place in ["outside","shelter","bench","home"]:
		f.vitals.stamina=30
		f.vitals.health=10
		f.vitals.mana=10
		var start:int=f.minute_of_day
		Rest.take(f,place)
		var gain:=Vector3i(f.vitals.stamina-30,f.vitals.health-10,f.vitals.mana-10)
		var expected:=Vector3i(6,2,3) if place=="home" else Vector3i((4 if place=="outside" else 6)+n*2,1,2+maxi(0,n-1))
		check(f.minute_of_day==start+10 and gain==expected,"real rest "+place+str(n))
	f.minute_of_day=Farm.FORCED_SLEEP_MINUTE-10
	var day:int=f.day
	Rest.take(f,"outside")
	check(f.day==day+1 and f.minute_of_day==Farm.WAKE_MINUTE,"rest respects 02:00 cutoff")

func larder(n:int)->void:
	var f=fresh(1010) # five-day market
	var direct:Dictionary=f.sale_prices()
	var stall:Dictionary=f.stall_prices()
	var bids:Array=Farm.Rates.bids(f,"carrot")
	buy(f,"larder",n)
	check(f.sale_prices()==direct and f.stall_prices()==stall and Farm.Rates.bids(f,"carrot")==bids,"independent price channels")
	var allowed:=["carrot","milk","apple","egg","fish_minnow","shiitake"]
	for id in allowed+["wood","iron","wool","copper"]:f.add_item(id,3)
	visit(f,0)
	tap(KEY_TAB)
	var t=map.trade
	for id in allowed+["wood","iron","wool","copper"]:
		var idx:int=t.stock(map).find(id)
		check(idx>=0,"listed "+id)
		if idx<0:continue
		t._choose(map,idx)
		tap(KEY_RIGHT)
		var gross:int=2*roundi(float(direct[id])*(1.0+(n*.04 if id in allowed else 0.0)))
		check(t._price(f,id)*2==gross,"direct quote "+id)
		var before:int=f.coins
		tap(KEY_ENTER)
		check(f.coins==before and f.item_count(id)==3,"quote without settlement "+id)
		tap(KEY_ENTER)
		check(f.coins-before==gross and f.item_count(id)==1,"sale "+id+str(n))
	t._choose(map,t.stock(map).find("carrot"))
	var money:int=f.coins
	tap(KEY_B)
	tap(KEY_ENTER)
	check(f.coins-money==bids.max() and f.item_count("carrot")==0,"immediate auction excludes mart premium")
	map.close_region()
	roundtrip(f)

func barn(n:int,summer:bool)->void:
	var f=fresh(1037 if summer else 1009)
	buy(f,"barn",n)
	f.add_item("wood",6)
	f.housing_build("cow")
	f.housing_buy(7)
	f.housing_buy(12)
	f.housing_feed(7)
	f.housing_feed(12)
	check(f.animal_count(12)==2 and f.animal_count(7)==1 and f.item_count("feed")==0,"mixed barn")
	var speed:float=([1.0,1.1,1.3,1.45] if summer else [1.0,1.1,1.2,1.3])[n]
	var hen:float=Farm.production_real_seconds(Farm.LIVESTOCK[12].seconds)/speed
	var cow:float=Farm.production_real_seconds(Farm.COW_SECONDS)/speed
	var label:=" rank %s summer %s"%[n,summer]
	f.tick(hen-0.05)
	for bird in f.animal_members(12):check(bird.state==Farm.CowState.PROCESSING,"hen pending"+label)
	f=roundtrip(f)
	f.tick(.10)
	for bird in f.animal_members(12):check(bird.state==Farm.CowState.READY,"hen ready"+label)
	f.housing_collect(12)
	check(f.item_count("egg")==4,"both hens yield"+label)
	f.tick(cow-hen-.10)
	check(f.cow_state==Farm.CowState.PROCESSING,"cow pending"+label)
	f.tick(.10)
	check(f.cow_state==Farm.CowState.READY,"cow ready"+label)
	f.housing_collect(7)
	check(f.item_count("milk")==1,"cow yield"+label)

func well(n:int)->void:
	var f=fresh(1011) # Spring 3 clear, 4 wind, 5 rain.
	buy(f,"well",n)
	f.fields.expanded=true
	for i in 4:f.fields.plant(f,f.fields.LEGACY[i],0)
	f.add_item("carrot_seed",4)
	for i in 8:f.perform_action(Farm.plot_target(i))
	check(f.crop_states.count(Farm.CropState.PLANTED)==8,"sow on dry day")
	f.sleep_until_morning()
	var slots:int=[0,1,3,6][n]
	check(f.fields.water==n*2,"watering can refilled")
	check(f.crop_states.count(Farm.CropState.WATERED)==slots,"automatic irrigation "+str(n))
	check(f.crop_states.count(Farm.CropState.PLANTED)==8-slots,"limited irrigation "+str(n))
	f.fields.water=5
	f.sleep_until_morning()
	check(f.fields.water==mini(6,5+n*2),"watering can clipped")
	check(f.crop_states.count(Farm.CropState.WATERED)==8,"rain covers all")
	for i in 8:check(f.crop_care.plots[i].count==(2 if i<slots else 1),"single care per day")
	roundtrip(f)
	visit(f,1)
	f.buy_supply(map,"irrigator",1)
	map.close_region()
	f.fields.water=0
	f.sleep_until_morning()
	check(f.item_count("irrigator")==1 and f.fields.water==n*2,"water supply with irrigator")

func tools(n:int)->void:
	var f=fresh()
	visit(f,1)
	for i in 2:f.upgrade_tools(map,true)
	map.close_region()
	check(f.tool_grade==3,"hardware prerequisite")
	buy(f,"tools",n)
	var before:int=f.vitals.stamina
	f.perform_action(0)
	check(before-f.vitals.stamina==(2 if n==0 else 1),"seed cost "+str(n))
	f.fields.water=1
	f.perform_action(0)
	for i in 3:f.sleep_until_morning()
	var expected:int=1+f.crop_bonus(0)+maxi(0,n-1)
	check(f.crop_states[0]==Farm.CropState.RIPE,"carrot maturity")
	f=roundtrip(f)
	f.perform_action(0)
	check(f.item_count("carrot")==expected,"manual harvest "+str(n))
	visit(f,1)
	f.buy_supply(map,"irrigator",1)
	map.close_region()
	f.toggle_auto_reap()
	f.perform_action(1)
	for i in 3:f.sleep_until_morning()
	check(f.auto_reap and f.crop_states[1]==Farm.CropState.EMPTY and f.item_count("carrot")>=expected+1+maxi(0,n-1),"automatic harvest "+str(n))

func invalid()->void:
	var f=fresh(1)
	for tier in [1,2]:
		var h:Dictionary=f.improvements.row(f,"house")
		var t:Dictionary=f.improvements.row(f,"tools")
		check(h.name==f.home_offer().to_label and h.price==f.home_offer().coins and h.needs==f.HOME_STAGES[tier].needs and h.reason.contains("V"),"next building estimate "+str(tier))
		check(t.price==f.grade_cost(false) and t.needs==f.TOOL_UPGRADES[tier].needs and t.reason.contains(str(f.grade_cost(true))),"next implement estimate "+str(tier))
		for key in h.needs:f.add_item(key,h.needs[key])
		f.upgrade_home()
		visit(f,1)
		f.upgrade_tools(map,true)
		map.close_region()
		check(f.home_level==tier+1 and f.tool_grade==tier+1,"followed the preview")
	f=fresh(1)
	f.add_item("wood",100)
	f.add_item("iron",100)
	var original:Dictionary=f.snapshot()
	for id in ["tools","house","larder","invalid"]:
		f.improvements.buy(f,id)
		check(f.snapshot()==original,"blocked "+id)
	f.coins=549
	original=f.snapshot()
	f.improvements.buy(f,"canteen")
	check(f.snapshot()==original,"insufficient funds")
	f.coins=1000000
	f.improvements.buy(f,"canteen")
	original=f.snapshot()
	f.improvements.buy(f,"canteen")
	check(f.snapshot()==original,"rank two too early")
	f.day=113
	original=f.snapshot()
	f.improvements.buy(f,"canteen")
	check(f.snapshot()==original,"missing materials")
	var g=fresh()
	f.improvements.buy(g,"canteen")
	check(f.snapshot()==original and g.improvements.snapshot().is_empty(),"stale catalog")
	buy(g,"canteen",3)
	original=g.snapshot()
	g.improvements.buy(g,"canteen")
	check(g.snapshot()==original,"max level")
	var bad:Array=[{},null,"unknown",{"levels":{},"room_day":0},{"levels":{"canteen":1},"room_day":1},{"levels":{"canteen":1},"room_day":-1},{"levels":{"canteen":1},"room_day":1010},{"levels":{"canteen":1},"room_day":0,"extra":true}]
	for id in ["unknown","house","tools"]:bad.append({"levels":{id:1},"room_day":0})
	for v in [null,0,-1,1.5,4,"1",true,INF,NAN]:bad.append({"levels":{"barn":v},"room_day":0})
	for payload in bad:
		var tampered:Dictionary=original.duplicate(true)
		tampered.improvements=payload
		check(not g.restore(tampered) and g.snapshot()==original,"tampered "+str(payload))
	var early:Dictionary=fresh(1).snapshot()
	early.improvements=original.improvements
	check(not g.restore(early) and g.snapshot()==original,"impossible upgrade date")
	var legacy:=Farm.new()
	legacy.add_item("wood",1)
	legacy.coins=5000
	var old:Dictionary=legacy.snapshot()
	legacy.improvements.buy(legacy,"canteen")
	check(old==legacy.snapshot(),"legacy blocked")
	old.improvements=original.improvements
	check(not g.restore(old) and g.snapshot()==original,"tamper legacy")
	for prior in [legacy,fresh(1009)]:
		var old_data:Dictionary=prior.snapshot()
		check(not old_data.has("improvements") and g.restore(old_data) and g.snapshot()==old_data and g.improvements.level("canteen")==0,"old data clears enhancements")

func combined_save()->void:
	var f=fresh()
	visit(f,1)
	for step in 2:
		f.upgrade_tools(map,true)
		f.add_item("wood",f.home_offer().wood)
		if f.home_offer().iron>0:f.add_item("iron",f.home_offer().iron)
		f.upgrade_home()
	map.close_region()
	check(f.tool_grade==3 and f.home_level==3,"base upgrades")
	for id in f.improvements.IDS:buy(f,id,3)
	f.housing_feed(12)
	f.tick(3.0)
	var path:="user://improvement_test_%s_%s.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var pos:=Vector2(150,240)
	var err:String=Save.save_game(f,pos,path)
	check(err.is_empty(),"write all upgrades "+err)
	var restored=Farm.new()
	var result:Dictionary=Save.load_game(restored,path)
	check(result.ok and result.position==pos and restored.improvements.snapshot()==f.improvements.snapshot(),"read all upgrades")
	check(restored.coins==f.coins and is_equal_approx(restored.animal_timer(12),f.animal_timer(12)),"money and production timing persist")
	for file in [path,path+".tmp",path+".bak",path+".rollback"]:
		if FileAccess.file_exists(file):DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

func run()->void:
	root.add_child(map)
	for n in 4:
		canteen(n)
		larder(n)
		barn(n,false)
		barn(n,true)
		well(n)
		tools(n)
	invalid()
	combined_save()
	map.free()
	print("IMPROVEMENT ECONOMY ",checks," checks, ",failed," failures")
	quit(int(failed>0))
