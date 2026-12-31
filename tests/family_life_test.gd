extends SceneTree

const Farm = preload("res://scripts/game_state.gd")
const Family = preload("res://scripts/family_life.gd")
const Store = preload("res://scripts/save_store.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if ok: return
	failures+=1
	if failures<=20: printerr("FAIL ",label)

func reload_row(farm:Farm,label:String)->void:
	# JSON on disk reads integral scalars as floats.
	var copy:=Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(farm.snapshot(),"",true,true))) and copy.snapshot()==farm.snapshot(),label+" roundtrip")

func meet(farm:Farm,i:int)->void:
	var f:=farm.family
	var item:String=Family.PEOPLE[i].likes[0]
	farm.add_item(item,20)
	for d in range(1,9):
		farm.day=d
		check(f.reason(farm,i,"talk")=="" and f.reason(farm,i,"gift",item)=="","meet active")
		var n:=farm.item_count(item)
		f.talk(farm,i)
		f.gift(farm,i,item)
		check(f.points(i)==d*5 and farm.item_count(item)==n-1,"talk and preferred gift")
		f.talk(farm,i)
		f.gift(farm,i,item)
		check(f.points(i)==d*5 and farm.item_count(item)==n-1,"daily locks")
		check(f.reason(farm,i,"confess")!="","memory required")
	check(f.stage(i)=="단짝" and f.story_text(i,0)=="","hidden memory")
	var heard:=f.story(farm,i)
	check(heard==f.story_text(i,0) and heard!="" and f.stories(i)==1,"story unlock")
	f.story(farm,i)
	check(f.stories(i)==1 and f.story_text(i,1)=="","second memory locked")
	f.confess(farm,i)
	check(f.partner==i and f.spouse==-1 and f.proposed==-1 and f.stage(i)=="연인","consent")
	check(f.reason(farm,i,"date")!="","first outing on next day")

func marry(i:int)->Farm:
	var farm:=Farm.new()
	var f:=farm.family
	var other:=(i+1)%6
	var item:String=Family.PEOPLE[i].likes[0]
	meet(farm,i)
	for d in range(9,20):
		farm.day=d
		f.talk(farm,i)
		f.gift(farm,i,item)
		if d in [9,11,13]:
			var n:=f.dates(i)
			f.date(farm,i)
			f.date(farm,i)
			check(f.dates(i)==n+1,"one date/day")
		check(f.reason(farm,i,"propose")!="","no rushed engagement")
		f.story(farm,i)
		f.talk(farm,other)
		f.confess(farm,other)
		check(f.partner==i and f.dates(other)==0,"exclusive courtship")
	check(f.points(i)==100 and f.dates(i)==3 and f.stories(i)==2 and f.points(other)==22,"other friendships and cap")
	var before:=farm.snapshot()
	f.gift(farm,i,item)
	f.wedding(farm,i)
	f.propose(farm,i)
	check(before==farm.snapshot(),"max gift, early proposal and no sudden marriage")
	reload_row(farm,"dating")
	farm.day=63
	check("1일 남았어요" in f.reason(farm,i,"propose"), "full 56 days of courtship")
	farm.day=64
	f.propose(farm,i)
	check(f.proposed==i and f.stage(i)=="약혼" and f.spouse==-1,"proposal")
	check(f.reason(farm,i,"wedding")!="","ceremony must be separate")
	reload_row(farm,"engaged")
	farm.day=65
	check(f.wedding(farm,i)==Family.PEOPLE[i].vow and f.stage(i)=="부부","ceremony")
	check(f.partner==-1 and f.proposed==-1 and f.spouse==i and f.married_day==farm.day,"spouse")
	before=farm.snapshot()
	f.part(farm,i)
	f.propose(farm,other)
	f.wedding(farm,other)
	f.welcome(farm,"하늘")
	check(farm.snapshot()==before,"marriage exclusivity and family timing")
	f.date(farm,i)
	check(f.dates(i)==4,"married dates")
	reload_row(farm,"newlyweds")
	return farm

