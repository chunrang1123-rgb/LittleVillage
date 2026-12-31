extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Civic=preload("res://scripts/civic_service.gd")
var failures:=0
var checks:=0

func check(ok:bool,note:String)->void:
	checks+=1
	if ok: return
	failures+=1
	if failures<12: printerr("FAIL ",note)

func _initialize()->void:
	hours_and_mail()
	seasonal_goods()
	patrol()
	clinic()
	ledger()
	integration()
	print("CIVIC SERVICE: %d checks, %d failures" % [checks,failures])
	quit(int(failures>0))

func hours_and_mail()->void:
	var farm:=Farm.new()
	var service:=Civic.new()
	var original:=farm.snapshot()
	var bag:=farm.item_count("rice_ball")
	for i in range(3):
		check(not service.status(farm,i).enabled,"morning closure")
		service.use(farm,i)
	check(service.empty() and farm.snapshot()==original,"closure atomic")
	service.receive_mail(farm)
	check(farm.item_count("rice_ball")==bag+1,"early delivery from a carrier")
	farm.minute_of_day=540
	check(service.status(farm,0).enabled and service.status(farm,2).enabled,"opening minute")
	check(not service.status(farm,1).enabled,"carrier claim closes desk duplicate")
	service.use(farm,1)
	service.receive_mail(farm)
	check(farm.item_count("rice_ball")==bag+1,"no duplication")
	farm.minute_of_day=960
	check(not service.status(farm,2).enabled and service.status(farm,0).enabled,"farm store close")
	farm.minute_of_day=1080
	check(not service.status(farm,0).enabled,"town hall close")
	farm.minute_of_day=1079
	farm.day=7
	check(not service.status(farm,1).enabled,"previous week's last day")
	farm.day=8
	check(service.status(farm,1).enabled,"new weekly parcel")
	service.use(farm,1)
	service.receive_mail(farm)
	check(farm.item_count("rice_ball")==bag+2,"desk claim closes carrier duplicate")
	for i in [-1,6]:
		check(not service.status(farm,i).enabled and not service.use(farm,i).is_empty(),"invalid index")

func seasonal_goods()->void:
	var farm:=Farm.new()
	var service:=Civic.new()
	farm.minute_of_day=540
	farm.coins=2000
	for season in 4:
		farm.day=season*28+1
		var seed:String=["potato_seed","corn_seed","buckwheat_seed","frostleaf_seed"][season]
		var saplings:=farm.item_count("sapling")
		var cash:=farm.coins
		service.use(farm,0)
		service.use(farm,0)
		check(farm.item_count("sapling")==saplings+1,"one new sapling")
		service.use(farm,2)
		service.use(farm,2)
		check(farm.coins==cash-(160 if season==0 else 232) and farm.item_count(seed)==2,"one discounted pair per day")
		farm.day+=27
		check(not service.status(farm,0).enabled and service.status(farm,2).enabled,"calendar-based refill")
	var full:=Farm.new()
	var fresh:=Civic.new()
	full.minute_of_day=541
	for id in ["rice_ball","sapling","potato_seed"]:
		full.add_item(id,full.MAX_ITEM_COUNT-full.item_count(id))
	var original:=full.snapshot()
	for i in range(3): fresh.use(full,i)
	check(full.snapshot()==original and fresh.empty(),"full bag atomic")
	full.remove_item("potato_seed",2)
	full.coins=159
	fresh.use(full,2)
	check(fresh.empty() and full.coins==159 and not fresh.status(full,2).enabled,"insufficient funds")
	full.coins=160
	fresh.use(full,2)
	check(full.coins==0 and full.item_count("potato_seed")==full.MAX_ITEM_COUNT,"exact payment")

func patrol()->void:
	var farm:=Farm.new()
	var service:=Civic.new()
	farm.minute_of_day=15
	farm.vitals.stamina=3
	for i in [3,4]: service.use(farm,i)
	check(service.empty() and farm.career.total()==0,"no energy no work")
	farm.vitals.stamina=100
	for i in [3,4]:
		service.use(farm,i)
		service.use(farm,i)
		check(not service.status(farm,i).enabled,"one visit per day")
	check(farm.vitals.stamina==92 and farm.career.xp("forest")==1 and farm.career.xp("hunt")==1,"midnight practice")
	farm.day+=1
	farm.train_class("forest",2)
	service.use(farm,3)
	check(farm.vitals.stamina==92 and farm.career.xp("forest")==3,"shared practice limit")
	for day in range(3,104):
		farm.day=day
		farm.train_class("hunt",2)
	check(not service.status(farm,4).enabled and farm.career.xp("hunt")==200,"mastery limit")

