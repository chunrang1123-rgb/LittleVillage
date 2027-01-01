extends SceneTree
## Gross receipts below use the actual variable wholesale catalog on the
## harvest day. The full run advances 1,344 days without skipping calendar
## gates or supplying cash. The fixtures at the end isolate edge cases.
const Farm=preload("res://scripts/game_state.gd")
const Business=preload("res://scripts/crop_enterprise.gd")
var errors:=0
var checks:=0
var versions:={}
func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		if errors<15:printerr("FAIL ",what)
		errors+=1

func _initialize()->void:
	var begin:=Time.get_ticks_msec()
	print("ENTERPRISE: year | stage | harvests | wages | growing costs | sales | investments | end cash | work minutes")
	# Repeat the same farm price seed across changing careers.
	seed(24)
	active(24,false)
	for scenario in [24,307,2011,7451,10119]:
		seed(scenario)
		active(scenario)
	seed(20270102)
	edge_cases()
	print("CROP ENTERPRISE: %d checks, %d failures in %dms"%[checks,errors,Time.get_ticks_msec()-begin])
	quit(int(errors>0))

func fresh()->Farm:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	return f

func reload_save(f:Farm)->Farm:
	var g:=Farm.new()
	var data=JSON.parse_string(JSON.stringify(f.snapshot()))
	check(g.restore(data),"read full farm save on day %d"%f.day)
	check(g.enterprise.snapshot()==f.enterprise.snapshot() and g.coins==f.coins,"enterprise roundtrip day %d"%f.day)
	return g

func active(scenario:int,specialist:=true)->void:
	var f:=fresh()
	var built_days:=[]
	var attempted:=0
	var no_crop:=0
	for year in range(1,13):
		var minutes:=0
		var wages:=0
		var receipts:=0
		var outlay:=0
		var capital:=0
		var cuts:=f.enterprise.cycles
		var opening:=f.coins
		for d in 112:
			if f.day==1:
				f.fields.fill(f)
				f.perform_action(0)
				f.perform_action(0)
			if f.day==4:f.perform_action(0)
			if specialist and f.day==113:check(f.pathways.choose(f,"farm"),"year two profession")
			# Two early jobs on five days a week. Two days a week in the
			# next two years keep a seed reserve. After that, only crops.
			if (year==1 and d%7<5) or (year in [2,3] and d%7<2):
				var before:=f.coins
				f.coop.act(f,0)
				f.coop.act(f,1)
				wages+=f.coins-before
			var business:=f.enterprise
			if business.ready(f):
				var before:=f.coins
				var quote:=business.info(f)
				var note:=business.act(f,"",true)
				check(f.coins-before==quote.sale and note.contains("납품"),"paid posted crop price")
				receipts+=f.coins-before
			if business.empty() or business.crop=="":
				var plan:=business.info(f)
				if plan.upgrade_reason=="" and f.coins>=plan.next_price+Business.SIZE[business.tier+1]*400:
					var before:=f.coins
					business.upgrade(f)
					check(before-f.coins==plan.next_price,"exact construction price")
					capital+=before-f.coins
					built_days.append(f.day)
					versions[business.tier]=f.snapshot()
				if year==1 and f.coins>=Business.PRICE[1]:
					attempted+=1
					var before:=f.coins
					business.upgrade(f)
					check(business.empty() and f.coins==before,"money cannot override year gate")
			if not business.empty():
				if business.crop=="":
					var before:=f.coins
					var id:="carrot"
					if business.tier>=6:id=business.choices(f)[0]
					elif "tomato" in business.choices(f):id="tomato"
					var r:=business.info(f,id)
					if r.cost>f.coins:id="carrot"
					business.act(f,id)
					if business.crop=="":no_crop+=1
					outlay+=before-f.coins
				elif business.info(f).reason=="":business.act(f)
			minutes+=int(f._active_offset())
			check(f.day==(year-1)*112+d+1,"no automatic day crossed")
			f.sleep_until_morning()
		check(f.coins==opening+wages+receipts-outlay-capital,"cash conserved in year %d"%year)
		if scenario==24 and specialist:print("YEAR ",year," | ",f.enterprise.tier," | ",f.enterprise.cycles-cuts," | ",wages," | ",outlay," | ",receipts," | ",capital," | ",f.coins," | ",minutes)
		if year==1: check(attempted>0 and f.item_count("carrot")>0,"garden and land savings before acquisition")
		f=reload_save(f)
	print("specialist " if specialist else "generalist ","seed ",scenario," · builds ",built_days," · idle ",no_crop," · year 12 cash ",f.coins)
	check(no_crop==0 and built_days.size()==6,"reserve leaves enough working capital")
	for i in built_days.size():
		var target:int=12 if i==5 and not specialist else Business.YEARS[i+1]
		check((built_days[i]-1)/112+1==target,"year gate and funding for stage %d"%[i+1])
	check(f.enterprise.tier==6 and f.enterprise.cycles>Business.CUTS[6],"AI facility fully operational")

