extends SceneTree
## godot --headless --path . --script res://tools/test_outdoors.gd
## Optional -- water or -- land. Headless input and model tests, not a film.
## Cast trials use the actual UI. Full-year species tables then replay a verified
## successful outcome to isolate tackle value from reaction time. In-game costs
## are paid from wages. At the end of each fishing year, sell the entire catch
## through the regular village mart. Each FISH row shows count, rare count,
## gross sales, sales net of bait, and species count. Setups 1–3 use each rod
## with basic bait. Setup 4 pairs the top rod with premium bait.
const Farm=preload("res://scripts/game_state.gd")
const Village=preload("res://scripts/region_map.gd")
const Cast=preload("res://scripts/creek_angling.gd")
const Dive=preload("res://scripts/diving_view.gd")
const Stream=preload("res://scripts/stream_fishing.gd")
const Art=preload("res://scripts/minhwa_art.gd")
var tests:=0
var errors:=0
var cast
var dive
var region
var seen:={}
var counts:={}
var old_saves:={}

func _initialize():
	run.call_deferred()

func check(ok:bool,label:String):
	tests+=1
	if not ok:
		if errors<8:printerr("FAIL ",label)
		errors+=1

func add(kind:String,n:=1):
	counts[kind]=counts.get(kind,0)+n

func report(name:String,result:Dictionary):
	print(name," ",JSON.stringify(result))

func run():
	var start:=Time.get_ticks_msec()
	seed(3519)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or "water" in args:
		cast=Cast.new()
		root.add_child(cast)
		dive=Dive.new()
		root.add_child(dive)
		fishing()
		gear()
		swimming()
		cast.free()
		dive.free()
	if args.is_empty() or "land" in args:
		region=Village.new()
		root.add_child(region)
		region.listen(false)
		land()
		region.free()
	Art.clear_cache()
	report("TOTAL",counts)
	print("OUTDOORS tests=",tests," errors=",errors," elapsed_ms=",Time.get_ticks_msec()-start)
	quit(1 if errors or not tests else 0)

func fresh():
	var f=Farm.new()
	f.start_farm()
	f.companion.adopt("dog")
	return f

func day113(grade:int):
	# Each rig sees the exact same weather, slots and wallet on the first day
	# of year two. Work in agriculture instead of training the tested class.
	var f=fresh()
	if not old_saves.has(grade):
		for d in 112:
			f.coop.act(f,0)
			f.coop.act(f,4)
			f.sleep_until_morning()
		for k in grade-1:f.fishing.upgrade(f)
		check(f.fishing.rod_grade==grade and f.day==113,"upgrade")
		old_saves[grade]=f.snapshot()
	else:check(f.restore(old_saves[grade].duplicate(true)),"baseline restore")
	return f

func key(widget,code:int,down:=true):
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=down
	widget._input(e)

func play_cast(f,site:String,slot:int,mode:String,delay:float,dt:float)->int:
	var w=f.fishing
	var rig:String=Stream.RIGS[site][slot]
	cast.open_cast(f,site,site)
	for i in slot:key(cast,KEY_TAB)
	check(cast.rig_id==rig and cast._species!="","selected real tackle")
	key(cast,KEY_SPACE)
	if rig=="surf":
		for i in roundi(0.66/dt):cast._process(dt)
	key(cast,KEY_SPACE,false)
	for frame in 900:
		match cast.stage:
			Cast.Stage.WAIT:
				if rig=="lure" and cast.elapsed>0.85 and cast._twitch_left<=0.0:
					key(cast,KEY_SPACE)
					key(cast,KEY_SPACE,false)
			Cast.Stage.BITE:
				if cast.elapsed>=delay:key(cast,KEY_SPACE)
			Cast.Stage.REEL:
				if mode!="hold":
					if cast.tension>0.76 and cast.held:key(cast,KEY_SPACE,false)
					elif cast.tension<0.45 and not cast.held:key(cast,KEY_SPACE)
			Cast.Stage.RESULT:break
		cast._process(dt)
	var result:int=cast.outcome
	check(cast.stage==Cast.Stage.RESULT and absi(result)==1,"cast timed out")
	var expected:String=cast._species
	key(cast,KEY_ENTER)
	if cast.active:cast.close_cast()
	var start:int=f.vitals.stamina
	var paid:Dictionary=w.attempt(f,result==1,result,site,rig)
	check(paid.ok and paid.caught==(result==1) and (not paid.caught or expected==paid.item),"settlement")
	check(start-f.vitals.stamina==Stream.STAMINA_COST,"cast cost")
	add("input_cast")
	return result

