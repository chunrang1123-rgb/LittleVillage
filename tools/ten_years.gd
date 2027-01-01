extends SceneTree
## godot --headless --path . --script res://tools/ten_years.gd -- 2
## Each YEAR line is a JSON record. Money, work and milestones are cumulative.
## Optional arguments after the repeat count restrict the profiles to simulate.
## Example for two runs each of the builder and returning-resident patterns:
## godot --headless --path . --script res://tools/ten_years.gd -- 2 builder returning
## A schedule driver, not UI automation: travel time is estimated, shop position
## is staged, job cards are solved correctly. All exchanges and day boundaries
## use the shipped game. Save files, player balances and XP are never edited.

const Farm=preload("res://scripts/game_state.gd")
const Village=preload("res://scripts/region_map.gd")
const Food=preload("res://scripts/eateries.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const PROFILES={
	# Percent chance of working a day. Volunteering has a separate weekly rhythm.
	"idle":{"days":0,"beds":0,"shifts":0,"jobs":0,"chat":0,"weeks":0,"invest":false},
	"social":{"days":63,"beds":0,"shifts":0,"jobs":0,"chat":3,"weeks":1,"invest":false},
	"smallholder":{"days":38,"beds":1,"shifts":1,"jobs":0,"chat":1,"weeks":2,"invest":false},
	"returning":{"days":48,"beds":1,"shifts":1,"jobs":0,"chat":1,"weeks":1,"invest":false},
	"rancher":{"days":82,"beds":1,"shifts":1,"jobs":0,"chat":1,"weeks":3,"invest":false},
	"balanced":{"days":70,"beds":2,"shifts":2,"jobs":1,"chat":1,"weeks":1,"invest":true},
	"specialist":{"days":96,"beds":4,"shifts":1,"jobs":0,"chat":0,"weeks":0,"invest":true},
	"builder":{"days":97,"beds":4,"shifts":6,"jobs":2,"chat":2,"weeks":1,"invest":true}
}
const PURCHASE_ORDER=[5,4,0,1,2,3]
var f
var market
var feed_counter
var has_council:bool
var profile:String
var policy:Dictionary
var rng:=RandomNumberGenerator.new()
var stats:Dictionary
var bad:=0
var runs:=0
var prices:Dictionary
var start_cash:int
var reps:=2
# Keep the original schedules as a control. Add --improvements for a run
# where households buy at most one new tool or improvement each work day.
var invest_at_home:=false
var reserve:={}
var orders:=[]
var mining=preload("res://tools/upgrade_journey.gd").new()

func _initialize():
	_run.call_deferred()

func _run():
	var arg:=OS.get_cmdline_user_args()
	invest_at_home="--improvements" in arg
	if invest_at_home:arg.remove_at(arg.find("--improvements"))
	if arg.size():reps=clampi(int(arg[0]),1,100)
	var start:=Time.get_ticks_msec()
	for p in PROFILES:
		if arg.size()>1 and p not in arg:continue
		for sample in reps:
			simulate(p,sample)
			if bad:break
		if bad:break
	Art.clear_cache()
	print("TEN_YEARS runs=",runs," days=",runs*1120," errors=",bad," elapsed_ms=",Time.get_ticks_msec()-start)
	quit(1 if bad or not runs else 0)

func check(ok:bool,reason:String):
	if not ok:
		if bad<4:push_error("%s day %d %s"%[profile,f.day,reason])
		bad+=1

