extends "res://tests/first_vintage_test.gd"
var ranch=preload("res://scripts/ranch_housing_view.gd").new()
func buyfeed():
	town.open_region(f,"village")
	town.avatar=town.SHOPS[1][1]
	tap(KEY_E)
	var t=town.trade
	check(t.active(town) and town.serves(f,["feed"]) and t.stock(town)[0]=="feed","hardware")
	var before:int=f.coins
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(f.coins==before-170 and f.item_count("feed")==1,"feed sale")
	tap(KEY_ESCAPE)
	town.close_region()

func trial(strategy:int,last:int):
	seed(416)
	f=Game.new()
	f.start_farm()
	f.guardians.choose("cheongryong",1)
	f.companion.adopt("dog")
	var output:=0
	var eggs:=0
	var mixed:=0
	var applied:=0
	var purchased:=0
	var spent:=0
	var energy:=0
	var tx:=0
	var normal:=0
	var rare:=0
	var tools:=0
	var record:Array=[]
	for d in range(1,last+1):
		f.tick(180.0)
		check(f.day==d and f.minute_of_day==540,"9am")
		var start:int=f.vitals.stamina
		var prev:int=f.item_count("carrot")
		for i in 4:
			if f.harvest_ready(i):
				f.use_tool("sickle",i)
				check(f.crop_states[i]==0,"crop")
				tools+=1
		output+=f.item_count("carrot")-prev
		var want:int=mini(2,ceili((last-d+1-f.item_count("feed"))/2.)) if strategy>=2 and d>=4 else 0
		var stock:int=f.item_count("carrot")-want
		if stock>0:
			market("carrot",stock,true)
			normal+=stock*300
			tx+=1
		for spec in Game.SPECIAL_CROPS:
			var z:int=f.item_count(spec)
			if z:
				market(spec,z,true)
				rare+=Game.SPECIAL_CROPS[spec]*z
				tx+=1
		if d<last and f.crop_states[0]==0:
			if f.item_count("carrot_seed")<4:
				market("carrot_seed",4,false)
				spent+=400
				tx+=1
			for i in 4:
				if f.contextual_tool(i)=="hoe":f.use_tool("hoe",i);tools+=1
				f.use_tool("seed",i)
				tools+=1
				check(f.crop_ids[i]=="carrot","planted")
		var prewater:=watered
		water()
		tools+=watered-prewater
		if strategy and d>=4:
			if d==4:
				for j in (3 if strategy==3 else 2):
					f.fields.chop(f,f.fields.wild[0])
					tools+=1
				ranch.open_house(f,"coop")
				ranch._build_or_upgrade()
				ranch._action(0,"buy")
				tools+=2
				ranch.close_view()
				check(f.housing_count("coop")==1 and f.animal_owned(12),"new coop and chicken")
				if strategy==3:
					f.use_tool("build",10)
					tools+=1
					check(f.compost_built,"bin")
			if not f.item_count("feed"):
				if strategy>=2 and f.item_count("carrot"):
					f.use_tool("mill",6)
					tools+=1
					mixed+=1
					check(f.item_count("feed")==2,"mill")
				else:
					buyfeed()
					purchased+=1
					tx+=1
			ranch.open_house(f,"coop")
			ranch._action(0,"feed")
			ranch.close_view()
			tools+=1
			check(f.animal_state(12)==Game.CowState.PROCESSING,"feeding")
			f.tick(40.)
			check(f.animal_state(12)==Game.CowState.READY,"ready")
			ranch.open_house(f,"coop")
			ranch._action(0,"collect")
			ranch.close_view()
			tools+=1
			var n:int=f.item_count("egg")
			check(n>=2,"eggs")
			eggs+=n
			market("egg",n,true)
			tx+=1
			if strategy==3:
				for i in 4:
					if f.item_count("manure") and not f.fertilized[i] and f.crop_states[i] in [1,2]:
						f.use_tool("compost",10)
						f.fertilize_plot(i)
						applied+=1
						tools+=2
						check(f.fertilized[i],"compost")
		energy+=start-f.vitals.stamina
		var expect:int=400+normal+rare+eggs*95-spent-purchased*170-(1100 if strategy and d>=4 else 0)
		check(expect==f.coins,"ledger")
		if d in [4,7,10,13,16,19,22,25,28,56,84,112]:
			var clone=Game.new()
			check(clone.restore(JSON.parse_string(JSON.stringify(f.snapshot()))) and clone.coins==f.coins and clone.animal_count(12)==f.animal_count(12) and clone.crop_states==f.crop_states and clone.item_count("manure")==f.item_count("manure"),"save check")
			record.append([d,f.coins])
		if d<last:f.sleep_until_morning()
	print("MODE ",strategy," days ",last," carrots ",output," regular ",normal," rare ",rare," seeds ",spent," eggs ",eggs," feedcash ",purchased*170," milled ",mixed," compost ",applied," money ",f.coins," energy ",energy," works ",tools," tx ",tx," sparemanure ",f.item_count("manure")," feed ",f.item_count("feed")," stock ",f.item_count("carrot")," record ",record)
func run()->void:
	root.add_child(town)
	root.add_child(ranch)
	for period in [28,112]:
		for s in 4:
			trial(s,period)
			if failures:break
		if failures:break
	town.queue_free()
	ranch.queue_free()
	await process_frame
	Town.Art.clear_cache()
	print("AUDIT ",checks," checks ",failures," failed")
	quit(int(failures>0))
