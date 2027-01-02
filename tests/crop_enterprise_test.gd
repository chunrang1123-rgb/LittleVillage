extends SceneTree
## Gross receipts below use the actual variable wholesale catalog on the
## harvest day. The full run advances 1,344 days without skipping calendar
## dates or supplying cash. The fixtures at the end isolate edge cases.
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
	print("ENTERPRISE: year | stage | harvests | wages | growing costs | sales | investments | bills | end cash | work minutes")
	if "--pace" in OS.get_cmdline_user_args():
		for workdays in range(1,6):
			seed(24)
			active(24,true,workdays)
		print("WORK PACE: %d checks, %d failures"%[checks,errors])
		quit(int(errors>0))
		return
	# Repeat the same farm price seed across changing careers.
	seed(24)
	active(24,false)
	for scenario in [24,307,2011,7451,10119]:
		seed(scenario)
		active(scenario)
	seed(20270102)
	edge_cases()
	quality_and_compatibility()
	facility_quality()
	lighting_test()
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

func active(scenario:int,specialist:=true,workdays:=0)->void:
	var f:=fresh()
	var built_days:=[]
	var attempted:=0
	var no_crop:=0
	for year in range(1,16 if workdays else 13):
		var minutes:=0
		var wages:=0
		var receipts:=0
		var outlay:=0
		var capital:=0
		var cuts:=f.enterprise.cycles
		var opening:=f.coins
		var paid:=f.bills.total_paid
		for d in 112:
			if f.day==1:
				f.fields.fill(f)
				f.perform_action(0)
				f.perform_action(0)
			if f.day==4:f.perform_action(0)
			if specialist and f.day==113:check(f.pathways.choose(f,"farm"),"year two profession")
			# Two early jobs on five days a week. Two days a week in the
			# next two years keep a seed reserve. After that, only crops.
			var shifts:=(year==1 and d%7<5) or (year in [2,3] and d%7<2)
			# Compare different weekly schedules until the first covered plot.
			if workdays:shifts=d%7<workdays and f.enterprise.tier<=1
			if shifts:
				var before:=f.coins
				f.coop.act(f,0)
				f.coop.act(f,1)
				wages+=f.coins-before
			var business:=f.enterprise
			if business.ready(f):
				var before:=f.coins
				var quote:=business.info(f)
				var grade:int=business._grade(f,0)
				var value:=roundi(quote.sale*(100+Business.MARKUP[grade])/100.0)
				var note:=business.act(f,"",true)
				check(f.coins-before==value and note.contains("납품") and note.contains(Business.GRADES[grade]),"paid posted crop price with grade")
				receipts+=f.coins-before
			if business.empty() or business.crop=="":
				var plan:=business.info(f)
				if plan.upgrade_reason=="" and f.coins>=plan.next_price+Business.SIZE[business.tier+1]*(280 if business.tier==0 else 400):
					var before:=f.coins
					business.upgrade(f)
					check(before-f.coins==plan.next_price,"exact construction price")
					capital+=before-f.coins
					built_days.append(f.day)
					versions[business.tier]=f.snapshot()
				if year==1 and business.empty() and f.coins>=Business.PRICE[1]:
					attempted+=1
					check(plan.upgrade_reason=="" and f.coins<Business.PRICE[1]+Business.SIZE[1]*280,"saving extra for seeds is optional")
			if not business.empty():
				if business.crop=="":
					var before:=f.coins
					var id:="carrot"
					if "tomato" in business.choices(f):id="tomato"
					var r:=business.info(f,id)
					if r.cost>f.coins:id="carrot"
					business.act(f,id)
					if business.crop=="":no_crop+=1
					outlay+=before-f.coins
				elif business.info(f).reason=="":business.act(f)
			minutes+=int(f._active_offset())
			check(f.day==(year-1)*112+d+1,"no automatic day crossed")
			f.sleep_until_morning()
		paid=f.bills.total_paid-paid
		check(f.coins==opening+wages+receipts-outlay-capital-paid,"cash conserved in year %d"%year)
		if not workdays and scenario==24 and specialist:print("YEAR ",year," | ",f.enterprise.tier," | ",f.enterprise.cycles-cuts," | ",wages," | ",outlay," | ",receipts," | ",capital," | ",paid," | ",f.coins," | ",minutes)
		if year==1 and not workdays: check(attempted>0 and f.item_count("carrot")>0,"garden and land savings before acquisition")
		f=reload_save(f)
	if workdays:
		print("weekly shifts on ",workdays," days · built ",built_days," · year 15 cash ",f.coins," · arrears ",f.bills.arrears)
		check(no_crop==0 and f.bills.arrears==0,"sufficient reserves after fifteen years")
		if workdays>=2:
			check(built_days.size()==6,"regular work can fund the last facility")
			if built_days.size()==6:
				var year_reached:int=1+(int(built_days[5])-1)/112
				check(year_reached>=9 and year_reached<=15,"reasonable window from part-time to full-time")
		else:check(f.coins>300,"one workday stays solvent in the long run")
		return
	print("specialist " if specialist else "generalist ","seed ",scenario," · builds ",built_days," · idle ",no_crop," · year 12 cash ",f.coins)
	check(no_crop==0 and built_days.size()==6,"reserve leaves enough working capital")
	for i in built_days.size():
		var target:int=12 if i==5 and not specialist else [2,3,5,6,8,10][i]
		check((built_days[i]-1)/112+1==target,"sustained farming reaches stage %d near target"%[i+1])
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
	check(f.snapshot()==before,"starting wallet covers no business")
	f.day=93
	f.coins=Business.PRICE[1]-1
	before=f.snapshot()
	e.upgrade(f)
	check(f.snapshot()==before,"insufficient capital")
	f.coins+=1
	e.upgrade(f)
	check(e.tier==1 and f.coins==0 and f.day<113,"an early buyer can afford land")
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
			var original:=e.choices(f)
			check(original[0]=="frostleaf" and "tomato" in original and not e.info(f).has("profit"),"no automatic profit advice")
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
	f.remove_item("carrot",e._packed(r["yield"],e._grade(f,0)))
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
	f.coins=Business.PRICE[6]
	check(f.pathways.choose(f,"ranch"),"switching careers retains training")
	f.enterprise.upgrade(f)
	check(f.enterprise.tier==5,"an inexperienced applicant cannot buy the final stage")
	f.day=1233
	f.enterprise.upgrade(f)
	check(f.enterprise.tier==5,"calendar alone cannot qualify anyone")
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
		# Earlier upgrades can leave less than a full winter's heating
		# budget. Fund just this isolated debit test, never the long run.
		f.coins=maxi(f.coins,plan.cost+300)
		var debit:=f.coins
		var statements:=f.bills.total_paid
		f.enterprise.act(f,"tomato")
		check(f.enterprise.crop=="tomato" and f.coins==debit-plan.cost,"winter heating charged at planting")
		for d in plan.days:f.sleep_until_morning()
		check(f.coins==debit-plan.cost-(f.bills.total_paid-statements) and f.enterprise.ready(f),"heating prepaid "+str(stage))
	check(total_heat[0]>total_heat[1] and total_heat[1]>0,"automatic climate reduces heating per plant")