func simulate(p:String,sample:int):
	profile=p
	policy=PROFILES[p]
	reserve={"wood":15,"iron":4}
	orders=[]
	if invest_at_home and policy.beds:
		reserve={"wood":37,"iron":9,"copper":5,"quartz":6}
		orders=["barn","well","larder","house","canteen"] if p=="rancher" else ["well","tools","larder","house","canteen"]
		if p=="builder":orders.append_array(["barn","pick","arms","fishing"])
	var fixed:=35001+sample*71
	seed(fixed)
	rng.seed=fixed
	f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog" if sample%2 else "cat")
	check(not f.guardians.choose("hyeonmu",1),"first-year guardian unlocked")
	start_cash=f.coins
	has_council="council" in f
	prices=f.sale_prices()
	market=Village.new()
	root.add_child(market)
	market.open_region(f,"village")
	market.avatar=market.SHOPS[0][1]
	market.interact()
	check(market.serves(f,["seeds"]),"mart unavailable")
	if profile=="rancher" or not orders.is_empty():
		feed_counter=Village.new()
		root.add_child(feed_counter)
		feed_counter.open_region(f,"village")
		feed_counter.avatar=feed_counter.SHOPS[1][1]
		feed_counter.interact()
		check(feed_counter.serves(f,["feed"]),"feed counter unavailable")
	stats={"style":p,"seed":fixed,"days_worked":0,"shifts":0,"jobs":0,"income":{},"expenses":{},
		"purchases":[],"mastery":{},"joined_day":0,"elections":[],"projects":0,"harvests":0,"meals":0,
		"energy_min":f.vitals.stamina,"start_cash":start_cash,"grants":0,"public_spending":0,"animals":f.housing_count("coop")}
	check(stats.animals==1 and f.animal_owned(12),"missing starter chicken")
	for day in range(1,1121):
		check(f.day==day,"clock drift")
		if day<=Farm.DAYS_PER_YEAR:
			check(not f.guardians.available(day) and f.guardians.pet_count()==0,"guardian during training year")
			check(f.pathways.focus=="","specialty during training year")
		elif day==Farm.DAYS_PER_YEAR+1:
			check(f.guardians.available(day),"second spring invitation missing")
			if profile!="idle":
				var spirit: String={"rancher":"jujak","social":"cheongryong","builder":"baekho"}.get(profile,"hyeonmu")
				check(f.guardians.choose(spirit,day) and f.guardians.stage(spirit)==0,"first baby guardian not available")
			if policy.beds>0:
				check(f.pathways.choose(f,"ranch" if profile=="rancher" else "farm"),"second-year specialty unavailable")
		var work:=rng.randi_range(1,100)<=int(policy.days)
		var civic:bool=has_council and day>=113 and policy.weeks>0
		if work:
			stats.days_worked+=1
			if not f.guardians.active.is_empty(): f.guardians.care(f.day)
			garden()
			if policy.invest or profile=="rancher" or not orders.is_empty():materials()
			if profile=="rancher":herd()
		if work or civic:
			# 06:00–09:00 includes morning work and the walk into town.
			f.tick(180.0/f.GAME_MINUTES_PER_SECOND)
			if work:
				# A returning resident initially knows four employers and one
				# friend, takes a long break from volunteering, then branches out.
				var narrow:bool=profile=="returning" and day<=336
				for n in policy.chat:
					var person:int=0 if narrow else (day+n)%6
					if market.heart_location(f,person).available:f.family.talk(f,person)
				if policy.chat and has_council and profile!="smallholder" and not narrow:
					greet_resident(day)
				if policy.chat and day%7==0 and f.item_count("carrot")>0:
					if market.heart_location(f,0).available:f.family.gift(f,0,"carrot")
			if civic:club(day)
			if work:
				shifts()
				if policy.invest:estate()
				if policy.beds>0:sell_and_restock()
				if not orders.is_empty():commission()
				if profile=="rancher" and f.item_count("feed")<stats.animals:
					var wallet:int=f.coins
					for n in stats.animals*3:
						if not feed_counter.purchase("feed"):break
					book("feed",wallet)
				if policy.chat>0 and f.coins>100 and day%3==0:
					var before:int=f.coins
					Food.order(5,0,f)
					if f.coins<before:stats.meals+=1
					book("cafe",before)
		for id in f.career.IDS:
			if not stats.mastery.has(id) and f.career.xp(id)>=f.career.MASTERY:stats.mastery[id]=day
		stats.energy_min=mini(stats.energy_min,f.vitals.stamina)
		check(f.day==day and f.vitals.stamina>=0 and f.coins>=0,"budget or time overrun")
		if day%112==0:annual(day)
		f.sleep_until_morning()
		check(f.day==day+1,"sleep failed")
		if bad:break
	market.close_region()
	market.free()
	if profile=="rancher" or not orders.is_empty():
		feed_counter.close_region()
		feed_counter.free()
	if not bad:runs+=1

