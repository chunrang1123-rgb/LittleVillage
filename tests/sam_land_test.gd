extends SceneTree
## Geometry, seasonal boundaries and many harvests. Save/reload through the
## parent farm as well as the new module to check whole-save atomicity.
const Game = preload("res://scripts/game_state.gd")
const Store = preload("res://scripts/save_store.gd")
const Map = preload("res://scripts/region_map.gd")
const Land = preload("res://scripts/sam_land.gd")
const A := Vector2(361,247)
const B := Vector2(422,246)
const C := Vector2(670,210)
const D := Vector2(1330,360)
const O := Vector2.ZERO
var checks := 0
var failures := 0

func check(ok:bool,why:String) -> void:
	checks += 1
	if not ok:
		failures += 1
		if failures <= 12:printerr("FAIL ",why)

func farm():
	var f=Game.new()
	f.start_farm()
	f.companion.adopt("cat")
	f.coins=500000
	return f

func save_test(f,label:String) -> void:
	var old:Dictionary = f.snapshot()
	var copy=Game.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(old))),label+" load")
	check(copy.heirloom.snapshot()==f.heirloom.snapshot(),label+" round trip")

func rejected(f,payload:Dictionary,why:String) -> void:
	var old:Dictionary = f.snapshot()
	var before:Dictionary=f.heirloom.land.snapshot()
	check(not f.heirloom.land.restore(payload,f.day) and f.heirloom.land.snapshot()==before,why+" land")
	var data:Dictionary=old.duplicate(true)
	data.heirloom.land=payload
	check(not f.restore(data) and f.snapshot()==old,why+" farm")

func _geometry() -> void:
	var land=Land.new()
	var map=Map.new()
	root.add_child(map)
	map.listen(false)
	for zone in ["backmountain","range"]:
		map.id=zone
		check(Map.BLOCKERS[zone]==land.MOUNTAIN_BLOCKERS[zone],zone+" same obstacles")
		check(Map.PATHS[zone]==land.MOUNTAIN_PATHS[zone],zone+" same entry paths")
		check(Map.District.limits(zone)==land.MOUNTAIN_LIMITS[zone],zone+" same walk area")
		var bins:=[0,0,0,0]
		for x in range(40,int(Map.District.limits(zone).end.x),20):
			for y in range(70,int(Map.District.limits(zone).end.y),20):
				var p := Vector2(x,y)
				if not land.clearance(zone,p).is_empty():continue
				check(not map.blocked(p),zone+" passable "+str(p))
				bins[land.premium(zone,p)/5]+=1
		check(bins.min()>0,zone+" all habitat levels")
		for p in [A,B]:
			check(land.clearance(zone,p).is_empty() and land.premium(zone,p)==0,zone+" entry planting")
		for p in [O,Vector2(320,272),Vector2(97,100),Vector2(140,240),Vector2(NAN,500),Vector2(0,INF),Vector2(4500,100)]:
			check(not land.clearance(zone,p).is_empty(),zone+" forbidden "+str(p))
		for stop in Land.Trail.STOPS[zone]:
			check(not land.clearance(zone,stop[0]).is_empty(),zone+" resource protected")
		for bridge in ([226,421] if zone=="backmountain" else [336,630]):
			var p:=Vector2(Land.Trail._stream(bridge,zone=="backmountain"),bridge)
			check(not land.clearance(zone,p).is_empty(),zone+" no planting on bridge")
	map.free()