func quality_and_compatibility()->void:
	for stage in range(1,7):
		var previous:=fixture(stage)
		var legacy:=previous.snapshot()
		legacy.enterprise.erase("touch")
		legacy.enterprise.erase("growing_days")
		legacy.erase("bills")
		var upgraded:=fresh()
		check(upgraded.restore(legacy),"0.5.3 migrations must keep stage %d"%stage)
		check(upgraded.enterprise.tier==stage and upgraded.coins==previous.coins,"preserved owner")
		reload_save(upgraded)
	var f:=fixture(1)
	# An old, idle household might have been granted credit for its past
	# investment without any recent work in the newly completed facility.
	var field:=Business.new()
	var before:={"tier":4,"built":564,"cycles":29,"in_tier":0,"cut":352,"crop":"","start":0,"visits":0,"last":0,"auto":false}
	check(field.restore(before,600,f) and Business.new().restore(field.snapshot(),600,f),"idle legacy field roundtrip")
	f=fixture(2)
	var e:=f.enterprise
	var old:=f.snapshot()
	e.act(f,"carrot",false,33)
	check(f.snapshot()==old,"invalid score never debits")
	e.act(f,"carrot",false,32)
	check(e.touch==32 and e.crop=="carrot","sowing points persist")
	for i in 2:
		f.sleep_until_morning()
		e.act(f,"carrot",false,18)
		f=reload_save(f)
		e=f.enterprise
		check(e.touch==32+18*(i+1),"separate water sessions build quality")
	for data in [{"touch":-1},{"touch":69},{"touch":12.5},{"growing_days":-3},{"growing_days":f.day}]:
		var original:=f.snapshot()
		var edited:=original.duplicate(true)
		edited.enterprise.merge(data,true)
		check(not f.restore(edited) and f.snapshot()==original,"reject corrupted care data")
	while not e.ready(f):f.sleep_until_morning()
	var packing:=reload_save(f)
	var quote:=e.info(f)
	var wallet:=f.coins
	var days:=e.growing_days
	var note:=e.act(f,"carrot",true,32)
	check(note.contains("특품") and f.coins==wallet+roundi(quote.sale*1.25),"excellent hand shipping bonus")
	check(e.touch==0 and e.growing_days==days+quote.days,"credit actual crop days once")
	var bag:=packing.item_count("carrot")
	note=packing.enterprise.act(packing,"carrot",false,32)
	check(note.contains("특품") and packing.item_count("carrot")>bag+quote["yield"],"hand picking packs usable extras")
	check(packing.coins==wallet,"no bonus money for bag route")
	reload_save(packing)
	var dry:=fixture(1)
	var start:=dry.day
	dry.enterprise.act(dry,"carrot")
	var span:int=dry.enterprise.info(dry).days
	for j in 20:dry.sleep_until_morning()
	dry.enterprise.act(dry)
	check(dry.day-start>span and dry.enterprise.growing_days==span,"unharvested excess time is not experience")
	var raw:=dry.snapshot()
	raw.enterprise.touch=1
	check(not dry.restore(raw),"an empty plot cannot carry hand points")