func fishing():
	var mart=Village.new()
	root.add_child(mart)
	mart.listen(false)
	for grade in [1,2,3]:
		var outcomes:={}
		for mode in ["careful","delay","hold","miss"]:
			var hits:=0
			var n:=0
			for site in Stream.RIGS:
				for slot in Stream.RIGS[site].size():
					var f=day113(grade)
					for i in 6:f.sleep_until_morning()
					for j in 3:
						var lag:float=[1.17,1.37,1.53][j] if mode=="delay" else (3.0 if mode=="miss" else 0.34)
						var score:=play_cast(f,site,slot,mode,lag,[0.1,0.05,0.07][j])
						hits+=int(score==1)
						n+=1
					check(f.fishing.remaining(f.day)==0,"daily limit")
			outcomes[mode]=[hits,n]
			if mode in ["careful","miss"]:check(hits==(n if mode=="careful" else 0),"input strategy "+mode)
		report("CAST"+str(grade),outcomes)
	for site in Stream.RIGS:
		for rig in Stream.RIGS[site]:
			var previous:={}
			var downgraded:=0
			var matrix:={}
			for setup in [1,2,3,4]:
				var f=day113(mini(3,setup))
				var w=f.fishing
				var n:=0
				var rare:=0
				var price:=0
				var wallet:int=f.coins
				var species:={}
				var times:=[420,1030,1100]
				for day in 112:
					if site!="island" or Stream.island_day(f.day):
						if setup==4:
							w.buy_bait(f)
							check(w.bait==3,"bait budget")
						for minute in times:
							f.tick((minute-f.minute_of_day)/f.GAME_MINUTES_PER_SECOND)
							var r:Dictionary=w.attempt(f,true,1,site,rig)
							check(r.ok and r.caught,"valid habitat "+site)
							if not r.caught:continue
							seen[r.item]=1
							if not r.released:species[r.item]=species.get(r.item,0)+1
							if previous.has(n) and w.FISH[previous[n]].rare and not w.FISH[r.item].rare:
								downgraded+=1
							previous[n]=r.item
							n+=1
							rare+=int(w.FISH[r.item].rare)
							if not r.released:price+=w.FISH[r.item].price
						check(not w.attempt(f,true,1,site,rig).ok,"fourth cast")
					f.sleep_until_morning()
				add("catch_model",n)
				var before_sale:int=f.coins
				mart.open_region(f,"village")
				mart.avatar=mart.SHOPS[0][1]
				mart.interact()
				f.sell_goods(species,mart)
				check(f.coins-before_sale==price,"price reconciliation")
				mart.close_region()
				add("sales")
				matrix[str(setup)]=[n,rare,price,f.coins-wallet,species.size()]
			check(matrix["4"][3]>matrix["3"][3],"premium bait value "+site+" "+rig)
			matrix["downgrades"]=downgraded
			add("downgrades",downgraded)
			report("FISH_"+site+"_"+rig,matrix)
			check(downgraded==0,"better gear lost a rare fish "+site+" "+rig)
	check(seen.size()==Stream.FISH.size(),"every species caught")
	mart.free()