func clinic()->void:
	var farm:=Farm.new()
	var service:=Civic.new()
	farm.minute_of_day=90
	var cash:=farm.coins
	service.use(farm,5)
	check(farm.coins==cash and service.empty(),"no charge for healthy visitor")
	farm.vitals.damage(4)
	farm.vitals.spend(8,8)
	service.use(farm,5)
	check(farm.vitals.snapshot()=={"stamina":92,"health":30,"mana":32} and farm.coins==cash-12,"emergency at night")
	farm.coins=1
	farm.vitals.damage(30)
	service.use(farm,5)
	check(farm.vitals.health==30 and farm.coins==1,"indigent rescue")
	farm.vitals.damage(1)
	service.use(farm,5)
	check(farm.vitals.health==29 and farm.coins==1,"no repeat aid")
	farm.coins=3
	service.use(farm,5)
	check(farm.vitals.health==30 and farm.coins==0,"paid care after rescue")
	farm.vitals.stamina=3
	farm.day+=1
	service.new_day(farm)
	check(service.sick and farm.vitals.stamina==82 and service.status(farm,5).enabled,"overwork")
	check(service.status(farm,5).line1=="몸살 치료 · 기력 +18","illness-only preview")
	farm.vitals.stamina=97
	check(service.status(farm,5).line1=="몸살 치료 · 기력 +3","only show actual recovery")
	farm.vitals.stamina=82
	service.use(farm,5)
	check(not service.sick and farm.vitals.stamina==100 and farm.coins==0,"new day free clinic")
	farm.vitals.stamina=0
	farm.day+=1
	service.new_day(farm)
	farm.vitals.spend(20,6)
	farm.vitals.damage(2)
	farm.coins=100
	check(service.status(farm,5).line1=="몸살 치료 · 체력 +2 · 기력 +18","combined preview")
	service.use(farm,5)
	check(not service.sick and farm.coins==76 and farm.vitals.snapshot()=={"stamina":80,"health":30,"mana":34},"care restores illness penalty only")
	farm.vitals.stamina=0
	for step in 2:
		farm.day+=1
		service.new_day(farm)
	check(not service.sick and farm.vitals.stamina==100,"ordinary rest recovers")
	farm.vitals.apply_level(61)
	farm.vitals.damage(30)
	service.use(farm,5)
	check(farm.vitals.health==150 and farm.coins==76,"dynamic max and charity")
	farm.coins=80
	farm.vitals.damage(149)
	service.use(farm,5)
	check(farm.vitals.health==150 and farm.coins==0,"fee ceiling")

func ledger()->void:
	var farm:=Farm.new()
	var service:=Civic.new()
	farm.minute_of_day=700
	for i in range(5): service.use(farm,i)
	farm.day+=1
	farm.vitals.stamina=1
	service.new_day(farm)
	var raw:Dictionary=JSON.parse_string(JSON.stringify(service.snapshot()))
	var copy:=Civic.new()
	check(copy.restore(raw,farm.day) and service.snapshot()==copy.snapshot(),"claims and illness survive json")
	check(not copy.status(farm,1).enabled and copy.sick,"state after load")
	var before:=copy.snapshot()
	for value in [-1,0.5,INF,NAN,"1",false,{},3,null]:
		raw.last[5]=value
		check(not copy.restore(raw,farm.day) and copy.snapshot()==before,"reject bad day atomically")
	for bad in [{},[],null,{"sick":1,"last":[0,0,0,0,0,0]},{"sick":false,"last":[]}]:
		check(not copy.restore(bad,farm.day) and copy.snapshot()==before,"reject malformed record")
	for i in 6:
		var row:=copy.status(farm,i)
		for field in ["line1","line2","action","hours","title"]:
			check(row[field].length()<=27 and not row[field].is_empty(),"panel width")
	check(copy.snapshot()==before,"panel read only")

func integration()->void:
	var f:=Farm.new()
	var original:=f.snapshot()
	check(not original.has("civic"),"no change to untouched saves")
	f.minute_of_day=700
	for i in range(5):
		f.civic.use(f,i)
		check(not f.civic.status(f,i).enabled,"farm integration")
	f.vitals.stamina=0
	check("몸살" in f.sleep_until_morning() and f.day==2 and f.civic.sick and f.vitals.stamina==82,"sleep hook")
	var copy:=Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and copy.snapshot()==f.snapshot(),"illness and visits survive game save")
	check(not copy.civic.status(copy,1).enabled and copy.civic.status(copy,5).enabled,"loaded care and delivery")
	var before:=copy.snapshot()
	var invalid:=copy.snapshot()
	invalid.civic.last[4]=3
	check(not copy.restore(invalid) and copy.snapshot()==before,"reject future visit without partial write")
	copy.civic.use(copy,5)
	check(not copy.civic.sick and copy.vitals.stamina==100 and copy.coins==f.coins-18,"treat on loaded save")
	check(copy.restore(original) and copy.civic.empty() and copy.snapshot()==original,"untouched save resets state")
	copy.vitals.stamina=3
	copy.tick(1200.0)
	check(copy.civic.sick and copy.vitals.stamina==82 and copy.minute_of_day==360,"forced sleep hook")
	copy.tick(1200.0*145)
	check(not copy.civic.sick and copy.vitals.stamina==100 and copy.day==147,"long absence recovery")
	copy.mine.begin(copy)
	copy.mine.hp=17
	copy.mine.end()
	copy.civic.use(copy,5)
	check(copy.mine.hp==copy.vitals.max_health,"mine uses the treated health pool")
