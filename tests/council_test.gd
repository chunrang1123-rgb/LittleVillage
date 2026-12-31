extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Rest=preload("res://scripts/rest_timer.gd")
var n:=0
var bad:=0

func expect(ok:bool,msg:String):
	n+=1
	if not ok:
		bad+=1
		printerr("FAIL ",msg)

func no_change(f:Farm,id:String):
	var old:=f.snapshot()
	f.council.act(f,id)
	expect(old==f.snapshot(),"invalid action changed save "+id)

func date(f:Farm,d:int):
	f.day=d
	f.minute_of_day=600
	f.vitals.refill()

func _initialize():
	var f:=Farm.new()
	var old:=f.snapshot()
	expect(not old.has("council") and f.restore(old),"older save")
	var c=f.council
	date(f,112)
	no_change(f,"join")
	expect(not c.greet("farmer",112) and c.empty(),"old introduction")
	date(f,113)
	f.minute_of_day=539
	no_change(f,"join")
	f.minute_of_day=1080
	no_change(f,"join")
	f.minute_of_day=540
	f.coins=120000
	no_change(f,"vote")
	no_change(f,"plan0")
	no_change(f,"work0")
	c.act(f,"join")
	no_change(f,"join")
	no_change(f,"work2")
	no_change(f,"work3")
	c.act(f,"work1")
	expect(f.coins==119800 and c.funds==120 and f.minute_of_day==600 and c.service()==1,"service and public budget")
	no_change(f,"work0")
	date(f,119)
	no_change(f,"work0")
	date(f,120)
	f.add_item("wood",2)
	c.act(f,"work3")
	expect(c.service()==2 and f.item_count("wood")==0,"timber")
	for week in range(2,16):
		date(f,113+week*7)
		c.act(f,"work0" if week%2==0 else "work1")
	date(f,323)
	no_change(f,"vote")
	for d in range(323,327):
		date(f,d)
		for person in c.RESIDENTS:
			c.greet(person,d)
			expect(not c.greet(person,d),"duplicate greeting")
	date(f,327)
	f.coins=0
	no_change(f,"vote")
	f.coins=120000
	c.act(f,"work0")
	var votes:int=c.info(f).votes
	var cash:=f.coins
	var budget:int=c.funds
	c.act(f,"vote")
	expect(votes>=16 and c.result==votes and c.chief(f.day) and c.funds==budget+9600,"win with contacts")
	no_change(f,"vote")
	var suggested:int=c.request(f.day)
	var cost:int=c.cost(suggested,f.day)
	c.act(f,"plan"+str(suggested))
	expect(f.coins==cash and c.total()==1 and cost==1920 and c.funds==budget+9600-cost,"resident discount, personal wallet untouched")
	for i in 4:no_change(f,"plan"+str(i))
	expect(c.chief(546) and not c.chief(547),"two-year boundary")
	var valid:=f.snapshot()
	var g:=Farm.new()
	expect(g.restore(JSON.parse_string(JSON.stringify(valid))) and g.snapshot()==valid,"ledger JSON")
	for change in [["joined",112],["funds",99999],["result",32],["last_service",400],["wins",2],["counts",[0,0,-1,4]],["talks",{"invented":[1,123]}],["last_project",0],["levels",[4,0,0,0]],["events",2],["honors",320],["history",["a\nb"]]]:
		var corrupted:=valid.duplicate(true)
		corrupted.council[change[0]]=change[1]
		expect(not g.restore(corrupted) and g.snapshot()==valid,"atomic rejection "+change[0])
	date(f,547)
	no_change(f,"plan1")
	expect(c.total()==1 and c.rank(f.day)=="전임 이장","completed works persist")
	check_effects()
	print("COUNCIL ",n," checks, ",bad," failures")
	quit(int(bad>0))

func check_effects():
	var f:=Farm.new()
	f.start_farm()
	f.fields.fill(f)
	var water:int=f.fields.water
	for i in 4:f.perform_action(i)
	while true:
		f.day+=1
		if f.weather_name()!="Rain":break
	f.council.levels[0]=1
	f._rain_on_day_change(f.day-1)
	expect(f.crop_states.count(Farm.CropState.WATERED)==2 and f.fields.water==water,"partial automatic irrigation")
	f.council.levels[0]=3
	f._rain_on_day_change(f.day-1)
	expect(f.crop_states.count(Farm.CropState.WATERED)==4,"farms share a waterway")
	for i in 4:
		date(f,5+28*i)
		while f.day%5!=0:f.day+=1
		var id:String=f.TrailFood.BASIC[i]
		f.add_item(id,1)
		f.council.levels[1]=i
		var cash:=f.coins
		var price:=roundi(f.sale_prices()[id]*(130+i*3)/100.0)
		f.stall_sell(id,1)
		expect(f.coins==cash+price and f.item_count(id)==0 and not f.stall_prices().has("dragon_core"),"seasonal market "+id)
		f.council.levels[2]=i
		f.vitals.spend(30)
		var stamina:int=f.vitals.stamina
		Rest.take(f,"bench")
		expect(f.vitals.stamina-stamina==6+i*2 and f.minute_of_day==610,"rest time and benefit")
		f.council.levels[3]=i
		expect(f.forage_cost()==3-i,"forest work")