func book(source:String,before:int):
	var change:int=f.coins-before
	if change==0:return
	var ledger:Dictionary=stats.income if change>0 else stats.expenses
	ledger[source]=ledger.get(source,0)+absi(change)

func greet_resident(day:int):
	# Only greet a real resident present at the current hour. For example,
	# the market vendor does not visit the village on ordinary days.
	var names:Array=f.council.RESIDENTS
	var present:Dictionary={}
	for i in names.size():
		var id:String=names[(day+i)%names.size()]
		if f.council.talks.get(id,[0])[0]>=6:continue
		if id=="market" and day%5!=0:continue
		if present.is_empty():
			for person in market.district.residents(f):
				if person.opacity>=0.45:present[person.id]=true
		if present.has(id):
			f.council.greet(id,day)
			return

func garden():
	for i in policy.beds:
		var t:=Farm.plot_target(i)
		if f.harvest_ready(t):
			f.perform_action(t)
			if not f.harvest_ready(t):stats.harvests+=1
		if f.contextual_tool(t)=="seed" and f.item_count("carrot_seed")>0:
			f.perform_action(t)
		if f.contextual_tool(t)=="water":
			if not f.fields.water:f.fields.fill(f)
			f.perform_action(t)
	if policy.beds:
		for i in f.fields.trees.size():
			if f.fields.ready(f,f.fields.trees[i]):f.fields.harvest(f,i)

func commission():
	var wallet:int=f.coins
	# Preserve enough cash to buy seed, feed and lunch after the order.
	if f.tool_grade<3 and f.day>=1+112*f.tool_grade and wallet>=f.grade_cost(true)+4000:
		f.upgrade_tools(feed_counter,true)
		check(wallet>f.coins,"tool purchase failed")
		book("implements",wallet)
		return
	for id in orders:
		var offer:Dictionary=f.improvements.row(f,id)
		if offer.reason!="" or wallet<offer.price+4000:continue
		f.improvements.buy(f,id)
		check(f.coins==wallet-offer.price and f.improvements.level(id)==offer.level+1,"bad order "+id)
		book("upgrade_"+id,wallet)
		return

func materials():
	if not orders.is_empty() and f.item_count("quartz")<reserve.quartz:mining.restock(f)
	if f.item_count("wood")<reserve.wood and not f.fields.wild.is_empty():
		f.fields.chop(f,f.fields.wild.front())
	if f.item_count("iron")<reserve.iron and f.day%7==0:
		f.mine.begin(f)
		for steps in ["ddd","ddssddwwdddd"]:
			for direction in steps:
				f.mine.move({"d":Vector2i.RIGHT,"s":Vector2i.DOWN,"w":Vector2i.UP}[direction])
			f.mine.act(f)
		f.mine.end()
	if f.home_offer().can_upgrade and f.coins>4000:
		var before:int=f.coins
		f.upgrade_home()
		book("home",before)

func herd():
	# Two birds inside the starter fence, plus one dairy cow and one sheep.
	var before:int=f.coins
	for i in [12,15,7,13]:
		if not f.animal_owned(i) and f.coins>5000:
			var house:String=f.Housing.group_for(i)
			if not f.housing_built(house):f.housing_build(house)
			if f.housing_built(house):f.housing_buy(i)
			if f.animal_owned(i):stats.animals+=1
		if f.animal_owned(i):
			if f.harvest_ready(i):f.housing_collect(i)
			f.housing_feed(i)
	book("herd",before)

func shifts():
	for k in policy.shifts:
		var i:int=(k+f.day)%6
		if profile=="specialist":i=5 if f.day<113 else 4
		if profile=="returning" and f.day<=336:i=f.day%4
		if f.coop.stage(i)>0:continue
		var before:int=f.coins
		f.coop.act(f,i)
		if f.coins>before:stats.shifts+=1
		book("shifts",before)
		# Additional allowance per two-step visit, beyond the stamina check.
		f.tick(30.0/f.GAME_MINUTES_PER_SECOND)
	for k in policy.jobs:
		var i:=rng.randi_range(0,f.jobs.SITES.size()-1)
		if not f.jobs.begin(f,i):continue
		var before:int=f.coins
		for step in f.jobs.ROUNDS:
			var card:Dictionary=f.jobs.card()
			var result:Dictionary=f.jobs.answer(f,card.choices.find(f.jobs._case()[2]))
			if result.done:break
		if f.coins>before:stats.jobs+=1
		book("jobs",before)

