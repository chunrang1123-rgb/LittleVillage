extends SceneTree
## Exercise town controls through viewport events. Destinations are set
## explicitly so tests never rely on an NPC being at a landmark by chance.
const Main=preload("res://scenes/main.tscn")
const Farm=preload("res://scripts/game_state.gd")
const Store=preload("res://scripts/save_store.gd")
const Fleet=preload("res://scripts/local_travel.gd")
const District=preload("res://scripts/district.gd")
const Transport=preload("res://scripts/transport.gd")
const Map=preload("res://scripts/transit_map.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var game
var area
var ride
var farm
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<=25: printerr("FAIL ",note)

func key(code:int,pressed:bool)->void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	root.push_input(e,true)

func tap(code:int)->void:
	key(code,true)
	key(code,false)

func click(index:int)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=down
		e.position=ride.get_global_transform_with_canvas()*ride.rect(index).get_center()
		root.push_input(e,true)

func visit(p:Vector2)->void:
	if not area.visible: area.open_region(farm,"village")
	area.listen(false)
	area.avatar=p
	area.pet_position=p+Vector2(12,7)
	check(not area.blocked(p),"walkable arrival "+str(p))

func panel(code:int,category:String)->bool:
	tap(code)
	var open:bool=ride.visible and ride.page==category and area.browsing() and area.suspended
	check(open,"key %d opens %s at %s, actual %s"%[code,category,area.avatar,ride.page])
	return open

func outside(note:String)->void:
	check(area.visible and not area.browsing() and not area.suspended and not ride.visible,note)

func motion_and_refill()->void:
	visit(Vector2(305,161))
	for i in 5:
		var m:String=Fleet.MODES[i]
		var old_fuel:int=farm.travel.fuel
		var old_charge:int=farm.travel.charge
		var old_money:int=farm.coins
		if not panel(KEY_P,"ride"): return
		key(KEY_D,true)
		area._process(0.1)
		key(KEY_D,false)
		check(area.avatar==Vector2(305,161),"ride menu freezes movement")
		if i==2: click(i)
		else: tap(KEY_1+i)
		outside("resume after "+m)
		check(ride.kind==m and not farm.rider.mounted,"ride "+m)
		key(KEY_D,true)
		area._process(0.10)
		key(KEY_D,false)
		var d:float=area.avatar.x-305
		check(absf(d-Fleet.SPEED[m]*0.10)<0.01,"speed "+m)
		check((old_charge>farm.travel.charge)==(m=="kick"),"battery only for kickboard "+m)
		check((old_fuel>farm.travel.fuel)==(m in ["scooter","pickup","car"]),"fuel only for motors "+m)
		tap(KEY_X)
		check(ride.kind=="walk" and farm.coins==old_money,"dismount without fee "+m)
		area.avatar=Vector2(305,161)
	# Out of battery/fuel on the road. Charging overnight only tops off the kickboard.
	for i in [1,4]:
		if i==1: farm.travel.charge=1
		else: farm.travel.fuel=1
		if not panel(KEY_P,"ride"): return
		tap(KEY_1+i)
		key(KEY_D,true)
		area._process(0.10)
		key(KEY_D,false)
		check(ride.kind=="walk" and not farm.travel.ready(Fleet.MODES[i]),"empty vehicle returned")
		if not panel(KEY_P,"ride"): return
		tap(KEY_1+i)
		check(ride.visible and ride.kind=="walk" and ride.note!="","empty vehicle unavailable")
		tap(KEY_ESCAPE)
	tap(KEY_G)
	check(area.guide.goal=="솔내주유소" and area.guide.target==District.GAS,"G away from station tracks fuel stop")
	area.guide.reset()
	visit(District.GAS)
	for electric in [false,true]:
		if not panel(KEY_E if electric else KEY_G,"fuel"): return
		var price:int=farm.travel.quote(electric)
		var money:int=farm.coins
		tap(KEY_2 if electric else KEY_1)
		check(farm.coins==money-price and farm.travel.quote(electric)==0,"exact refill price "+str(price))
		outside("paid at fuel station")
	if not panel(KEY_G,"fuel"): return
	var old:=farm.snapshot() as Dictionary
	tap(KEY_1)
	tap(KEY_2)
	check(ride.visible and farm.snapshot()==old,"no second payment for full tanks")
	tap(KEY_ESCAPE)
	farm.travel.fuel=0
	farm.coins=0
	if not panel(KEY_G,"fuel"): return
	tap(KEY_1)
	check(ride.visible and farm.coins==0 and farm.travel.fuel==0,"insufficient funds at station")
	tap(KEY_ESCAPE)
	farm.coins=1000
	# A stationary village oil truck can refuel, but never charge a battery.
	var truck=area.traffic.vehicles.filter(func(v):return v.kind=="oil")
	check(truck.size()>0,"morning oil truck")
	if not truck.is_empty():
		var tanker:Dictionary=truck.front()
		tanker.action="난방유 배달"
		area.avatar=tanker.pos
		if not panel(KEY_L,"oil"): return
		check(ride._count()==1,"oil service has no electric charger")
		tap(KEY_1)
		check(farm.travel.fuel==Fleet.CAP,"oil truck tops up fuel")
		tanker.action=""
	area.traffic.reset(farm)

func trip(i:int,skip:bool)->void:
	var at:Vector2=ride._dist(i)
	var quote:Array=ride.ticket(i)
	var before:int=farm.coins
	var time:int=farm.minute_of_day
	var support:int=farm.travel.help_day
	check(quote[2]=="","destination open "+str(at))
	tap(KEY_1+i)
	check(ride.page=="trip" and ride.visible and area.suspended,"fare confirmation")
	if ride.page!="trip":
		if ride.visible: tap(KEY_ESCAPE)
		return
	check(ride.route.size()>=2 and area.avatar==at and not area.blocked(at),"route and arrival "+str(at))
	check(farm.coins==before-quote[0] and farm.minute_of_day==(time+quote[1])%1440,"fare and exact travel duration")
	check(farm.travel.help_day==(farm.day if quote[3] else support),"taxi support day")
	check(ride.kind=="walk" and not farm.rider.mounted,"dismount when boarding")
	var once:Dictionary=farm.snapshot()
	tap(KEY_1)
	if skip: tap(KEY_SPACE)
	ride._process(0.1 if skip else 3.7)
	outside("finish ride without getting stuck")
	check(farm.snapshot()==once,"trip charged once including animation skip")

func tickets()->void:
	farm.minute_of_day=750
	farm.day=1
	farm.coins=1000
	visit(District.STOPS[0])
	for j in District.STOPS.size():
		var p:Vector2=District.STOPS[j]
		check(Transport.nearest(p)==j and Transport.stop(p) and not area.blocked(p),"stop "+str(j))
		for k in District.STOPS.size():
			if j==k: continue
			var path:=Map.path(p,District.STOPS[k])
			check(path.size()>=2 and path[0].distance_to(p)<70 and path[-1].distance_to(District.STOPS[k])<70,"connected transit %d-%d"%[j,k])
	for p in Transport.TAXI_POINTS: check(not area.blocked(p),"taxi point "+str(p))
	if not panel(KEY_E,"bus"): return
	var old:Dictionary=farm.snapshot()
	tap(KEY_1)
	check(ride.page=="bus" and ride.note!="" and farm.snapshot()==old,"cannot buy ticket to same stop")
	check(ride.ticket(4)[0]==15 and not ride.ticket(4)[3],"regular bus fare")
	trip(4,true)
	farm.day=5
	if not panel(KEY_P,"ride"): return
	tap(KEY_7)
	check(ride.page=="bus" and ride.ticket(1)[0]==0 and ride.ticket(2)[0]==15,"market day free trip to market only")
	farm.coins=0
	trip(1,false)
	if not panel(KEY_E,"bus"): return
	tap(KEY_5)
	check(ride.page=="bus" and ride.note.contains("잔액") and farm.coins==0,"bus rejects insufficient funds")
	tap(KEY_ESCAPE)
	farm.coins=750
	farm.minute_of_day=1260
	if not panel(KEY_E,"bus"): return
	check(ride.ticket(0)[2]=="운행 종료","bus closes at 21:00")
	tap(KEY_ESCAPE)
	visit(Vector2(143,165))
	if not panel(KEY_P,"ride"): return
	tap(KEY_7)
	outside("bus search starts guidance away from stop")
	check(area.guide.goal.contains("정류장"),"walk to a nearby bus stop")
	area.guide.reset()
	if not panel(KEY_P,"ride"): return
	tap(KEY_6)
	check(ride.page=="taxi","taxi available at night")
	if ride.page!="taxi": return
	var full:=40+ceili(area.avatar.distance_to(Transport.TAXI_POINTS[0])/93.0)
	check(ride.ticket(5)[0]==ceili(full*0.5) and ride.ticket(5)[3],"first taxi half price")
	trip(5,true)
	if not panel(KEY_P,"ride"): return
	tap(KEY_6)
	check(not ride.ticket(7)[3] and ride.ticket(7)[0]==40+ceili(area.avatar.distance_to(District.GAS)/93.0),"later taxi full price")
	trip(7,false)
	farm.minute_of_day=118
	if not panel(KEY_P,"ride"): return
	tap(KEY_6)
	var before:Dictionary=farm.snapshot()
	tap(KEY_1)
	check(ride.note.contains("취침") and farm.snapshot()==before,"cannot ride into forced sleep")
	tap(KEY_ESCAPE)
	farm.sleep_until_morning()
	if not panel(KEY_P,"ride"): return
	tap(KEY_6)
	check(ride.ticket(0)[3],"new day renews taxi discount")
	tap(KEY_ESCAPE)

func parcels()->void:
	farm.coins=1500
	farm.minute_of_day=900
	for i in 3:
		var goods:Array=Fleet.GOODS[i]
		var count:int=farm.item_count(goods[0])
		var money:int=farm.coins
		visit(area.traffic.MART if i!=1 else area.traffic.COOP)
		if not panel(KEY_L,"order"): return
		tap(KEY_1+i)
		outside("prepaid goods order")
		check(farm.travel.delivery==i and farm.coins==money-goods[3] and farm.item_count(goods[0])==count,"deduct before delivery "+goods[0])
		if not panel(KEY_L,"order"): return
		tap(KEY_1)
		check(ride.visible and farm.travel.delivery==i and farm.coins==money-goods[3],"no duplicate parcel")
		tap(KEY_ESCAPE)
		if i==1:
			farm.travel.fuel=99
			farm.travel.charge=30
			farm.sleep_until_morning()
			check(farm.travel.charge==Fleet.BATTERY and farm.travel.fuel==99,"only battery charges while sleeping")
		else:
			tap(KEY_ESCAPE)
			check(not area.visible and game.message.contains(goods[1]),"return to farm with "+goods[1])
		check(farm.item_count(goods[0])==count+goods[2] and farm.travel.delivery==-1,"receive full quantity "+goods[1])
		check(farm.travel.receive(farm)=="" and farm.item_count(goods[0])==count+goods[2],"no duplicate collection")
	visit(area.traffic.COOP)
	farm.minute_of_day=1280
	area.traffic.reset(farm)
	tap(KEY_L)
	outside("no counter delivery after hours")
	var none:=farm.snapshot() as Dictionary
	farm.coins=0
	farm.travel.order(farm,0)
	check(farm.travel.delivery==-1 and farm.coins==0,"insufficient order money")
	farm.coins=none.coins
	farm.minute_of_day=650
	var n:int=farm.MAX_ITEM_COUNT-farm.item_count("rice_ball")
	check(farm.add_item("rice_ball",n),"fill inventory stack")
	farm.travel.order(farm,0)
	var money:int=farm.coins
	farm.travel.receive(farm)
	check(farm.travel.delivery==0 and farm.coins==money and farm.item_count("rice_ball")==farm.MAX_ITEM_COUNT,"full bag keeps prepaid parcel")
	farm.remove_item("rice_ball",2)
	farm.sleep_until_morning()
	check(farm.travel.delivery==-1 and farm.coins==money and farm.item_count("rice_ball")==farm.MAX_ITEM_COUNT,"retry when room available")
	tap(KEY_ESCAPE)

func saves()->void:
	var save:=Farm.new()
	var legacy:=save.snapshot()
	check(not legacy.has("travel"),"untouched previous save shape")
	save.travel.charge=56
	save.travel.fuel=34
	save.travel.help_day=save.day
	save.travel.sport_day=save.day
	save.travel.leisure_day=save.day
	save.travel.order(save,2)
	var packed:=save.snapshot()
	var other:=Farm.new()
	var path:="user://travel_qa_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	var pos:=Vector2(494.25,358.5)
	check(Store.save_game(save,pos,path)=="","save prepaid parcel")
	var result:=Store.load_game(other,path)
	check(result.ok and other.snapshot()==packed and other.travel.delivery==2,"travel and parcel JSON roundtrip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	for field in ["fuel","charge","delivery","leisure","sport","help"]:
		var upper:int={"fuel":Fleet.CAP,"charge":Fleet.BATTERY,"delivery":Fleet.GOODS.size()-1}.get(field,save.day)
		for bad in [upper+1,-2,0.5,"0",NAN,INF,null]:
			var edited:=packed.duplicate(true)
			edited.travel[field]=bad
			check(not other.restore(edited) and other.snapshot()==packed,"atomic rejection "+field+" "+str(bad))
	var older:=packed.duplicate(true)
	older.schema_version-=1
	older.erase("crop_care")
	check(not other.restore(older) and other.snapshot()==packed,"old schema rejects a forged travel extension")
	check(other.restore(legacy) and other.travel.empty() and other.snapshot()==legacy,"old save without travel receives defaults")
	legacy.schema_version-=1
	legacy.erase("crop_care")
	check(other.restore(legacy) and other.travel.empty(),"earlier schema migrates without travel")
	var forced:=Farm.new()
	forced.travel.charge=130
	forced.travel.order(forced,0)
	var old_count:=forced.item_count("rice_ball")
	forced.minute_of_day=119
	forced.tick(1.0/forced.GAME_MINUTES_PER_SECOND)
	check(forced.day==2 and forced.minute_of_day==360 and forced.travel.charge==Fleet.BATTERY and forced.item_count("rice_ball")==old_count+2 and forced.travel.delivery==-1,"02:00 delivery on forced sleep")

func run()->void:
	saves()
	game=Main.instantiate()
	game.options_path="user://qa_transport.cfg"
	root.add_child(game)
	game.title_screen.hide()
	game.unfocused=false
	area=game.regions
	farm=game.state
	ride=area.transport
	farm.minute_of_day=600
	motion_and_refill()
	tickets()
	parcels()
	if area.visible: area.close_region()
	game.queue_free()
	await process_frame
	Art.clear_cache()
	print("TRANSPORT ",checks," checks, ",failures," failures")
	quit(int(failures>0))
