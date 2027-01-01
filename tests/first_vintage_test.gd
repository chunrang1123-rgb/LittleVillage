extends SceneTree
## Start with the actual household inventory. Travel to the mart is skipped,
## but orders go through its buy/sell controls and proximity checks.
const Game=preload("res://scripts/game_state.gd")
const Town=preload("res://scripts/region_map.gd")
var f=Game.new()
var town=Town.new()
var checks:=0
var failures:=0
var nights:=0
var lots:=0
var total_sales:=0
var total_seeds:=0
var carrot_count:=0
var watered:=0
var visits:=0

func _initialize()->void:run.call_deferred()

func check(ok:bool,why:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		if failures<=8:printerr("FAIL day ",f.day," ",why)
	return ok

func tap(key:int)->void:
	var ev:=InputEventKey.new()
	ev.keycode=key
	ev.pressed=true
	root.push_input(ev,true)
	ev.pressed=false
	root.push_input(ev,true)

func market(id:String,n:int,sell:bool)->void:
	town.open_region(f,"village")
	town.avatar=town.SHOPS[0][1]
	tap(KEY_E)
	var t=town.trade
	check(t.active(town) and town.serves(f,["seeds"]),"standing at mart")
	if sell:tap(KEY_TAB)
	var index:int=t.stock(town).find(id)
	if not check(index>=0,"mart lists "+id):
		town.close_region()
		return
	for i in index:tap(KEY_DOWN)
	for i in range(1,n):tap(KEY_RIGHT)
	check(t.index==index and t.count==n and t.selling==sell,"mart order")
	var old:int=f.coins
	var before:int=f.item_count(id)
	var fee:int=f.sale_prices()[id]*n if sell else -Game.CROPS[id.trim_suffix("_seed")].seed_price*n
	tap(KEY_ENTER)
	check(old==f.coins and f.item_count(id)==before,"price confirmation")
	tap(KEY_ENTER)
	check(f.coins==old+fee and f.item_count(id)==before+(-n if sell else n),"mart settlement "+id)
	if sell:
		total_sales+=fee
		carrot_count+=n
	else:total_seeds-=fee
	visits+=1
	tap(KEY_ESCAPE)
	town.close_region()

func sleep()->void:
	var before:int=f.day
	f.sleep_until_morning()
	nights+=1
	check(f.day==before+1 and f.minute_of_day==Game.WAKE_MINUTE,"one normal sleep")
	f.tick(180.0/Game.GAME_MINUTES_PER_SECOND)

func water()->void:
	for i in 4:
		if f.contextual_tool(i)!="water":continue
		if f.fields.water==0:f.fields.fill(f)
		var remaining:int=f.fields.water
		f.use_tool("water",i)
		watered+=1
		check(f.fields.water==remaining-1 and not f.crop_needs_care(i),"watering can")

func grow(crop:String)->void:
	var spec:Dictionary=Game.CROPS[crop]
	if f.item_count(spec.seed)<4:market(spec.seed,4,false)
	check(f.select_crop(crop) and f.can_plant(crop),"plant in season")
	for i in 4:
		if f.contextual_tool(i)=="hoe":f.use_tool("hoe",i)
		f.use_tool("seed",i)
		check(f.crop_ids[i]==crop,"sow "+crop)
	var start:int=f.day
	for j in int(spec.grow_days):
		water()
		sleep()
		if f.harvest_ready(0):break
	var qty:int=f.item_count(crop)
	for i in 4:
		check(f.harvest_ready(i),"ready "+crop)
		f.use_tool("sickle",i)
		check(f.crop_states[i]==Game.CropState.EMPTY,"plot can be reused")
	check(f.item_count(crop)>=qty+4 and f.fields.beds.is_empty(),"only four starter plots")
	lots+=1
	print(crop," ",start," -> ",f.day," yield ",f.item_count(crop)-qty," cash before sale ",f.coins)

func play()->void:
	f.start_farm()
	f.guardians.choose("cheongryong",1)
	f.companion.adopt("dog")
	check(f.day==1 and f.coins==Game.START_COINS and f.item_count("carrot_seed")==4,"starter supplies")
	f.tick(180.0/Game.GAME_MINUTES_PER_SECOND)
	var o=f.heirloom.onggi
	var required:int=o.price(6)+10*f.heirloom.COST[2]+20*Game.CROPS.honeybean.seed_price
	for j in 8:
		grow("carrot")
		if failures:return
		market("carrot",f.item_count("carrot"),true)
		if f.coins>=required:break
	if not check(f.coins>=required and f.day<=28,"spring funds even with only single bean yields"):return
	print("spring day ",f.day," carrots ",carrot_count," income ",total_sales," seed cost ",total_seeds," balance ",f.coins)
	o.expand(f,6)
	check(o.empty_count()==10,"paid six-jar order")
	while f.day<29:sleep()
	for j in 5:
		grow("honeybean")
		if failures:return
		if f.item_count("honeybean")>=20:break
	if not check(f.item_count("honeybean")>=20 and f.day<=56,"twenty beans in summer"):return
	var day:int=f.day
	var beans:int=f.item_count("honeybean")
	var stam:int=f.vitals.stamina
	o.fill(f,0,2,10)
	check(f.item_count("honeybean")==beans-20 and f.vitals.stamina==stam-50,"ten meju filled")
	check(f.coins==Game.START_COINS+total_sales-total_seeds-o.price(6)-10*f.heirloom.COST[2],"all money accounted for")
	for j in 14:sleep()
	o.work(f,0,0,10)
	check(o.matched(f,0).is_empty() and o.label(0)=="장물","brine day")
	for j in 28:sleep()
	o.work(f,0,1,10)
	for i in 10:check(o.label(i)=="간장" and o.slots[i].start==day+42,"one full jar "+str(i))
	check(f.day<=112 and f.day==nights+1,"ten soy jars within the first year")
	print("vintage day ",day," brine ",day+14," split ",f.day," beans ",beans," visits ",visits," water ",watered," rounds ",lots," seed cost ",total_seeds," balance ",f.coins)
	var restored=Game.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"complete first vintage reload")
	check(restored.heirloom.onggi.slots==o.slots,"first-year preservation")
	f=restored
	o=f.heirloom.onggi
	for j in 111:sleep()
	check(not o.ready(f,0),"age cannot skip a day")
	sleep()
	var before:int=f.coins
	o.work(f,0,0,10)
	check(f.heirloom.pantry[3]==10 and o.empty_count()==10,"ten one-year soy jars ready")
	f.heirloom.ship(f,3)
	check(f.coins==before+7800 and f.heirloom.pantry[3]==0,"one-year consignment proceeds")
	print("sale day ",f.day," cash ",f.coins)

func run()->void:
	root.add_child(town)
	play()
	town.queue_free()
	await process_frame
	Town.Art.clear_cache()
	print("FIRST VINTAGE ",checks," checks, ",failures," failures")
	quit(int(failures>0))