func estate():
	if f.day<225:return
	var before:int
	if f.coop.owned()<PURCHASE_ORDER.size():
		for i in PURCHASE_ORDER:
			if f.coop.stage(i)>0 or f.day<f.coop.opens(f,i):continue
			var deed:Dictionary=f.coop.rows(f)[i]
			if not deed.can_upgrade or f.coins<deed.price+800:continue
			before=f.coins
			f.coop.upgrade(f,i)
			book("titles",before)
			if f.coop.stage(i)>0:
				stats.purchases.append([f.day,i])
				break
	for i in [4,5]:
		if f.coop.stage(i)==0:continue
		if f.coop.stage(i)<3 and f.day>=f.coop.opens(f,i) and f.coins>4000:
			before=f.coins
			f.coop.upgrade(f,i)
			book("build",before)
		if i==4:
			var shop=f.coop.shop
			if not shop.basket.is_empty():
				before=f.coins
				f.coop.act(f,4)
				book("store",before)
			if shop.basket.is_empty() and shop.staff.size()<f.coop.stage(i):
				before=f.coins
				shop.hire(f,shop.staff.size())
				book("staff",before)
			if shop.basket.is_empty():
				var lot:={}
				var space:int=shop.capacity(f)
				for id in ["carrot","potato","corn","buckwheat","frostleaf"]:
					var count:int=mini(f.item_count(id),space)
					if count>0:
						lot[id]=count
						space-=count
				if not lot.is_empty():
					before=f.coins
					var sale:Dictionary=shop.list_goods(f,lot)
					check(sale.ok,"consignment rejected "+sale.reason)
					book("store",before)
		else:
			before=f.coins
			f.coop.act(f,5)
			book("land",before)
			var large=f.coop.field
			if large.ready(f):
				before=f.coins
				large.act(f,large.info(f).can_ship)
				book("bulk",before)
			if large.info(f).reason=="":
				before=f.coins
				large.act(f)
				book("bulk",before)

func sell_and_restock():
	var lot:={}
	var stall:Dictionary=f.stall_prices()
	var before:int=f.coins
	for id in prices:
		var qty:int=f.item_count(id)-int(reserve.get(id,0))
		if qty<=0:continue
		if stall.has(id):f.stall_sell(id,qty)
		else:lot[id]=qty
	book("market",before)
	if not lot.is_empty():
		before=f.coins
		f.sell_goods(lot,market)
		book("mart",before)
	var quantity:=mini(int(policy.beds)*2-f.item_count("carrot_seed"),floori(f.coins/float(f.CROPS.carrot.seed_price)))
	if quantity>0:
		before=f.coins
		f.buy_seeds("carrot",quantity,market)
		book("seeds",before)

func club(day:int):
	var week:=floori(float(day-113)/7.0)
	var ballot:bool=(day-1)%112>=98 and (day-1)%7==0
	if not ballot and (week%int(policy.weeks)!=0 or (day-1)%7!=0):return
	var data:Dictionary=f.council.info(f)
	if not data.joined and data.join.reason=="":
		civic_action(data.join)
		data=f.council.info(f)
		if data.joined:stats.joined_day=day
	if not data.joined:return
	var early:bool=profile=="returning" and day<=336
	if week%int(policy.weeks)==0 and (not early or week<12):
		for i in [week%2 if early else week%4,0]:
			if data.actions[i].reason=="":
				civic_action(data.actions[i])
				data=f.council.info(f)
				break
	if ballot and data.election.reason=="":
		var count:int=data.votes
		civic_action(data.election)
		data=f.council.info(f)
		check(f.council.result==count and f.council.last_vote==day,"vote not recorded")
		stats.elections.append([day,data.chief,count])
	if data.chief:
		if data.industry=="" and data.directions[1].reason=="":
			civic_action(data.directions[1])
			data=f.council.info(f)
			check(data.industry=="land","lost agricultural policy")
		for i in data.projects.size():
			var row:Dictionary=data.projects[(stats.projects+i)%data.projects.size()]
			# Some leaders invest until all twelve upgrades are completed.
			# Builders also stage events as soon as they can afford one.
			if profile!="builder" and row.level==3 and f.council.total()<12:continue
			if row.reason=="":
				civic_action(row)
				stats.projects+=1
				break