func gear():
	for site in Stream.SITE_NAMES:
		for kind in Stream.KIND_NAMES:
			var f=fresh()
			var w=f.fishing
			var catches:=0
			var rare:=0
			var gross:=0
			for d in 112:
				if d%2:f.tick(690.0/f.GAME_MINUTES_PER_SECOND)
				var before:int=f.vitals.stamina
				check(w.deploy(f,site,kind).ok and before-f.vitals.stamina==w.COST[kind],"deployment")
				f.tick((w.HOURS[kind]*60.0-1)/f.GAME_MINUTES_PER_SECOND)
				check(not w.haul(f,site,kind).ok,"one minute early")
				f.tick(1.0/f.GAME_MINUTES_PER_SECOND)
				var r:Dictionary=w.haul(f,site,kind)
				check(r.ok,"mature gear")
				if not r.ok:break
				for id in r.items:
					catches+=r.items[id]
					rare+=int(w.FISH[id].rare)*int(r.items[id])
					gross+=w.FISH[id].price*r.items[id]
				check(not w.haul(f,site,kind).ok and not w.deploy(f,site,kind).ok,"no duplicate")
				add("gear")
				f.sleep_until_morning()
			report("GEAR_"+site+"_"+kind,{"fish":catches,"rare":rare,"value":gross})

func swimming():
	for practiced in [false,true]:
		var f=fresh()
		if practiced:
			for d in 100:
				for k in ["pot","net"]:f.fishing.deploy(f,"coast",k)
				f.tick(360.0/f.GAME_MINUTES_PER_SECOND)
				for k in ["pot","net"]:f.fishing.haul(f,"coast",k)
				f.sleep_until_morning()
		var save:Dictionary=f.snapshot()
		for route in ["shallow","deep","drift"]:
			var wins:=0
			var quartz:=0
			for i in 30:
				f=fresh()
				check(f.restore(save.duplicate(true)),"dive save")
				check(dive.open_view(f,Dive.AREAS[i%3],false),"open dive")
				dive._process(0.23*i)
				var dt:float=[0.05,0.07,0.09][i%3]
				var path:=[Dive.ROCKS[0],Dive.HOME]
				if route=="deep":path=[Dive.ROCKS[0],Dive.ROCKS[1],Dive.ROCKS[2],Dive.HOME]
				if route=="drift":path=[Dive.ROCKS[0],Vector2(100,400)]
				for target in path:
					for step in 460:
						var delta:Vector2=target-dive.swimmer
						if delta.length()<9 or dive.finished:break
						key(dive,KEY_D,delta.x>5)
						key(dive,KEY_A,delta.x< -5)
						key(dive,KEY_S,delta.y>5)
						key(dive,KEY_W,delta.y< -5)
						dive._process(dt)
				var amount:int=f.item_count("quartz")
				check(dive.finished and dive.paid==(amount>0),"dive completion")
				wins+=int(dive.paid)
				quartz+=amount
				dive.close_view()
				if amount:check(not dive.open_view(f,"creek",false),"one dive reward")
				add("dives")
			report("DIVE_"+route,{"trained":practiced,"wins":wins,"quartz":quartz,"trials":30})
			if route!="deep":check(wins==(30 if route=="shallow" else 0),"dive controls")

func land():
	for region_id in ["backmountain","range"]:
		forage(region_id)
	for trained in [false,true]:
		var source=fresh()
		if trained:
			# Earn equipment-independent XP by working a real daily mine and
			# defeating its first guardian. Spread learning over enough days
			# even when the player has already spent the daily practice limit.
			for skill in ["mine","hunt"]:
				for d in 100:
					var m=source.mine
					m.begin(source)
					if skill=="mine":
						for x in 3:m.move(Vector2i.RIGHT)
						m.act(source)
					else:
						m._enter_floor(0,"G")
						m.act(source)
						while m.fighting:m.battle(source,"attack")
					m.end()
					source.sleep_until_morning()
			check(source.career.bonus("mine")==3 and source.career.bonus("hunt")==3,"earned mastery")
		var save:Dictionary=source.snapshot()
		mining(save,trained)
		bosses(save,trained)
		for area in ["backmountain","range"]:field(save,trained,area)

func restored(s:Dictionary):
	var f=fresh()
	check(f.restore(s.duplicate(true)),"load character")
	return f