func children_and_help(farm:Farm)->void:
	var f:=farm.family
	var i:=f.spouse
	farm.day=66
	check(farm.weather_name()=="Rain" and f.reason(farm,i,"help_farm","water")!="","no dry beds")
	var before:=farm.snapshot()
	f.help_farm(farm,"water")
	f.help_farm(farm,"rest")
	f.help_farm(farm,"unknown")
	check(farm.snapshot()==before,"invalid household work free to retry")
	farm.sleep_until_morning()
	for j in range(4): farm.perform_action(j)
	var coins:=farm.coins
	var stamina:=farm.vitals.stamina
	check(farm.crop_states.count(Farm.CropState.PLANTED)==4,"four dry beds")
	f.help_farm(farm,"water")
	check(farm.crop_states.count(Farm.CropState.WATERED)==3 and farm.coins==coins and farm.vitals.stamina==stamina,"spouse watering")
	check(f.help_day==farm.day and f.help_kind=="water","visible activity")
	before=farm.snapshot()
	f.help_farm(farm,"rest")
	f.help_farm(farm,"forage")
	check(farm.snapshot()==before,"one family activity per day")
	reload_row(farm,"family water")
	farm.sleep_until_morning()
	f.help_farm(farm,"water")
	check(farm.crop_care.plots[0].count==2 and farm.crop_care.plots[0].last==farm.day,"daily watering existing growth")
	farm.sleep_until_morning()
	var item:=farm.hillside_id()
	var count:=farm.item_count(item)
	f.help_farm(farm,"forage")
	check(farm.item_count(item)==count+1 and f.help_kind=="forage" and farm.hillside_ready(),"farm edge basket independent of outing")
	farm.day=92
	f.welcome(farm,"하늘")
	check(f.children.is_empty(),"first child not yet")
	farm.day=93
	f.welcome(farm,"")
	check(f.children.is_empty(),"unknown name blocked")
	f.welcome(farm,"하늘")
	check(f.child_stage(farm,0)=="아기" and f.helpers(farm)==0,"baby")
	reload_row(farm,"baby")
	farm.day=107
	check(f.child_stage(farm,0)=="유아" and f.helpers(farm)==0,"toddler")
	farm.day=176
	f.welcome(farm,"나래")
	check(f.children.size()==1,"sibling gap")
	farm.day=177
	f.welcome(farm,"하늘")
	check(f.children.size()==1,"names unique")
	f.welcome(farm,"나래")
	check(f.child_stage(farm,0)=="어린이" and f.helpers(farm)==1 and f.child_stage(farm,1)=="아기","siblings")
	farm.vitals.spend(45,9)
	stamina=farm.vitals.stamina
	var mana:=farm.vitals.mana
	f.help_farm(farm,"rest")
	check(farm.vitals.stamina==stamina+20 and farm.vitals.mana==mana+5,"older child joins rest")
	reload_row(farm,"siblings")
	farm.day=225
	f.welcome(farm,"마루")
	check(f.children.size()==2 and f.helpers(farm)==2,"household limit")
	# Watch both children help an extra row each on a fresh garden.
	var garden:=Farm.new()
	garden.day=225
	check(garden.family.restore(f.snapshot(),garden.day),"family checkpoint")
	garden.add_item("carrot_seed",1)
	for j in 5:
		if j==4: garden.perform_action(Farm.plot_target(j))
		garden.perform_action(Farm.plot_target(j))
	var line:=garden.family.help_farm(garden,"water")
	check(garden.crop_states.count(Farm.CropState.WATERED)==5 and "하늘" in line and "나래" in line,"two children participate")
	reload_row(garden,"all household work")

func older_family(farm:Farm)->void:
	# A pre-0.3.5 couple got engaged after 14 days, then had children
	# 14 and 42 days after the wedding. Both must load with no new fields.
	var old:=Farm.new()
	old.day=94
	var data:=farm.family.snapshot()
	data.proposal_day=22
	data.married_day=23
	data.help_day=0
	data.help_kind=""
	data.children=[{"name":"하늘","born":37},{"name":"나래","born":65}]
	data.bonds[data.spouse].date=23
	var save:=old.snapshot()
	save.family=data
	check(old.restore(save) and old.family.helpers(old)==2, "older siblings preserved")
	reload_row(old,"legacy family with two children")
	data.children=[]
	data.partner=data.spouse
	data.spouse=-1
	data.married_day=0
	data.dates=3
	data.bonds[data.partner].date=13
	data.bonds[data.partner].dates=3
	save.family=data
	check(old.restore(save) and old.family.proposed==data.partner,"older engagement preserved")
	old.family.wedding(old,data.partner)
	check(old.family.spouse==data.partner,"older proposal may proceed")
	reload_row(old,"legacy engagement to wedding")

func partition()->void:
	var farm:=Farm.new()
	meet(farm,0)
	var f:=farm.family
	farm.day=9
	f.date(farm,0)
	f.part(farm,0)
	check(f.partner==-1 and f.dates(0)==0 and f.reason(farm,0,"confess")!="" and f.stories(0)==1,"separation preserves memory")
	reload_row(farm,"separation")
	farm.day=10
	f.confess(farm,0)
	check(f.dating_day==10 and f.dates(0)==0,"new courtship")
	reload_row(farm,"new courtship")
	farm.day=11
	f.date(farm,0)
	reload_row(farm,"new outing")