func _plain() -> void:
	var f=farm()
	var h=f.heirloom
	var land=h.land
	check(land.capacity==1 and land.available()==1 and land.snapshot().is_empty(),"starter")
	var old:Dictionary=f.snapshot()
	for n in [-1,0,1001,1000000000]:
		land.expand(f,n)
		land.cover(f,n)
		land.sow(f,"farm",O,n)
	land.sow(f,"farm",O,2)
	land.sow(f,"village",A,1)
	land.sow(f,"backmountain",A,1)
	check(old==f.snapshot(),"invalid opening orders")
	land.expand(f,99)
	check(land.capacity==100 and f.coins==321800,"clear 10,000 pyeong")
	land.sow(f,"farm",O,100)
	check(land.available()==0 and land.fields.size()==1 and land.fields[0].units==100,"first spring 10,000")
	check(f.coins==290800 and f.vitals.stamina==45,"bulk price and effort")
	land.expand(f,1)
	check(land.capacity==101 and land.available()==1,"beyond 10,000")
	land.sow(f,"farm",O,1)
	f.day=29
	f.vitals.refill()
	land.tend(f,0,"farm",O)
	check(land.fields[0].care==1 and land.fields[1].care==0,"independent care")
	old=f.snapshot()
	land.tend(f,0,"farm",O)
	land.tend(f,1,"range",A)
	land.collect(f,0,"farm",O,1)
	check(old==f.snapshot(),"repeat care and early collection")
	save_test(f,"bulk beds")
	f.day=448
	check(land.quote(f,0,100)==0,"day before four years")
	f.day=449
	check(land.quote(f,0,100)==492000,"four years and care")
	land.collect(f,0,"farm",O,30)
	check(land.available()==30 and land.fields[0].units==70 and land.fields[0].care==1,"partial harvest")
	check(h.values[0]==147600 and h.pantry[0]==30,"partial pantry")
	land.sow(f,"farm",O,30)
	check(land.fields.size()==3 and land.fields[2].start==449 and land.fields[0].start==1,"staggered same plot")
	save_test(f,"first harvest")
	f.day=673
	f.vitals.refill()
	check(land.quote(f,0,70)==70*9943 and land.quote(f,1,1)==9700,"year six")
	old=f.snapshot()
	land.collect(f,0,"range",A,70)
	land.collect(f,0,"farm",O,71)
	land.collect(f,0,"farm",O,0)
	land.collect(f,2,"farm",O,30)
	check(f.snapshot()==old,"reject wrong crop, wrong map, wrong count")
	land.collect(f,0,"farm",O,70)
	check(h.pantry[0]==100 and land.available()==70 and land.fields[0].units==1,"release acreage")
	save_test(f,"two ages one stock")
	var before:int=f.coins
	h.ship(f,0)
	check(f.coins==before+147600+70*9943,"sale price survives mixed harvest")

func _green() -> void:
	var f=farm()
	var land=f.heirloom.land
	land.expand(f,9)
	f.day=85
	var initial:int=f.coins
	land.cover(f,2)
	land.cover(f,1)
	check(f.coins==initial-120 and land.cover_days(f)==28 and land.plantable(f)==7,"winter rye")
	f.day=86
	land.cover(f,4)
	save_test(f,"waiting rye")
	check(land.prepared(f)==0 and land.cover_units==7 and land.plantable(f)==3,"staggered rye")
	f.day=112
	check(land.prepared(f)==0 and land.cover_days(f)==1,"not early")
	f.day=113
	check(land.prepared(f)==3 and land.plantable(f)==6 and land.cover_days(f)==1,"one batch ready")
	var old:Dictionary=f.snapshot()
	land.sow(f,"farm",O,7)
	land.cover(f,4)
	check(old==f.snapshot(),"cover cannot double book")
	land.sow(f,"farm",O,2)
	check(land.cover_units==5 and land.prepared(f)==1 and land.fields[0].care==1,"cover used once")
	land.sow(f,"farm",O,4)
	check(land.fields[1].green and land.fields[1].units==1 and land.fields[2].units==3 and land.fields[2].care==0,"split green and ordinary")
	save_test(f,"partial rye")
	f.day=114
	land.sow(f,"farm",O,4)
	check(land.available()==0 and land.cover_units==0,"consume cover once")
	save_test(f,"all rye consumed")
	var d:Dictionary=land.snapshot()
	d.fields[2].green=true
	rejected(f,d,"reject nonexistent treatment")
	d=land.snapshot()
	d.covers=[{"start":85,"units":1}]
	rejected(f,d,"no excess reservation")
	d=land.snapshot()
	d.covers=[{"start":115,"units":1}]
	rejected(f,d,"no future cover")