func fixture(level:int)->Farm:
	var f:=Farm.new()
	check(f.restore(JSON.parse_string(JSON.stringify(versions[level]))),"load purchased facility "+str(level))
	return f

func edge_cases()->void:
	var f:=fresh()
	var old:=f.snapshot()
	check(not old.has("enterprise"),"no new state for existing households")
	var before:=f.snapshot()
	var e:=f.enterprise
	e.act(f)
	e.toggle(f)
	e.upgrade(f)
	check(f.snapshot()==before,"first year is preview only")
	f.day=113
	f.coins=Business.PRICE[1]-1
	before=f.snapshot()
	e.upgrade(f)
	check(f.snapshot()==before,"insufficient capital")
	f.coins+=1
	e.upgrade(f)
	check(e.tier==1 and f.coins==0,"purchase is distinct from cooperative lease")
	before=f.snapshot()
	e.act(f)
	check(f.snapshot()==before,"no seed credit")
	check(f.restore(old) and f.enterprise.empty() and f.snapshot()==old,"legacy save clears newer field")
	f=fixture(1)
	e=f.enterprise
	before=f.snapshot()
	e.act(f,"unknown")
	e.act(f,"carrot",true)
	e.toggle(f)
	check(f.snapshot()==before,"reject unknown crop, presale and premature automation")
	f.minute_of_day=110
	e.act(f,"carrot")
	check(e.empty()==false and e.crop=="","late action rejected")
	f.minute_of_day=360
	f.vitals.stamina=0
	e.act(f,"carrot")
	check(e.crop=="","stamina bound")
	f.vitals.refill()
	var r:=e.info(f,"carrot")
	var previous:=f.coins
	e.act(f,"carrot")
	check(f.coins==previous-r.cost and f.minute_of_day==360+r.minutes and f.vitals.stamina==f.vitals.max_stamina-r.energy,"one sowing, one debit")
	before=f.snapshot()
	e.act(f,"carrot")
	e.upgrade(f)
	check(f.snapshot()==before,"one visit per day, no upgrade during growth")
	f.sleep_until_morning()
	var earlier:int=e.info(f)["yield"]
	e.act(f,"carrot")
	check(e.info(f)["yield"]>earlier,"tending affects yield")
	f=reload_save(f)
	e=f.enterprise
	while not e.ready(f):f.sleep_until_morning()
	f.coins=f.MAX_COINS
	before=f.snapshot()
	e.act(f,"carrot",true)
	check(before==f.snapshot(),"wallet overflow keeps crop")
	f.add_item("carrot",f.MAX_ITEM_COUNT-f.item_count("carrot"))
	before=f.snapshot()
	e.act(f,"carrot")
	check(before==f.snapshot(),"bag overflow keeps crop")
	f.remove_item("carrot",100)
	var count:=f.item_count("carrot")
	r=e.info(f)
	e.act(f,"carrot")
	check(f.item_count("carrot")==count+r["yield"] and f.coins==f.MAX_COINS,"ordinary crop inventory")
	for i in [2,3,4,5,6]:
		f=fixture(i)
		e=f.enterprise
		f.day=(f.day-1)/112*112+85
		var can_heat:bool="tomato" in e.choices(f)
		check(can_heat==(i>=4),"winter tomato unlock "+str(i))
		if can_heat:
			r=e.info(f,"tomato")
			check(r.heating>0 and r.cost==r.seed_cost+r.running_cost,"winter energy included in advance")
			check(r.care==(1 if i==4 else 2),"climate control progression")
			check(r.max_yield==e._yield(f,"tomato",2),"consolidated multi-pick crop")
		if i==6:
			var picks:={}
			for day in range(1009,1121):
				f.day=day
				var chosen:String=e.choices(f)[0]
				picks[chosen]=true
				check(e.info(f).advice.contains(f.CROPS[chosen].label),"live bulletin recommendation")
			check(picks.size()>=2,"AI adapts to the market")
	f=fixture(5)
	e=f.enterprise
	e.toggle(f)
	e.act(f,"carrot")
	f=reload_save(f)
	e=f.enterprise
	f.add_item("carrot",f.MAX_ITEM_COUNT-f.item_count("carrot"))
	r=e.info(f)
	for d in r.days:f.sleep_until_morning()
	check(e.ready(f) and e.auto,"full bag blocks automated harvesting")
	f.remove_item("carrot",r["yield"])
	var c:=e.cycles
	previous=f.coins
	f.sleep_until_morning()
	check(e.cycles==c+1 and f.item_count("carrot")==f.MAX_ITEM_COUNT and f.coins==previous,"retry once without unrequested charges")
	f.sleep_until_morning()
	check(e.cycles==c+1 and e.crop=="","no repeated harvesting")
	f=reload_save(f)
	f=fixture(6)
	var raw:=f.snapshot()
	for changes in [{"tier":7},{"tier":2.5},{"built":112},{"cycles":0},{"in_tier":99999},{"cut":4},{"visits":-1},{"start":"3"},{"auto":1},{"extra":1},{"crop":"unknown"}]:
		var bad:=raw.duplicate(true)
		bad.enterprise.merge(changes,true)
		check(not f.restore(bad) and f.snapshot()==raw,"invalid state rejected atomically "+str(changes))
	var novice:=fresh()
	novice.day=f.day
	var forged:=novice.snapshot()
	forged.enterprise=f.enterprise.snapshot()
	check(not novice.restore(forged),"year ten AI requires retained training")
	f=fixture(5)
	f.enterprise.act(f,"carrot")
	for d in f.enterprise.info(f).remaining:f.sleep_until_morning()
	f.enterprise.act(f,"carrot",true)
	f.day=1009
	f.coins=Business.PRICE[6]
	check(f.pathways.choose(f,"ranch"),"switching careers retains training")
	f.enterprise.upgrade(f)
	check(f.enterprise.tier==5 and f.enterprise.info(f).next_year==12,"no early purchase for another specialty")
	f.day=1233
	f.enterprise.upgrade(f)
	check(f.enterprise.tier==6 and f.coins==0,"year twelve opens AI to generalists")
	f=reload_save(f)
	# Rain at planting provides one care point for an outdoor field. Harvest
	# is still possible after crossing a season into a new rotation.
	f=fixture(1)
	f.day=114
	check(f.weather_name()=="Rain" and f.enterprise.info(f,"carrot").care==1,"spring rain supplies field water")
	f.day=167
	f.enterprise.act(f,"corn")
	check(f.enterprise.crop=="corn","plant summer corn")
	var planting_cost:int=f.enterprise.info(f).cost
	for d in 7:f.sleep_until_morning()
	f=reload_save(f)
	check(f.season_name()=="Autumn" and f.enterprise.choices(f)==["corn"] and f.enterprise.info(f).cost==planting_cost,"ripening corn carries the summer cost into autumn")
	f.enterprise.act(f)
	check(f.item_count("corn")>0 and "corn" not in f.enterprise.choices(f),"next contract follows autumn rotation")
	# The technology upgrade must not disappear on a later career change.
	f=fixture(6)
	f.sleep_until_morning()
	check(f.pathways.choose(f,"ranch"),"AI owner can change careers")
	f=reload_save(f)
	check(f.enterprise.tier==6 and f.pathways.focus=="ranch","earned facilities outlive job choice")
	# Increasing the controller level reduces snow-day heating without
	# taking additional payments after the crop is planted.
	var total_heat:=[]
	for stage in [4,5]:
		f=fixture(stage)
		f.day=(f.day-1)/112*112+85
		var plan:=f.enterprise.info(f,"tomato")
		total_heat.append(plan.heating/plan.size)
		var debit:=f.coins
		f.enterprise.act(f,"tomato")
		for d in plan.days:f.sleep_until_morning()
		check(f.coins==debit-plan.cost and f.enterprise.ready(f),"heating prepaid "+str(stage))
	check(total_heat[0]>total_heat[1] and total_heat[1]>0,"automatic climate reduces heating per plant")
