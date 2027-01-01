extends SceneTree
## Sample the same fractional farm clock used by the village and by saves.
const Farm=preload("res://scripts/game_state.gd")
const Region=preload("res://scripts/region_map.gd")
const Visitors=preload("res://scripts/hill_visitors.gd")
const Artist=preload("res://scripts/resident_art.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const FIELDS:=["id","name","pos","frame","facing","phase","walking","activity","opacity","label","line","lesson"]
var town:=Region.new()
var farm:=Farm.new()
var names:={}
var samples:=0
var route_points:=0
var errors:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	if ok:return
	errors+=1
	if errors<=16:printerr("FAIL visitors, day %d minute %d: "%[farm.day,farm.minute_of_day],label)

func check_routes()->void:
	# Fractional movement may cross an obstacle between two clock samples.
	for route in Visitors.ROUTES:
		for j in range(1,route.size()):
			var a:Vector2=route[j-1]
			var b:Vector2=route[j]
			var steps:=ceili(a.distance_to(b))
			for k in steps+1:
				var p:=a.lerp(b,k/float(steps))
				check(not town.blocked(p),"blocked route at "+str(p))
				route_points+=1

func sample_day(day:int)->void:
	farm.day=day
	farm._clock_fraction=0.375
	var previous:={}
	var walking:={}
	var working:={}
	for minute in range(360,1320):
		farm.minute_of_day=minute
		var batch:=Visitors.people(farm)
		if minute>=540 and minute<960:check(batch.size()==4,"four daytime walkers")
		var by_id:={}
		for person in batch:
			samples+=1
			if not person.has_all(FIELDS):
				check(false,"incomplete render or dialogue data: "+str(person))
				continue
			var key:String=person.id
			var p:Vector2=person.pos
			if previous.has(key):check(p.distance_to(previous[key])<=27.01,"jump in schedule "+key)
			if person.walking:walking[key]=true
			else:working[key]=true
			check(key.begins_with("hill_") and not by_id.has(key),"unique id "+key)
			check(p.is_finite() and not town.blocked(p),"%s blocked at %s"%[key,p])
			check(person.opacity>=0.0 and person.opacity<=1.0 and person.facing.is_finite() and is_finite(person.phase),"pose "+key)
			check(not person.activity.is_empty() and not person.label.is_empty() and not person.line.is_empty(),"occupation and dialogue "+key)
			if not names.has(key):
				check(not person.name.strip_edges().is_empty() and person.name not in names.values(),"distinct name "+key)
				names[key]=person.name
				var sheet:String=person.get("sheet","neighbors")
				check(Art.world_source_box(sheet,person.frame).has_area(),"character art "+key)
			check(names[key]==person.name,"consistent name "+key)
			for other in by_id.values():check(p.distance_to(other)>1.0,"overlapping visitors "+key)
			by_id[key]=p
		previous=by_id
	check(walking.size()==4 and working.size()==4,"each visitor alternates work and walking")
	for minute in [0,90,119,120]:
		farm.minute_of_day=minute
		check(Visitors.people(farm).is_empty(),"no visitors overnight")

func residents()->Dictionary:
	var visitors:={}
	for who in town.residents():
		if not who.id.begins_with("hill_"):continue
		check(not visitors.has(who.id),"duplicate in village list "+who.id)
		visitors[who.id]=who
	return visitors

func seasonal_lines()->void:
	# Compare only clear days so changes cannot be explained by weather.
	var lines:={}
	var moved:={}
	for day in [1,29,58,86]:
		farm.day=day
		farm._clock_fraction=0.25
		farm.minute_of_day=660
		var morning:=residents()
		check(morning.size()==4,"residents include four trail visitors")
		for who in morning.values():
			if not lines.has(who.id):lines[who.id]={}
			lines[who.id][who.line]=true
			var pose:=Artist.pose(who,1.0,false)
			check(pose.walking==who.walking and is_finite(pose.lift),"renderable pose "+who.id)
		for minute in [667,724,870,941]:
			farm.minute_of_day=minute
			for who in residents().values():
				if morning.has(who.id) and morning[who.id].pos.distance_to(who.pos)>1:moved[who.id]=true
	check(moved.size()==4,"all four residents change position during the day")
	for choices in lines.values():
		check(choices.size()==4,"distinct clear-day lines for all four seasons")
	for sample in [[2,660,"Rain"],[85,660,"Snow"],[1,1060,"Clear"]]:
		farm.day=sample[0]
		farm.minute_of_day=sample[1]
		check(farm.weather_name()==sample[2],"weather fixture")
		var current:=residents()
		check(current.size()==4,"all four villagers present")
		for who in current.values():
			check(not lines[who.id].has(who.line),"weather and evening dialogue "+who.id)
			lines[who.id][who.line]=true
	farm.minute_of_day=120
	check(residents().is_empty(),"village cache clears after hours")

func conversation()->void:
	farm.day=1
	farm.minute_of_day=685
	farm._clock_fraction=0.5
	var before:=farm.snapshot()
	var people:=Visitors.people(farm)
	var loaded:=Farm.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(before))) and Visitors.people(loaded)==people,"same schedule after JSON reload")
	check(farm.snapshot()==before,"sampling is read-only")
	for who in people:
		town.avatar=who.pos+Vector2(0,12)
		if town.blocked(town.avatar):town.avatar=who.pos
		check(town._nearest().get("id")==who.id and town._resident_hint().contains(who.name),"approach "+who.id)
		for down in [true,false]:
			var key:=InputEventKey.new()
			key.keycode=KEY_T
			key.physical_keycode=KEY_T
			key.pressed=down
			root.push_input(key,true)
		check(town._conversing==who.id and town.message.contains(who.name) and town.message.contains(who.line),"T dialogue "+who.id)
		check(town._greetings.has(who.id) and town._speech_left>0,"greeting recorded "+who.id)
	check(not farm.snapshot().has("hill_walk"),"talking does not claim stamps")

func run()->void:
	farm.start_farm()
	root.add_child(town)
	town.listen(false)
	check(town.open_region(farm,"village"),"open village")
	check_routes()
	for day in [1,2,29,32,57,58,85,86]:sample_day(day)
	check(names.size()==4 and samples>0,"four stable identities")
	seasonal_lines()
	conversation()
	town.close_region()
	check(town.open_region(farm,"westfield") and residents().is_empty(),"residents stay in village")
	town.close_region()
	town.free()
	Art.clear_cache()
	print("HILL VISITORS: %d samples, %d route points, %d names, %d errors"%[samples,route_points,names.size(),errors])
	quit(int(errors>0))