func facility_quality()->void:
	var f:=fresh()
	var plot:=Business.new()
	plot.start=114 # Rain outdoors. Indoors the cover always protects the crop.
	plot.crop="carrot"
	var outcomes:=[0,0,0,0,0,0,0]
	const TRIALS:=10000
	seed(1357)
	var expected:=randi()
	seed(1357)
	for farm_seed in range(1,TRIALS+1):
		f.fields.seed=farm_seed
		var previous:=0
		for stage in range(1,7):
			plot.tier=stage
			var grade:=plot._grade(f,0)
			check(grade in [0,2] and grade>=previous,"same unassisted batch never loses a bonus on upgrade")
			if grade==2:outcomes[stage]+=1
			previous=grade
	check(expected==randi(),"quality checks do not spend global randomness")
	check(Business.GRADE_CHANCE==[0,0,10,18,26,35,45],"facility rates")
	for stage in range(1,7):
		check(absi(outcomes[stage]-Business.GRADE_CHANCE[stage]*100)<200,"seeded frequency within two percentage points")
	check(outcomes[1]==0,"no outdoor bonus")
	print("FACILITY: carrot batch, zero hand points, ",TRIALS," distinct farm seeds, grade 2+ counts ",outcomes.slice(1))
	for points in range(0,65,4):
		var before:=0
		for stage in range(1,7):
			plot.tier=stage
			plot.touch=mini(points,32)
			var now:=plot._grade(f,points-plot.touch)
			check(now>=before,"same handwork in a better facility never downgrades")
			before=now
	for stage in range(1,7):
		plot.tier=stage
		plot.touch=32+(2-plot._support(f,plot.start))*18
		check(plot._grade(f,32)==3,"perfect work guarantees top quality")
	# Find a successful roll, then exercise all routes from the same
	# saved planting. Even a full bag followed by a delayed pickup agrees.
	f=fixture(5)
	plot.tier=5
	plot.touch=0
	for attempt in 100:
		plot.start=f.day
		if plot._grade(f,0)==2 and f.season_day()<=20:break
		f.sleep_until_morning()
	var e:=f.enterprise
	e.act(f,"carrot")
	check(e.crop=="carrot" and e._grade(f,0)==2,"bonus fixture planted")
	var quote:=e.info(f)
	check(not quote.has("grade") and not quote.has("roll"),"no advance result")
	var packed:=int(quote["yield"])+ceili(quote["yield"]*.08)
	var automatic:=reload_save(f)
	automatic.enterprise.toggle(automatic)
	var count:=automatic.item_count("carrot")
	for d in quote.days:
		automatic.sleep_until_morning()
		f.sleep_until_morning()
	check(automatic.enterprise.crop=="" and automatic.item_count("carrot")==count+packed,"dawn bonus")
	var sale:=reload_save(f)
	var top:=reload_save(f)
	var original:=sale.coins
	var price:int=sale.enterprise.info(sale).sale
	var note:=sale.enterprise.act(sale,"carrot",true)
	check("시설 효과" in note and "상급" in note and sale.coins==original+roundi(price*1.16),"bonus wholesale amount")
	check(top.enterprise._care_grade(top,32)==2,"hand effort earns high grade")
	note=top.enterprise.act(top,"carrot",true,32)
	check("시설 효과" in note and "특품" in note and top.coins==original+roundi(price*1.25),"handwork and facility stack")
	f.add_item("carrot",f.MAX_ITEM_COUNT-f.item_count("carrot"))
	original=f.item_count("carrot")
	note=e.act(f)
	check("시설 효과" not in note and e.ready(f) and f.item_count("carrot")==original,"blocked transfer does not settle")
	f.sleep_until_morning()
	f=reload_save(f)
	f.remove_item("carrot",packed)
	note=f.enterprise.act(f)
	check("시설 효과" in note and "상급" in note and f.item_count("carrot")==original,"retry after sleep and reload preserves grade")

func lighting_test()->void:
	var idle:=fixture(6)
	var active_farm:=fixture(6)
	var e=active_farm.enterprise
	e.act(active_farm,"carrot")
	check(e.crop=="carrot","lights start at planting")
	var nights:int=e.info(active_farm).remaining
	var fast:=reload_save(active_farm)
	var start_bill:int=idle.bills.total_paid
	var start_day:int=idle.day
	for i in 28:
		idle.sleep_until_morning()
		active_farm.sleep_until_morning()
		if i==0:active_farm=reload_save(active_farm)
		var total:int=active_farm.bills.total_paid+active_farm.bills.quote(active_farm).total
		var baseline:int=idle.bills.total_paid+idle.bills.quote(idle).total
		check(total-baseline==mini(nights,i+1)*Business.LAMP_DAY,"only growing nights billed "+str(i))
	check(idle.bills.total_paid>start_bill,"idle connection fee still applies")
	fast.bills.skipped(fast,start_day,28)
	check(active_farm.bills.snapshot()==fast.bills.snapshot(),"bulk billing respects ripe date")
	reload_save(active_farm)
