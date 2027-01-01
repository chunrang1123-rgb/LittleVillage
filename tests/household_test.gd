extends SceneTree

const Farm:=preload("res://scripts/game_state.gd")
const Board:=preload("res://scripts/household_view.gd")
class Host:
	extends Node
	var state

var checks:=0
var failures:=0

func check(ok:bool,label:String)->bool:
	checks+=1
	if ok:return true
	failures+=1
	if failures<15:printerr("FAIL ",label)
	return false

func single()->Farm:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("cat")
	f.coins=5000
	return f

func married()->Farm:
	var f:=single()
	var kin=f.family
	f.add_item("potato",20)
	for d in range(1,20):
		f.day=d
		kin.talk(f,0)
		kin.gift(f,0,"potato")
		kin.story(f,0)
		if d==8:kin.confess(f,0)
		if d in [9,11,13]:kin.date(f,0)
	f.day=64
	kin.propose(f,0)
	f.day=65
	kin.wedding(f,0)
	check(kin.spouse==0,"married")
	f.day=93
	kin.welcome(f,"하늘")
	check(kin.children.size()==1,"first child")
	return f

func roundtrip(f:Farm,label:String)->void:
	var saved:=f.snapshot()
	var g:=Farm.new()
	check(g.restore(JSON.parse_string(JSON.stringify(saved,"",true,true))) and g.snapshot()==saved,label+" restore")
	g.household.dawn(g)
	if f.household.last_day==f.day:check(g.snapshot()==saved,label+" cannot repeat same dawn")

func skills(f:Farm)->Array:
	return [f.vitals.stamina,f.progress.snapshot(),f.career.snapshot(),f.life.snapshot(),f.guardians.snapshot(),f.pathways.snapshot()]

func staff()->void:
	var f:=single()
	var h=f.household
	check(not f.snapshot().has("household"),"dormant household omitted")
	h.set_family(f,true)
	check(not h.family_on,"need spouse for free labour")
	f.sleep_until_morning()
	check(f.item_count("feed")==3 and h.completed()==0,"no default care")
	var before:=skills(f)
	h.hired=true
	h.reserve=2000
	f.coins=h.reserve+h.WAGE
	f.sleep_until_morning()
	check(f.coins-f.bills.wages==h.reserve and h.paid==1 and f.item_count("feed")==2,"one paid feed")
	check(f.item_count("egg")==0 and f.animal_state(12)==f.CowState.PROCESSING,"chicken timer")
	roundtrip(f,"fed")
	f.sleep_until_morning()
	check(f.coins-f.bills.wages==h.reserve and h.paid==0 and h.issues==h.BUDGET,"budget protected")
	check(f.animal_state(12)==f.CowState.READY and f.item_count("egg")==0,"uncollected products stay put")
	f.coins+=2*h.WAGE
	f.sleep_until_morning()
	check(f.coins-f.bills.wages==h.reserve and h.paid==2 and h.eggs==2 and h.fed==1,"collect and feed paid separately")
	check(f.item_count("egg")==2 and f.item_count(f.MANURE_ID)==1 and f.item_count("feed")==1,"real inventory delta")
	check(skills(f)==before,"no player training or stamina loss")
	roundtrip(f,"collected")
	f.coins+=1000
	f.remove_item("feed",1)
	f.sleep_until_morning()
	check(h.paid==1 and h.fed==0 and h.issues==h.FEED and f.animal_state(12)==f.CowState.HUNGRY,"missing feed cannot start production")
	f.sleep_until_morning()
	check(h.paid==0 and h.eggs==0 and f.item_count("egg")==4,"no phantom eggs")
	f.add_item("feed",1)
	f.buildings.torn=true
	f.sleep_until_morning()
	check(h.issues==h.FENCE and f.item_count("feed")==1 and h.paid==0,"torn coop stops feeding")
	f.buildings.torn=false
	f.sleep_until_morning()
	f.add_item(f.MANURE_ID,f.MAX_ITEM_COUNT-f.item_count(f.MANURE_ID))
	f.sleep_until_morning()
	check(h.issues==h.BAG and not h.paid and f.item_count("egg")==4 and f.animal_state(12)==f.CowState.READY,"full manure slot leaves eggs on nest")
	roundtrip(f,"full bag")
	var snapshot:=f.snapshot()
	for pair in [["reserve",0],["child_mask",2],["paid",1],["watered",0.1],["fed",-1],["tasks",16],["last_day",f.day+1],["issues",32],["family",true],["hired",1]]:
		var bad:=snapshot.duplicate(true)
		bad.household[pair[0]]=pair[1]
		check(not f.restore(bad) and f.snapshot()==snapshot,"reject "+pair[0])

