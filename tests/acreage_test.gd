extends SceneTree
## The land deed, seasonal rotation, harvest, wholesale and legacy contracts
## use the live pricing and transaction methods, with days skipped between visits.
const Farm=preload("res://scripts/game_state.gd")
const Estate=preload("res://scripts/estate_view.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var errors:=0
var checks:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func tap(code:int)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=code
	for down in [true,false]:
		e.pressed=down
		root.push_input(e,true)

func copy(f)->Farm:
	var g:=Farm.new()
	check(g.restore(JSON.parse_string(JSON.stringify(f.snapshot()))),"load full farm")
	check(g.snapshot()==f.snapshot(),"same state after round trip")
	return g

func _owner()->Farm:
	var f:=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	f.coins=500000
	f.add_item("wood",20)
	f.add_item("iron",12)
	for d in range(1,9):
		f.day=d
		f.minute_of_day=f.WAKE_MINUTE
		f.vitals.refill()
		f.coop.act(f,5)
	f.day=224
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==0 and f.coop.rows(f)[5].opens=="3년 차 봄","teaching before purchase")
	f.day=225
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==1,"land at year 3")
	return f

func _discounts()->void:
	var f:=_owner()
	var field=f.coop.field
	check(field.info(f).rent==120,"first season machinery")
	f.pathways.choose(f,"farm")
	check(field.info(f).rate==5,"farm focus")
	for i in 42:
		f.pathways.record("farm",f.day)
		f.day+=1
	check(field.info(f).rate==15,"three grades of training")
	f.council.won_year=2
	f.council.chosen_on=211
	f.council.industry="land"
	f.council.levels[0]=3
	var terms:Dictionary=field.info(f)
	check(terms.rate==55 and terms.rent==54,"three sources add up")
	field.act(f)
	f.council.industry="water"
	f.council.levels[0]=0
	f.day+=7
	check(field.info(f).rent==54 and field.info(f).cost==terms.cost,"sowing locks price")
	field.act(f)
	check(field.info(f).rate==15,"new terms for the next harvest")

func _legacy()->void:
	var f:=_owner()
	var old:Dictionary=f.snapshot()
	old.day=171
	old.coop.land.field={"start":169,"tier":1,"last":170,"visits":1,"crop":"buckwheat","cycles":0,"cut":0}
	check(f.restore(old),"pre-update year two land still works")
	check(f.coop.field.area(f)==12 and f.coop.field.info(f).rent==0,"old prepaid terms")
	f.day=225
	f.coop.field.act(f)
	check(f.item_count("buckwheat")==10 and f.coop.field.area(f)==24,"preserve old yield then expand")
	var bigger:=f.snapshot()
	bigger.day=231
	bigger.coop.land.stage=2
	bigger.coop.land.batches=1
	bigger.coop.land.harvest=225
	bigger.coop.land.field={"start":225,"tier":2,"last":225,"visits":0,"crop":"potato","cycles":1,"cut":225}
	check(f.restore(bigger) and f.coop.field.area(f)==24,"pre-update mechanized crop")
	f.day+=1
	check(not f.coop.field.info(f).can_ship,"old wholesale rules")
	f.coop.field.act(f)
	check(f.coop.field.area(f)==48 and f.coop.stage(5)==2,"keep early title")
	for i in 4:
		f.day=225+i*28
		for id in f.coop.field.choices(f):
			check(f.can_plant(id) and f.CROPS[id].source=="shop" and not f.CROPS[id].has("harvests"),"valid season "+id)

func run()->void:
	_discounts()
	_legacy()
	var f:=_owner()
	var field=f.coop.field
	var v:=Estate.new()
	root.add_child(v)
	await process_frame
	var before:=f.snapshot()
	field.act(f,false,"corn")
	check(f.snapshot()==before,"no out-of-season seeds")
	v.open_view(f,5)
	tap(KEY_TAB)
	tap(KEY_RIGHT)
	tap(KEY_SPACE)
	tap(KEY_LEFT)
	check(v.field_confirm=="plant" and v._pick=="onion","lock seed preview")
	tap(KEY_ESCAPE)
	check(before==f.snapshot(),"cancel before payment")
	tap(KEY_SPACE)
	f.day+=1
	tap(KEY_ENTER)
	check(not field.planted() and before.coins==f.coins,"stale sowing confirmation")
	tap(KEY_SPACE)
	tap(KEY_ENTER)
	check(field.crop=="onion" and field.area(f)==12 and before.coins-f.coins==1860,"year three onion sowing")
	f.day+=1
	tap(KEY_SPACE)
	v.close_view()
	f=copy(f)
	field=f.coop.field
	var data:=f.snapshot()
	for edit in [["rebate",56],["rebate",1],["rebate",false],["crop","corn"],["crop","tomato"]]:
		var bad:=data.duplicate(true)
		bad.coop.land.field[edit[0]]=edit[1]
		check(not f.restore(bad) and f.snapshot()==data,"invalid contract "+str(edit))
	f.day+=1
	field.act(f)
	f.day+=5
	v.open_view(f,5)
	tap(KEY_TAB)
	await process_frame
	tap(KEY_F)
	check(field.ready(f),"year three harvest for market")
	tap(KEY_SPACE)
	v.close_view()
	check(f.item_count("onion")==12 and field.area(f)==24,"12 to 24 after real harvest")
	for i in 3:
		f.day+=1
		f.coop.act(f,5)
	f.day=448
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==1,"machine investment gate")
	field.act(f)
	f.day=449
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==2 and field.area(f)==24,"no change to standing crop")
	f.day=455
	field.act(f)
	check(field.area(f)==48,"year five rotation")
	for i in 3:
		f.vitals.refill()
		field.act(f)
		f.day+=7
		var r:Dictionary=field.info(f)
		var coins:=f.coins
		check(r.can_ship and r.delivery==roundi(r.price*r["yield"]*0.90),"cooperative floor")
		field.act(f,true)
		check(f.coins==coins+r.delivery,"year five payment")
	check(field.area(f)==96 and field.cycles==5,"wider irrigation after five harvests")
	f.day=1008
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==2,"enterprise gate")
	f.day=1009
	f.coop.upgrade(f,5)
	check(f.coop.stage(5)==3 and field.area(f)==120,"year ten enterprise")
	for i in 7:
		f.vitals.refill()
		field.act(f)
		f.day+=7
		field.act(f,true)
	check(field.area(f)==192 and field.cycles==12,"fully automated acreage")
	f.vitals.refill()
	field.act(f)
	f.day+=7
	f=copy(f)
	field=f.coop.field
	var r:Dictionary=field.info(f)
	check(r["yield"]==192 and r.delivery==roundi(192*r.price*1.1),"premium delivery contract")
	f.coins=f.MAX_COINS-r.delivery+1
	before=f.snapshot()
	field.act(f,true)
	check(before==f.snapshot(),"overfull purse cannot lose harvest")
	f.coins-=1
	v.open_view(f,5)
	tap(KEY_TAB)
	tap(KEY_F)
	await process_frame
	tap(KEY_ENTER)
	check(f.coins==f.MAX_COINS and field.cycles==13,"deliver through view")
	v.queue_free()
	await process_frame
	Art.clear_cache()
	print("ACREAGE ",checks," checks, ",errors," failures")
	quit(int(errors>0))
