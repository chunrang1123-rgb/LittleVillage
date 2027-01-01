extends SceneTree
## Business rules through the same state used by the western property panel.
const Farm = preload("res://scripts/game_state.gd")
const STORE := 4
var checks := 0
var failures := 0

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",note)

func _initialize()->void:
	earn_and_run()
	catalogue()
	grow_and_settle()
	integrity()
	old_store()
	season_lock()
	print("SHOP ECONOMY ",checks," checks, ",failures," failures")
	quit(int(failures>0))

func row(f:Farm)->Dictionary:
	return f.coop.rows(f)[STORE]

func saved(f:Farm)->Farm:
	var b:=Farm.new()
	check(b.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"restore shop from JSON")
	check(f.snapshot()==b.snapshot(),"unchanged roster, inventory and proceeds on reload")
	return b

func owner()->Farm:
	var f:=Farm.new()
	f.day=106
	f.coins=50000
	for i in 8:
		f.coop.act(f,STORE)
		if i<7: f.sleep_until_morning()
	f.coop.upgrade(f,STORE)
	check(f.day==113 and f.coop.stage(STORE)==1,"acquire store after eight shifts in second spring")
	return f

func earn_and_run()->void:
	# No test deposits, inventory grants or date changes in this scenario.
	var f:=Farm.new()
	var before:=f.snapshot()
	f.coop.shop.hire(f,0)
	check(not f.coop.shop.list_goods(f,{"carrot":1}).ok and f.snapshot()==before,"no shop access before ownership")
	f.perform_action(0)
	f.perform_action(0)
	for d in range(1,113):
		if d==4: f.perform_action(0)
		if d<=59:
			f.coop.act(f,0)
			f.coop.act(f,STORE)
			check(f.coins==400+d*400,"unchanged two-job pay on day "+str(d))
		if d==59:
			before=f.snapshot()
			f.coop.upgrade(f,STORE)
			check(f.coins==24000 and not row(f).can_upgrade and f.snapshot()==before,"full savings in year one cannot bypass the calendar")
		f.sleep_until_morning()
	check(f.day==113 and f.item_count("carrot")>=1 and f.progress.xp("farm")>=118,"home harvest and job experience coexist")
	f.gather_hillside()
	check(f.item_count("springbell")==1,"first spring greens gathered")
	f.coop.upgrade(f,STORE)
	check(f.coins==0 and f.coop.stage(STORE)==1 and f.coop.shop.staff.is_empty(),"exact purchase with no free sales worker")
	var basket:={"carrot":1,"springbell":1}
	before=f.snapshot()
	f.coop.act(f,STORE)
	check(not f.coop.shop.list_goods(f,basket).ok and f.snapshot()==before,"unattended shop cannot consume stock")
	f.coop.shop.hire(f,0)
	check(f.coop.shop.staff==[0] and f.coins==0,"no advance fee when all savings went to purchase")
	var a:Dictionary=f.coop.shop.quote(f,basket)
	check(a.ok and a.capacity==2 and a.base==680 and a.gross==1016 and a.wages==68 and a.net==948,"crop specialist raises only the carrot share")
	f.coop.shop.hire(f,1)
	check(f.coop.shop.staff==[0],"one worker at first stage")
	f.coop.shop.hire(f,0)
	f.coop.shop.hire(f,1)
	var carrot_count:=f.item_count("carrot")
	var sale:Dictionary=f.coop.shop.list_goods(f,basket)
	check(sale.ok and sale.count==2 and sale.minutes==60 and sale.net==956,"forager earns extra on gathered greens instead")
	check(f.item_count("carrot")==carrot_count-1 and f.item_count("springbell")==0 and f.coins==0,"two goods taken once with no early payment")
	basket.clear()
	f.tick(59.75)
	f=saved(f)
	check(row(f).remaining==1 and row(f).payout==956 and f.coop.shop.staff==[1],"remaining sale preserved after caller mutation and save")
	f.tick(0.25)
	f.coop.act(f,STORE)
	check(f.coins==956 and row(f).batches==1,"owner receives premium after wages")
	var idle:=f.coins
	f.sleep_until_morning()
	check(f.coins==idle,"idle staff do not drain savings overnight")