func mining(save:Dictionary,trained:bool):
	var units:=0
	var energy:=0
	var value:=0
	for run in 32:
		var f=restored(save)
		var start:int=f.vitals.stamina
		var m=f.mine
		m.begin(f)
		for steps in ["ddd","ddssddwwdddd"]:
			for step in steps:m.move({"d":Vector2i.RIGHT,"w":Vector2i.UP,"s":Vector2i.DOWN}[step])
			var id:String=m.ORE[m.tile(m.pos)]
			var held:int=f.item_count(id)
			m.act(f)
			m.act(f)
			var gain:int=f.item_count(id)-held
			units+=gain
			value+=gain*f.sale_prices()[id]
			check(gain>0 and m.tile(m.pos)==".","ore exhausted")
			add("veins")
		m.end()
		m.begin(f)
		for x in 3:m.move(Vector2i.RIGHT)
		check(m.tile(m.pos)==".","reentry exhausted")
		energy+=start-f.vitals.stamina
	report("MINE",{"trained":trained,"ore":units,"energy":energy,"value":value})

func bosses(save:Dictionary,trained:bool):
	# Enter each seal directly so all bosses begin at identical HP and mana.
	for lvl in 3:
		for policy in ["rush","counter"]:
			var wins:=0
			var hp:=0
			var rounds:=0
			var prizes:=0
			for run in 12:
				var f=restored(save)
				for i in run%4:f.cycle_weapon()
				var m=f.mine
				m.begin(f)
				m._enter_floor(lvl,"G")
				m.act(f)
				var start:int=m.hp
				var before:int=f.item_count("prism")
				for turn in 12:
					if not m.fighting:break
					var act:="attack"
					if policy=="counter" and m.heavy_attack():act="skill" if lvl==1 else "guard"
					m.battle(f,act)
					rounds+=1
				check(not m.fighting,"battle complete")
				hp+=start-m.hp
				var won:bool=not m.exited and m.hp>0
				wins+=int(won)
				prizes+=f.item_count("prism")-before
				add("boss")
			check(wins==prizes,"single prism per win")
			report("BOSS_"+policy,{"trained":trained,"depth":lvl+1,"won":wins,"trials":12,"damage":hp,"turns":rounds})

func field(save:Dictionary,trained:bool,area:String):
	for policy in ["hesitate","rush","skill"]:
		var wins:=0
		var hurt:=0
		var income:=0
		for run in 12:
			var f=restored(save)
			if run%2:f.sleep_until_morning()
			for i in run%4:f.cycle_weapon()
			region.open_region(f,area)
			region.avatar=Vector2(390,194)
			var wild=region.wild
			var before:int=f.vitals.health
			var item:String=wild.LOOT[wild.index]
			var held:int=f.item_count(item)
			wild.strike(region,false)
			for step in 300:
				if not wild.active:break
				if wild.advance(region,0.10):break
				if policy!="hesitate":
					var pos:Vector2=region.avatar.move_toward(wild.pos,6)
					if not region.blocked(pos):region.avatar=pos
					wild.strike(region,policy=="skill")
			wins+=int(wild.phase=="won")
			hurt+=before-f.vitals.health
			income+=(f.item_count(item)-held)*f.sale_prices()[item]
			if wild.phase=="won":check(not wild.available(region),"field claim")
			add("wild")
			region.close_region()
		report("WILD_"+area+"_"+policy,{"trained":trained,"trials":12,"won":wins,"damage":hurt,"value":income})

func forage(area:String):
	var f=fresh()
	var found:=0
	var rare:=0
	var price:=0
	var cost:=0
	var catalog:Dictionary=f.sale_prices()
	region.open_region(f,area)
	for d in 112:
		for hour in [7,10,14,17,20]:
			f.tick((hour*60.0-f.minute_of_day)/f.GAME_MINUTES_PER_SECOND)
			for i in f.trail.STOPS[area].size():
				var stop:Array=f.trail.STOPS[area][i]
				region.avatar=stop[0]
				var id:String=f.trail._supply(region,i)
				var held:int=f.item_count(id)
				var before:int=f.vitals.stamina
				f.trail.harvest(region)
				add("trail_attempt")
				if f.item_count(id)==held:continue
				f.trail.harvest(region)
				check(f.item_count(id)==held+1,"no repeat gathering")
				found+=1
				rare+=int(stop[1]=="root")
				price+=catalog.get(id,0)
				cost+=before-f.vitals.stamina
		f.sleep_until_morning()
	region.close_region()
	report("TRAIL_"+area,{"found":found,"roots":rare,"value":price,"energy":cost})