func civic_action(row:Dictionary):
	var before:int=f.coins
	var treasury:int=f.council.funds
	f.council.act(f,row.id)
	var diff:int=f.council.funds-treasury
	if diff>0:stats.grants+=diff
	if diff<0:stats.public_spending-=diff
	book("council",before)

func annual(day:int):
	var total:=start_cash
	for amount in stats.income.values():total+=amount
	for amount in stats.expenses.values():total-=amount
	check(total==f.coins,"unaccounted cash %d"%(f.coins-total))
	var copy=Farm.new()
	var encoded:=JSON.stringify(f.snapshot())
	check(copy.restore(JSON.parse_string(encoded)),"save rejected")
	check(copy.coins==f.coins and copy.day==day,"save roundtrip")
	check(copy.career.total()==f.career.total() and copy.coop.owned()==f.coop.owned(),"career or title not restored")
	check(copy.pathways.snapshot()==f.pathways.snapshot(),"specialty save roundtrip")
	check(copy.coop.snapshot()==f.coop.snapshot(),"shop or field save roundtrip")
	var ceiling:=3 if day>=1009 else (2 if day>=449 else (1 if day>=225 else 0))
	check(f.coop.stage(4)<=ceiling and f.coop.stage(5)<=ceiling,"premature land or store expansion")
	check(f.coop.shop.staff.size()<=f.coop.stage(4),"too many staff")
	var count:=0
	for house in f.Housing.SPECS:
		count+=copy.housing_count(house)
	check(count==stats.animals,"livestock count on reload")
	check(copy.companion.kind==f.companion.kind and copy.guardians.snapshot()==f.guardians.snapshot(),"pet save roundtrip")
	check(copy.guardians.available(day)==(day>Farm.DAYS_PER_YEAR),"restored guardian calendar")
	check(copy.improvements.snapshot()==f.improvements.snapshot(),"improvement save roundtrip")
	var line:=stats.duplicate(true)
	if invest_at_home:
		line["house_level"]=f.improvements.home(f)
		line["upgrades"]=f.improvements.levels.duplicate()
	line.merge({"focus":f.pathways.focus,"grade":f.pathways.grade(),"industry":f.council.direction(day),
		"store":f.coop.stage(4),"staff":f.coop.shop.staff.size(),"capacity":f.coop.shop.capacity(f),
		"field":f.coop.stage(5),"plants":f.coop.field.area(f) if f.coop.stage(5)>0 else 0})
	line["companion"]=f.companion.kind
	line["guardian"]=f.guardians.active
	line["guardian_stage"]=f.guardians.stage(f.guardians.active)
	line.merge({"year":int(day/112),"cash":f.coins,"level":f.career.level(),"xp":f.career.total(),
		"properties":f.coop.owned(),"home":f.home_level,"cycles":f.coop.field.cycles,"bond":0})
	for i in 6:line.bond+=f.family.points(i)
	if has_council:
		var c:Dictionary=f.council.info(f)
		check(stats.grants-stats.public_spending==c.funds,"council balance")
		check(f.council.total()+f.council.events==stats.projects,"council action rejected")
		check(f.council.snapshot()==copy.council.snapshot(),"council save roundtrip")
		line["levels"]=f.council.levels
		line["honors"]=f.council.honors
		line["events"]=f.council.events
		line["counts"]=f.council.counts
		for key in ["joined","chief","role","network","favor","wealth","service","votes","funds"]:
			line[key]=c[key]
	print("YEAR ",JSON.stringify(line))