func catalogue()->void:
	var f:=owner()
	f.coop.shop.hire(f,1)
	var groups:={}
	for id in Farm.CROPS:
		groups[id]=1 if id in ["springbell","moonroot"] else 0
	for id in Farm.SPECIAL_CROPS: groups[id]=1
	groups.shiitake=1
	groups.milk=2
	for spec in Farm.LIVESTOCK.values(): groups[spec.product]=2
	for id in groups: f.add_item(id,3)
	for id in ["wood","iron","copper","rice_ball","unknown"]: f.add_item(id,1)
	var old:=f.snapshot()
	var present:={}
	var base:=f.sale_prices()
	for item in f.coop.shop.goods(f):
		var id:String=item.id
		check(groups.has(id) and not present.has(id),"eligible and unique shelf item "+id)
		if not groups.has(id): continue
		present[id]=true
		check(item.qty==3 and item.base==base[id] and item.label!="" and item.category==groups[id] and item.bonus==(groups[id]==1),"category, price and staff specialty "+id)
		var q:Dictionary=f.coop.shop.quote(f,{id:1})
		check(q.ok and q.gross==roundi(base[id]*(155 if groups[id]==1 else 145)/100.0) and q.wages==roundi(base[id]*0.1) and q.net==q.gross-q.wages and q.net>roundi(1.2*base[id]),"net premium over five-day market "+id)
	check(present.size()==groups.size() and old==f.snapshot(),"all goods quoted without mutation")
	for basket in [{},{"carrot":true},{"wood":1},{"carrot_seed":1},{"rice_ball":1},{"unknown":1},{"carrot":0},{"carrot":-1},{"carrot":1.25},{"carrot":INF},{"carrot":NAN},{"carrot":"1"},{"carrot":null},{5:1},{"carrot":3},{"egg":1,"milk":2},{"egg":1,"copper":1}]:
		var q:Dictionary=f.coop.shop.list_goods(f,basket)
		check(not q.ok and q.reason!="" and f.snapshot()==old,"reject invalid or over-capacity stock "+str(basket))
	f.remove_item("egg",3)
	old=f.snapshot()
	check(not f.coop.shop.list_goods(f,{"milk":1,"egg":1}).ok and old==f.snapshot(),"an unavailable item cancels the whole consignment")
	f.coop.act(f,STORE)
	check(old==f.snapshot(),"ordinary action cannot start a seasonal batch without a listing")

func grow_and_settle()->void:
	var f:=owner()
	f.add_item("wood",9)
	f.add_item("iron",2)
	for id in ["carrot","shiitake","milk"]: f.add_item(id,16)
	for i in [-1,3,500]: f.coop.shop.hire(f,i)
	check(f.coop.shop.staff.is_empty(),"reject unknown staff")
	f.coop.shop.hire(f,0)
	for i in 4:
		if i==1 or i==3:
			f.coop.upgrade(f,STORE)
			f.coop.shop.hire(f,1 if i==1 else 2)
		var stage:int=[1,2,2,3][i]
		var qty:int=2*stage
		var minutes:int=[0,60,90,120][stage]
		var basket:Dictionary=[{},{"carrot":1,"shiitake":1},{"carrot":2,"shiitake":1,"milk":1},{"carrot":2,"shiitake":2,"milk":2}][stage]
		var net:int=[0,1002,1908,3069][stage]
		var before:=f.coins
		var q:Dictionary=f.coop.shop.list_goods(f,basket)
		check(q.ok and q.minutes==minutes and q.count==qty and q.capacity==qty and q.net==net,"full mixed listing stage "+str(stage))
		var staged:=f.snapshot()
		f.coop.shop.hire(f,0)
		f.coop.act(f,STORE)
		f.coop.upgrade(f,STORE)
		check(not f.coop.shop.list_goods(f,basket).ok and staged==f.snapshot(),"busy counter locks roster, expansion and repeat listing")
		f.tick(minutes)
		check(row(f).ready and row(f).payout==net and f.coins==before,"finished sales wait for settlement")
		f=saved(f)
		f.coins=Farm.MAX_COINS-net+1
		var limited:=f.snapshot()
		f.coop.shop.hire(f,0)
		f.coop.act(f,STORE)
		check(not f.coop.shop.list_goods(f,basket).ok and limited==f.snapshot(),"unclaimed proceeds and roster survive currency cap")
		f.coins=before
		f.coop.act(f,STORE)
		check(f.coins==before+net and row(f).batches==i+1 and not row(f).ready,"payout, wages and upgrade credit exactly once")
		var done:=f.snapshot()
		f.coop.act(f,STORE)
		check(f.snapshot()==done,"no duplicate collection")
	f=saved(f)
	check(f.coop.stage(STORE)==3 and f.coop.shop.staff.size()==3,"all three positions retained")
	f.day=Farm.MAX_DAY
	f.minute_of_day=119
	var final:=f.snapshot()
	check(not f.coop.shop.list_goods(f,{"milk":1}).ok and final==f.snapshot(),"cannot strand inventory beyond final date")