func _mountain() -> void:
	var f=farm()
	var h=f.heirloom
	var land=h.land
	f.day=57
	var old:Dictionary=f.snapshot()
	land.sow(f,"farm",A,1)
	land.sow(f,"backmountain",A,11)
	land.sow(f,"backmountain",Vector2(320,272),2)
	land.sow(f,"range",Vector2(1518,336),1)
	land.sow(f,"range",Vector2(NAN,0),1)
	check(old==f.snapshot(),"no farm, invalid terrain or quantity")
	land.sow(f,"backmountain",A+Vector2(.2,.1),1)
	check(land.fields[0].x==361 and land.fields[0].y==247 and f.coins==499420,"record exact position")
	old=f.snapshot()
	land.sow(f,"backmountain",A+Vector2(58,0),1)
	check(old==f.snapshot(),"overlap")
	land.sow(f,"backmountain",B,1)
	land.sow(f,"backmountain",C,10)
	land.sow(f,"range",A,1)
	land.sow(f,"range",D,1)
	check(land.fields.size()==5 and land.available()==1,"same coordinate other map")
	check(land.near(0,"backmountain",A+Vector2(50,0)) and not land.near(0,"backmountain",A+Vector2(51,0)),"reach")
	check(not land.near(0,"farm",A) and not land.near(0,"range",A),"physical visit")
	check(land.premium("backmountain",C)==15 and land.premium("range",D)==15,"premium spots")
	save_test(f,"forest sites")
	for j in range(1,14):
		f.day=57+28*j
		f.vitals.refill()
		land.tend(f,2,"range",C)
		land.tend(f,2,"backmountain",A)
		land.tend(f,2,"farm",C)
		check(land.fields[2].care==mini(j-1,12),"no remote care")
		land.tend(f,2,"backmountain",C)
		check(land.fields[2].care==mini(j,12),"care cap")
	f.day=840
	check(land.quote(f,0,1)==0,"one day short seven years")
	f.day=841
	check(land.quote(f,0,1)==10700 and land.quote(f,2,1)==15515,"first eligible age")
	for j in range(841,1190):
		f.day=j
		var q:int=land.quote(f,2,1)
		check(q>=15515 and q<=38280 and land.quote(f,2,10)==10*q,"linear yield "+str(j))
	f.day=1177
	check(land.quote(f,2,10)==382800,"ten year premium")
	f.vitals.refill()
	old=f.snapshot()
	land.collect(f,2,"farm",C,10)
	land.collect(f,2,"range",C,10)
	land.collect(f,2,"backmountain",A,10)
	check(old==f.snapshot(),"no remote harvest")
	land.collect(f,2,"backmountain",C,2)
	check(land.fields[2].units==8 and h.pantry[1]==2 and h.values[1]==76560,"staggered forest harvest")
	save_test(f,"partial ripe forest")
	var d:Dictionary
	for row in [["x",0],["y",-4],["x",NAN],["x",1.4],["x",829],["zone","village"],["units",11],["start",12],["care",13],["last",1178],["green",true]]:
		d=land.snapshot()
		d.fields[0][row[0]]=row[1]
		rejected(f,d,"bad "+str(row))
	d=land.snapshot()
	d.fields.append(d.fields[2].duplicate())
	rejected(f,d,"duplicate site")
	land.collect(f,2,"backmountain",C,8)
	check(h.pantry[1]==10 and h.values[1]==382800 and land.clearance("backmountain",C).is_empty(),"site reusable")
	land.sow(f,"backmountain",C,1)
	check(land.fields[-1].start==1177 and land.fields[-1].care==0,"new planting new age")
	save_test(f,"second cycle")

func _failure() -> void:
	var f=farm()
	var h=f.heirloom
	var land=h.land
	f.coins=10
	var old:Dictionary=f.snapshot()
	land.expand(f,1)
	land.cover(f,1)
	land.sow(f,"farm",O,1)
	check(f.snapshot()==old,"no funds")
	f.coins=4000
	f.vitals.stamina=0
	old=f.snapshot()
	land.sow(f,"farm",O,1)
	check(f.snapshot()==old,"no energy")
	f.vitals.refill()
	land.sow(f,"farm",O,1)
	f.day=673
	f.vitals.stamina=0
	old=f.snapshot()
	land.tend(f,0,"farm",O)
	land.collect(f,0,"farm",O,1)
	check(f.snapshot()==old,"no energy to harvest")
	f.vitals.refill()
	h.values[0]=f.MAX_COINS
	old=f.snapshot()
	land.collect(f,0,"farm",O,1)
	check(f.snapshot()==old,"full pantry prevents removal")