func crops()->void:
	var f:=single()
	var h=f.household
	h.hired=true
	h.tasks=12
	f.selected_crop="tomato"
	f.add_item("tomato_seed",4)
	for i in 4:f._apply_action(i,0)
	var before:=skills(f)
	var n:=0
	for i in 18:
		var coins:=f.coins-f.bills.wages
		var amount:=f.item_count("tomato")
		f.sleep_until_morning()
		n+=h.harvested
		check(coins-f.coins+f.bills.wages==h.paid*h.WAGE and h.paid<=h.LIMIT,"wages capped")
		check(f.item_count("tomato")>=amount+h.harvested and h.paid==h.harvested+h.watered,"harvest reaches bag")
		if f.weather_name()=="Rain":check(h.watered==0,"no charge for rain")
		check(f.fields.water==0 and f.item_count("feed")==3,"well buckets and opt-out coop")
		roundtrip(f,"crop "+str(f.day))
		if n==12:break
	check(n==12 and f.fields.expanded and f.crop_states[0]==f.CropState.EMPTY,"three genuine harvest rounds")
	check(skills(f)==before,"no farming XP or stamina cost")
	f=single()
	f.household.hired=true
	f.household.tasks=4
	f._apply_action(0,0)
	f._initial_water(0)
	f.add_item("carrot",f.MAX_ITEM_COUNT)
	for i in 6:f.sleep_until_morning()
	check(f.crop_states[0]==f.CropState.RIPE and f.household.issues==h.BAG and f.coins==5000,"full bag does not destroy ripe crop")

func family_work()->void:
	var f:=married()
	var h=f.household
	h.set_family(f,true)
	f.day=119
	f.sleep_until_morning()
	check(h.fed==1 and h.child_mask==0 and f.coins==5000,"spouse, baby not working")
	f.sleep_until_morning()
	check(h.child_mask==1 and h.eggs>=2 and h.fed==1 and f.family.help_kind=="chores","28 days carries eggs")
	var before:=f.snapshot()
	f.family.help_farm(f,"forage")
	check(f.snapshot()==before,"no manual double dip")
	roundtrip(f,"family chores")
	f.day=177
	f.family.welcome(f,"마루")
	f.day=428
	f.sleep_until_morning()
	check(f.party.adult(f,0) and h.busy(f,0) and f.party.reason(f,0)!="","adult worker cannot hunt today")
	h.set_family(f,false)
	f.sleep_until_morning()
	f.party.choose(f,0)
	check(f.party.member==0,"adult chose hunting")
	h.set_family(f,true)
	f.add_item("feed",1)
	f._housing_set_member(12,0,f.CowState.READY,0.0)
	f.sleep_until_morning()
	check(h.busy(f,1) and not h.busy(f,0),"other sibling carries eggs")
	roundtrip(f,"mixed party and family")
	h.set_family(f,false)
	f.sleep_until_morning()
	f.family.help_farm(f,"forage")
	check(h.busy(f,1) and not h.busy(f,0),"manual F2 participation mask")
	roundtrip(f,"manual F2")
	f.party.choose(f,-1)
	f.sleep_until_morning()
	f.party.choose(f,0)
	f.party.assist(f)
	f.party.choose(f,-1)
	f.family.help_farm(f,"forage")
	check(h.child_mask==2 and f.party.used_day[0]==f.day,"hunter stays excluded after dismissal")
	roundtrip(f,"hunter after dismissal")

func long_route()->void:
	# Controlled supplies isolate the labour budget from sales volatility.
	var f:=married()
	f.add_item("carrot_seed",1600)
	f.add_item("feed",1100)
	f.coins=300000
	var h=f.household
	h.hired=true
	h.family_on=true
	var total_paid:=0
	var total_free:=0
	var eggs:=0
	var feed_used:=0
	var carrots:=0
	while f.day<1120:
		if f.day==177:f.family.welcome(f,"마루")
		if f.day%17==0:h.family_on=not h.family_on
		if f.day%19==0:
			if f.party.member>=0:f.party.choose(f,-1)
			else:f.party.choose(f,f.day%2)
		for i in 4:
			if f.crop_states[i]==f.CropState.EMPTY:f._apply_action(i,0)
		f.sleep_until_morning()
		total_paid+=h.paid
		total_free+=h.completed()-h.paid
		eggs+=h.eggs
		feed_used+=h.fed
		carrots+=h.harvested
		check(f.coins==300000-f.bills.total_paid and f.bills.wage_billed+f.bills.wages==total_paid*h.WAGE and h.paid<=h.LIMIT,"daily labour ledger")
		check(not h.busy(f,f.party.member) and f.item_count("egg")==eggs and f.item_count("feed")==1103-feed_used,"daily produce and attendance")
		if f.day%28==0:roundtrip(f,"anniversary "+str(f.day))
	check(total_paid>0 and total_free>0 and feed_used>900 and carrots>800 and f.item_count("carrot")>=carrots,"ten-year mixed household")
	check(f.day==1120 and f.family.child_stage(f,1)=="성인","both children grown")
	print("Year ten household: ",total_free," family chores, ",total_paid," paid tasks, ",eggs," eggs, ",carrots," beds")
	var automated:=single()
	automated.household.tasks=12
	automated.household.hired=true
	automated.add_item("irrigator",1)
	automated.tool_grade=3
	automated.auto_reap=true
	for i in 4:automated._apply_action(i,0)
	for i in 6:automated.sleep_until_morning()
	check(automated.coins==5000 and automated.item_count("carrot")>=4,"never bill for machine harvest or irrigation")
	roundtrip(automated,"automated")

