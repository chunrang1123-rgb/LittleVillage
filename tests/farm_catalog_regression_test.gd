extends SceneTree
const Farm=preload("res://scripts/game_state.gd")
const Diary=preload("res://scripts/homestead_year.gd")
const STORE:=4
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	check(Diary._plot_count(f)==4 and "1번" in Diary._sow(f),"starter fields")
	for i in 4:
		f.use_tool("seed",i)
	check("우물" in Diary.chore(f),"empty can")
	f.fields.fill(f)
	for i in 4:
		f.use_tool("water",i)
	f.add_item("carrot_seed",5)
	check(Diary._sow(f)=="" and "5번" not in Diary.chore(f),"no fifth plot yet")
	f.remove_item("carrot_seed",5)
	f.coins=120000+16000 # purchase money plus eight months of living costs
	check("씨앗 상점" not in Diary.chore(f),"no shopping for unopened land")
	while f.day<5:f.sleep_until_morning()
	f.use_tool("sickle",0)
	f.add_item("carrot_seed",2)
	f.use_tool("seed",0)
	f.fields.plant(f,Vector2(123,450),0)
	check(Diary._plot_count(f)==5 and "5번" in Diary._sow(f),"newly tilled field")
	f.use_tool("seed",21)
	check(Diary._sow(f)=="","no sixth plot yet")
	check(Diary._plot_count(Farm.new())==12,"classic farm still uses all plots")

	f.add_item("fruit_sapling",1)
	f.fields.plant(f,Vector2(219,450),3)
	while f.day<29:f.sleep_until_morning()
	f.fields.harvest(f,1)
	while f.day<57:f.sleep_until_morning()
	f.fields.harvest(f,0)
	f.fields.harvest(f,2)
	while f.day<218:f.sleep_until_morning()
	for i in 8:
		f.coop.act(f,STORE)
		if i<7:f.sleep_until_morning()
	check(f.bills.closed==8 and f.bills.total_paid>0 and f.bills.arrears==0,"fully funded household charges")
	f.coop.upgrade(f,STORE)
	f.coop.shop.hire(f,0)
	check(f.coop.stage(STORE)==1 and f.coop.shop.staff==[0],"real shop and crop worker")
	var rows:={}
	for row in f.coop.shop.goods(f):
		rows[row.id]=row
	for id in Farm.FRUIT_PRICES:
		check(rows.has(id),"fruit on shelf "+id)
		if not rows.has(id):continue
		var row:Dictionary=rows[id]
		check(row.label==Farm.FieldPlan.NAMES[Farm.FieldPlan.SPECIES.find(id)] and row.category==0 and row.bonus and row.qty==2,"name, stock and staff "+id)
		var unit:int=f.sale_prices()[id]
		check(row.base==unit and f.base_prices()[id]==Farm.FRUIT_PRICES[id],"today's quote and stable base "+id)
		var base:int=unit*2
		var q:Dictionary=f.coop.shop.list_goods(f,{id:2})
		check(q.ok and q.base==base and q.net==roundi(base*1.55)-roundi(base*.1) and f.item_count(id)==0,"consign "+id)
		var loaded:=Farm.new()
		var data=JSON.parse_string(JSON.stringify(f.snapshot()))
		if not loaded.restore(data):
			check(false,"restore "+id)
			continue
		f=loaded
		check(f.coop.shop.basket=={id:2} and f.coop.shop.receipt(f).net==q.net,"receipt after reload "+id)
		var before:=f.coins
		f.tick(q.minutes / Farm.GAME_MINUTES_PER_SECOND)
		f.coop.act(f,STORE)
		f.coop.act(f,STORE)
		check(f.coins==before+q.net and f.coop.shop.basket.is_empty(),"single payout "+id)
	check(not f.coop.shop.list_goods(f,{"fruit_sapling":1}).ok,"sapling stays out")
	print("FARM CATALOG ",checks," checks, ",failures," failures")
	quit(int(failures>0))