func _migrate() -> void:
	var f=farm()
	f.day=113
	var data:Dictionary=f.snapshot()
	var z:=[0,0,0,0,0,0]
	data.heirloom={"split":0,"brine":0,"batches":[[1,57,0,0,0,0],[57,85,0,0,0,0],[2,1,0,0,0,0],z,z,z,z]}
	check(f.restore(JSON.parse_string(JSON.stringify(data))),"load old game")
	var land=f.heirloom.land
	check(land.capacity==1 and land.available()==0 and land.fields.size()==2,"two migrated crops")
	check(land.fields[0].care==2 and land.fields[1].start==57 and land.near(1,"backmountain",Vector2(320,272)),"reach old planting")
	save_test(f,"migrated crops")

func _journey() -> void:
	var f=farm()
	var initial:int=f.coins
	var slot := "user://test_sam_%d_%d.json" % [OS.get_process_id(),Time.get_ticks_usec()]
	for day in range(1,1178):
		if day > 1:f.sleep_until_morning()
		check(f.day==day,"day transition")
		var h=f.heirloom
		var land=h.land
		match day:
			1:
				land.expand(f,99)
				land.sow(f,"farm",O,100)
			57:land.sow(f,"backmountain",C,4)
			449:
				land.collect(f,0,"farm",O,40)
				h.ship(f,0)
				check(land.available()==40 and h.count[0]==40,"first sale")
			533:land.cover(f,40)
			561:
				land.sow(f,"farm",O,40)
				check(land.fields.size()==3 and land.fields[2].green,"spring planting")
			673:
				land.collect(f,0,"farm",O,60)
				h.ship(f,0)
				check(h.count[0]==100 and land.available()==60,"late sale")
			1009:
				land.collect(f,1,"farm",O,40)
				h.ship(f,0)
				check(h.count[0]==140 and land.available()==100,"second harvest")
			1177:
				land.collect(f,0,"backmountain",C,4)
				check(h.values[1]==4*30360 and land.fields.is_empty(),"tenth anniversary")
				h.ship(f,1)
		if day in [57,449,533,561,673,1009,1177]:
			var copy=Game.new()
			check(Store.save_game(f,Vector2(372,264),slot).is_empty(),"disk write "+str(day))
			check(Store.load_game(copy,slot).ok and h.snapshot()==copy.heirloom.snapshot(),"disk reload "+str(day))
			f=copy
	var investment := 99*1800+140*310+40*40+4*580
	var proceeds := 40*4800+60*9700+40*4920+4*30360
	check(f.coins+f.bills.total_paid==initial-investment+proceeds and f.bills.arrears==0,"sale and household ledgers")
	for suffix in ["",".bak",".tmp",".rollback"]:
		if FileAccess.file_exists(slot+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))

func _scale() -> void:
	var f=farm()
	f.coins=3000000
	var land=f.heirloom.land
	land.expand(f,Land.MAX_UNITS-1)
	for j in Land.MAX_UNITS:
		if j%20==0:f.vitals.refill()
		land.sow(f,"farm",O,1)
	check(land.fields.size()==Land.MAX_UNITS and land.available()==0,"one thousand small plots")
	var old:Dictionary=land.snapshot()
	land.expand(f,1)
	check(old==land.snapshot(),"capacity bound")
	check(JSON.stringify(f.snapshot()).to_utf8_buffer().size()<Store.MAX_BYTES,"save size")
	save_test(f,"large fragmented holding")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	_geometry()
	_plain()
	_green()
	_mountain()
	_failure()
	_migrate()
	_journey()
	_scale()
	await process_frame
	Map.Art.clear_cache()
	print("SAM LAND ",checks," checks, ",failures," failures")
	quit(int(failures>0))