func integrity()->void:
	var f:=owner()
	f.coop.shop.hire(f,2)
	f.add_item("egg",2)
	f.coop.shop.list_goods(f,{"egg":2})
	var original:=f.snapshot()
	var v:=Farm.new()
	v.add_item("wood",7)
	var safe:=v.snapshot()
	for bad in [null,[],true,42,{}]:
		var data:=original.duplicate(true)
		data.coop.store.shop=bad
		check(not v.restore(data) and v.snapshot()==safe,"invalid sales record rolls back")
	for change in [["staff",[]],["staff",[0,1]],["staff",[2,2]],["staff",[-1]],["staff",[3]],["staff",[false]],["staff",[0.5]],["basket",{}],["basket",{"egg":3}],["basket",{"egg":1.5}],["basket",{"milk":false}],["basket",{"wood":1}],["basket",{"egg":-1}]]:
		var data:=original.duplicate(true)
		data.coop.store.shop[change[0]]=change[1]
		check(not v.restore(data) and v.snapshot()==safe,"reject invalid saved "+str(change))
	var empty:=original.duplicate(true)
	empty.coop.store.timer=-1
	empty.coop.store.season=-1
	check(not v.restore(empty) and v.snapshot()==safe,"no stored basket without active timer")
	check(f.snapshot()==original,"snapshots detached from live inventory and staff")

func old_store()->void:
	# v0.2.5 stored a seasonal crate with exactly seven job fields, no staff.
	for timer in [-1.0,0.0,17.5]:
		var f:=Farm.new()
		f.coop.act(f,STORE)
		f.sleep_until_morning()
		f.coop.act(f,STORE)
		var legacy:=f.snapshot()
		legacy.coop.store={"stage":1,"shifts":2,"last":2,"batches":0,"harvest":0,"timer":timer,"season":0 if timer>=0 else -1}
		var b:=Farm.new()
		check(b.restore(JSON.parse_string(JSON.stringify(legacy))) and b.coop.stage(STORE)==1 and b.coop.shop.staff.is_empty(),"honor legacy two-shift ownership without a second bill")
		var cash:=b.coins
		if timer>=0:
			b=saved(b)
			if timer>0:
				b.tick(17.25)
				check(row(b).remaining==1 and not row(b).ready,"old timer keeps its fractional deadline")
				b.tick(0.25)
			check(row(b).ready and row(b).payout==405,"old seasonal crate retains full price")
			b.coop.act(b,STORE)
			check(b.coins==cash+405 and row(b).batches==1,"grandfathered crate paid once without employees")
		b.add_item("potato",2)
		var before:=b.snapshot()
		b.coop.act(b,STORE)
		check(not b.coop.shop.list_goods(b,{"potato":1}).ok and before==b.snapshot(),"all further sales require hiring and stock selection")

# A basket can stay uncollected through the end of the season and a reload.
func season_lock()->void:
	var f:=owner()
	f.start_farm()
	f.day=140
	f.fields.seed=17031
	f.coop.shop.hire(f,0)
	f.add_item("onion",3)
	f.add_item("apple",1)
	var unit:int=f.sale_prices().onion
	var apple:int=f.sale_prices().apple
	var basket:={"onion":1,"apple":1}
	var q:Dictionary=f.coop.shop.list_goods(f,basket)
	check(q.ok and q.base==unit+apple,"spring onion and fruit quote")
	f=saved(f)
	check(f.coop.shop.receipt(f).net==q.net,"live sales retain offer after reload")
	f.sleep_until_morning()
	check(f.sale_prices().onion!=unit and row(f).ready,"market moved by summer")
	check(row(f).payout==q.net and f.coop.shop.receipt(f).base==q.base,"summer counter honors spring offer")
	f=saved(f)
	var original:=f.snapshot()
	check(row(f).payout==q.net,"uncollected summer sale retained after reload")
	for invalid in [null,0,-2,true,1.5,112,141,142]:
		var bad:=original.duplicate(true)
		bad.coop.store.shop.listed_day=invalid
		check(not f.restore(bad) and f.snapshot()==original,"reject impossible sale date "+str(invalid))
	var old:=original.duplicate(true)
	old.coop.store.shop.erase("listed_day")
	var inherited:=Farm.new()
	check(inherited.restore(old) and inherited.coop.shop.receipt(inherited).base==420+340,"pre-market basket uses fixed base")
	var cash:=f.coins
	f.coop.act(f,STORE)
	check(f.coins==cash+q.net and not f.coop.shop.snapshot().has("listed_day"),"collection clears price lock")
	check(f.coop.shop.list_goods(f,{"onion":2}).base==f.sale_prices().onion*2,"fresh consignment uses summer quote")