func key(board:Board,k:int)->void:
	var event:=InputEventKey.new()
	event.keycode=k
	event.pressed=true
	board.handle(event)

func ui()->void:
	var host:=Host.new()
	host.state=single()
	var h=host.state.household
	var panel:=Board.new()
	root.add_child(host)
	host.add_child(panel)
	panel.setup(host)
	panel.open_board()
	key(panel,KEY_2)
	check(panel.confirming and not h.hired,"explicit consent")
	key(panel,KEY_ESCAPE)
	check(panel.visible and not panel.confirming and not h.hired,"cancel beforehand")
	key(panel,KEY_2)
	key(panel,KEY_ENTER)
	check(h.hired and not panel.confirming,"hire after confirmation")
	key(panel,KEY_3)
	key(panel,KEY_4)
	check(h.reserve==2000 and h.tasks==14,"reserve and task choices")
	key(panel,KEY_2)
	check(not h.hired,"immediate opt out")
	host.state=married()
	host.state.day=440
	key(panel,KEY_1)
	key(panel,KEY_8)
	check(host.state.household.family_on and host.state.party.member==0,"household board party button")
	key(panel,KEY_8)
	key(panel,KEY_F4)
	check(not panel.visible and host.state.party.member==-1,"dismiss and close")
	var f=host.state
	panel.open_board()
	f.sleep_until_morning()
	f.sleep_until_morning()
	check(f.household.busy(f,0),"adult assigned at dawn")
	key(panel,KEY_8)
	check(f.household.tomorrow==0 and f.party.member==-1,"schedule hunt without starting today")
	key(panel,KEY_8)
	check(f.household.tomorrow==-1,"cancel tomorrow")
	key(panel,KEY_8)
	roundtrip(f,"tomorrow")
	var g:=Farm.new()
	check(g.restore(f.snapshot()),"load booking")
	var bad:Dictionary=f.snapshot()
	bad.household.tomorrow=1
	check(not g.restore(bad) and g.snapshot()==f.snapshot(),"reject missing sibling")
	g.sleep_until_morning()
	check(g.party.member==0 and g.household.tomorrow==-1 and not g.household.busy(g,0) and g.household.family_on,"party before chores")
	roundtrip(g,"next morning")
	host.free()

func _initialize()->void:
	run.call_deferred()

func run()->void:
	replant()
	staff()
	crops()
	family_work()
	long_route()
	ui()
	print("HOUSEHOLD ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func replant()->void:
	var f:=single()
	var h=f.household
	f.select_crop("springbell")
	h.toggle_seed(f)
	check(h.sow=="","never delegate rare seeds")
	f.select_crop("potato")
	h.toggle_seed(f)
	f.select_crop("carrot")
	f.add_item("potato_seed",5)
	f.add_item("irrigator",1)
	h.hired=true
	h.tasks=4
	var saved:=skills(f)
	var quantity:=f.item_count("potato_seed")
	f.sleep_until_morning()
	check(h.sown==4 and f.item_count("potato_seed")==quantity-4 and f.selected_crop=="carrot" and f.crop_ids.count("potato")==4,"pinned seed, four beds, equipped crop stays")
	check(h.paid==4 and f.coins==5000 and f.bills.wages==260 and saved==skills(f),"worker pay and no borrowed experience")
	roundtrip(f,"after sowing")
	var data:=f.snapshot()
	for pair in [["sow","bad"],["sow","egg"],["sow","moonroot"],["sown",5],["sown",0.4]]:
		var bad:=data.duplicate(true)
		bad.household[pair[0]]=pair[1]
		check(not f.restore(bad) and f.snapshot()==data,"reject invalid sowing data "+str(pair))
	for i in 7:
		f.sleep_until_morning()
		if h.harvested>0:break
	check(h.harvested==4 and h.sown==0 and f.item_count("potato")>=4,"harvest first when the crew is full")
	f.sleep_until_morning()
	check(h.sown==mini(quantity-4,4) and f.item_count("potato_seed")==maxi(0,quantity-8),"replant only available seeds")
	h.toggle_seed(f)
	roundtrip(f,"keep today's record after disabling")
	var b:=single()
	b.select_crop("potato")
	b.household.toggle_seed(b)
	b.household.tasks=0
	b.household.hired=true
	b.add_item("potato_seed",5)
	b.day=57
	b.sleep_until_morning()
	check(b.coins==5000 and b.household.paid==0 and b.household.seed_hint(b)!="","out of season seed blocked at no pay")
