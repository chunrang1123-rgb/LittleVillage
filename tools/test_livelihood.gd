extends SceneTree
## Ten independent seasonal planting trials per variety and treatment.
## Inputs (seeds, cash, wood, feed) are fixtures, not economic playthroughs.
## The orchard and woodcutting schedule runs continuously for 1,120 days.
const Farm=preload("res://scripts/game_state.gd")
var failures:=0
var checks:=0
var plants:=0
var harvests:=0
var cycles:=0
var trees:=0

func expect(ok:bool,label:String):
	checks+=1
	if not ok:
		if failures<8:printerr("FAIL ",label)
		failures+=1

func _initialize():
	seed(35123)
	for id in Farm.CROPS:
		var totals:=[0,0]
		for y in 10:
			for care in 2:totals[care]+=crop(id,y,care)
		expect(totals[1]>=totals[0],"daily care "+id)
		print("CROP ",id," minimal=",totals[0]," tended=",totals[1])
	for animal in Farm.Housing.PRICES:
		for season in 4:herd(animal,season)
	orchard()
	enterprise()
	print("LIVELIHOOD checks=",checks," failures=",failures," plants=",plants," harvests=",harvests," livestock=",cycles," timber=",trees)
	quit(int(failures>0))

func crop(id:String,y:int,care:int)->int:
	var f:=Farm.new()
	f.start_farm()
	var spec:Dictionary=Farm.CROPS[id]
	f.day=112*y+28*Farm.SEASONS.find(spec.seasons[y%spec.seasons.size()])+1+y%7
	f.select_crop(id)
	f.fields.fill(f)
	f.add_item(spec.seed,1)
	var start:=f.day
	f.perform_action(0)
	plants+=1
	var count:=0
	var expected:int=spec.get("harvests",1)
	for d in 22:
		if f.harvest_ready(0):
			f.perform_action(0)
			count+=1
			harvests+=1
			if count==expected:break
		if f.crop_states[0]==Farm.CropState.PLANTED or (care==1 and f.crop_needs_care(0)):
			if f.fields.water==0:f.fields.fill(f)
			f.perform_action(0)
		f.sleep_until_morning()
	expect(count==expected and f.item_count(id)>=expected and f.crop_states[0]==Farm.CropState.EMPTY,id+" full harvest")
	expect(f.day-start==spec.grow_days+(expected-1)*spec.get("regrow_days",0),id+" growth")
	expect(f.item_count(id)*spec.price>spec.seed_price,id+" pays for seeds")
	return f.item_count(id)

func herd(i:int,s:int):
	var f:=Farm.new()
	f.start_farm()
	f.day=1+s*28
	f.coins=90000
	f.add_item("wood",50)
	f.add_item("feed",60)
	var group:String=Farm.Housing.group_for(i)
	f.housing_build(group)
	f.housing_buy(i)
	expect(f.animal_count(i)==1,"entry")
	var spec:Dictionary=f._housing_production_spec(i)
	var price:int=f.sale_prices()[spec.product]
	for day in 28:
		var before:int=f.item_count("feed")
		f.housing_feed(i)
		f.housing_feed(i)
		expect(f.item_count("feed")==before-spec.feed,"feed debited once")
		f.sleep_until_morning()
		var stock:int=f.item_count(spec.product)
		f.housing_collect(i)
		var delta:int=f.item_count(spec.product)-stock
		expect(delta>=spec["yield"] and price*delta>=170*spec.feed,"viable initial production "+str(i))
		f.housing_collect(i)
		expect(f.item_count(spec.product)==stock+delta,"no duplicate harvest")
		cycles+=1
	var clone:=Farm.new()
	expect(clone.restore(f.snapshot()),"barn save")

func orchard():
	var f:=Farm.new()
	f.start_farm()
	f.fields.expanded=true
	f.add_item("fruit_sapling",1)
	f.fields.plant(f,Vector2(75,450),3)
	expect(f.fields.trees.size()==3,"third fruit tree")
	var fruit:=[0,0,0]
	for day in 1120:
		for i in f.fields.trees.size():
			if not f.fields.ready(f,f.fields.trees[i]):continue
			f.fields.harvest(f,i)
			fruit[i]+=1
			expect(not f.fields.ready(f,f.fields.trees[i]),"no duplicate fruit")
		if not f.fields.wild.is_empty():
			var at:Vector2=f.fields.wild[0]
			var wood:int=f.item_count("wood")
			f.fields.chop(f,at)
			f.fields.chop(f,at)
			expect(f.item_count("wood")>wood and not f.fields.wild.has(at),"one tree per position")
			trees+=1
		f.sleep_until_morning()
	expect(fruit==[40,40,40],"seasonal fruit "+str(fruit))
	print("ORCHARD ",fruit)

func enterprise():
	var f:=Farm.new()
	f.coins=200000
	f.day=162
	f.add_item("wood",30)
	f.add_item("iron",6)
	for i in 8:
		for where in [4,5]:f.coop.act(f,where)
		f.sleep_until_morning()
	for where in [4,5]:f.coop.upgrade(f,where)
	var shop=f.coop.shop
	shop.hire(f,1)
	for id in f.TrailFood.BASIC+f.TrailFood.RARE:
		f.add_item(id,1)
		expect(shop.goods(f).size()==1,"local goods mounted")
		var lot:={}
		lot[id]=1
		var q:Dictionary=shop.list_goods(f,lot)
		expect(q.ok and q.net>f.sale_prices()[id],"specialist retail "+id)
		var replace:=Farm.new()
		expect(replace.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"consignment carryover "+id)
		f.sleep_until_morning()
		f.coop.act(f,4)
	for i in 3:
		f.coop.act(f,5)
		f.coop.upgrade(f,5)
		f.sleep_until_morning()
	f.day=225
	var field=f.coop.field
	for cycle in 6:
		f.council.levels[0]=maxi(0,cycle-2)
		var r:Dictionary=field.info(f)
		var old:=f.coins
		field.act(f)
		expect(old-f.coins==r.seeds+r.rent and r.rent==[0,800,2640,2376,2112,1848][cycle],"rental")
		for n in 7:f.sleep_until_morning()
		var paid:int=f.coins
		field.act(f,r.tier==3)
		expect(f.coins==paid+(r.delivery if r.tier==3 else 0) and field.cycles==cycle+1,"delivery")