func corrupt(farm:Farm)->void:
	var before:=farm.snapshot()
	var pure:Dictionary=before.family
	for key in pure:
		var bad:=before.duplicate(true)
		bad.family.erase(key)
		check(not farm.restore(bad) and farm.snapshot()==before,"missing field "+str(key))
	for bad in [null,12,{},false,{"bonds":[]},[]]:
		var damaged:=before.duplicate(true)
		damaged.family=bad
		check(not farm.restore(damaged) and farm.snapshot()==before,"wrong shape")
	for row in [["partner",1],["spouse",7],["spouse",0.5],["spouse",true],["dates",-1],["dates",999],["parted",8],
		["proposal_day",10],["dating_day",51],["married_day",22],["help_day",farm.day+1],["help_kind","xx"],
		["children",[{"name":"마루","born":24}]],["children",[{"name":"A","born":93}]],
		["children",[{"name":"마루","born":93},{"name":"마루","born":121}]],["children",[{"name":"마루","born":93},{"name":"나래","born":120}]],
		["children",[{"name":"마루","born":93},{"name":"나래","born":121},{"name":"하늘","born":149}]]]:
		var bad:=before.duplicate(true)
		bad.family[row[0]]=row[1]
		check(not farm.restore(bad) and farm.snapshot()==before,"invalid field "+str(row))
	for row in [["talks",999],["talk",false],["gift",0],["date",1],["stories",1],["stories",3],["gifts",NAN]]:
		var bad:=before.duplicate(true)
		bad.family.bonds[farm.family.spouse][row[0]]=row[1]
		check(not farm.restore(bad) and farm.snapshot()==before,"invalid ledger "+str(row))
	var old:=Farm.new().snapshot()
	check(not old.has("family") and farm.restore(old) and farm.snapshot()==old and farm.family.empty(),"v028 and no stale family")

func conversation_only()->void:
	# No paid item, upgrade or gift is necessary to raise a family.
	var farm:=Farm.new()
	var f:=farm.family
	var initial:=farm.snapshot()
	for d in range(1,21):
		f.talk(farm,4)
		if d==10: f.story(farm,4)
		if d<20: farm.sleep_until_morning()
	f.confess(farm,4)
	check(f.partner==4 and f.points(4)==40,"friendship grows with conversation alone")
	for d in range(21,77):
		farm.sleep_until_morning()
		f.talk(farm,4)
		f.date(farm,4)
		if d==24: f.story(farm,4)
	check(f.points(4)==100 and f.stories(4)==2,"memories without gifts")
	f.propose(farm,4)
	farm.sleep_until_morning()
	f.wedding(farm,4)
	check(f.spouse==4 and f.married_day==77 and farm.coins==initial.coins and farm.snapshot().inventory==initial.inventory,"no gift or fee required")
	farm.day=105
	f.welcome(farm,"온유")
	farm.day=119
	check("첫걸음" in f.talk(farm,4),"toddler family talk")
	farm.day=133
	check("물뿌리개" in f.talk(farm,4),"older child family talk")
	farm.day=189
	check("결혼기념일" in f.talk(farm,4),"anniversary")
	farm.day=217
	check("생일" in f.talk(farm,4),"birthday")
	reload_row(farm,"second year household")
	var item:=farm.hillside_id()
	farm.add_item(item,Farm.MAX_ITEM_COUNT)
	var before:=farm.snapshot()
	f.help_farm(farm,"forage")
	check(farm.snapshot()==before,"cannot lose family day when inventory stack is full")
	farm.remove_item(item,1)
	f.help_farm(farm,"forage")
	check(farm.item_count(item)==Farm.MAX_ITEM_COUNT and f.help_day==217,"retry with room")

func _initialize()->void:
	var farm:=Farm.new()
	var before:=farm.snapshot()
	for bad in [-100,-1,6,100]:
		farm.family.talk(farm,bad)
		farm.family.gift(farm,bad,"rice_ball")
		farm.family.confess(farm,bad)
		farm.family.date(farm,bad)
	farm.family.gift(farm,0,"wood")
	farm.family.gift(farm,0,"potato")
	farm.family.help_farm(farm,"forage")
	farm.family.welcome(farm,"하늘")
	check(farm.snapshot()==before,"invalid actions cannot alter any item")
	for i in Family.PEOPLE.size():
		var p:Dictionary=Family.PEOPLE[i]
		check(p.age>=18 and p.gifts.size()==p.likes.size(),"adult resident and matching gifts")
		for slot in p.likes.size():
			var key:String=p.likes[slot]
			var food:Dictionary=Farm.CROPS.get(key,Farm.FOODS.get(key,Farm.Kitchen.RECIPES.get(key,{})))
			check(food.get("label","표고버섯" if key=="shiitake" else "")==p.gifts[slot],"known gift "+key)
		farm=marry(i)
	older_family(farm)
	children_and_help(farm)
	var path:="user://family_life_%d_%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
	check(Store.save_game(farm,Vector2(120,218),path)=="","save")
	var loaded:=Farm.new()
	check(Store.load_game(loaded,path).ok and loaded.snapshot()==farm.snapshot(),"disk reload")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	corrupt(farm)
	partition()
	conversation_only()
	print("FAMILY LIFE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
