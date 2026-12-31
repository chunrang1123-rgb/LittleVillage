extends SceneTree
## In-game yard, lighting, village schedule and collision geometry.
const Scene = preload("res://scenes/main.tscn")
const Art = preload("res://scripts/minhwa_art.gd")
const Yard = preload("res://scripts/family_yard.gd")
var checks := 0
var failures := 0
var w
var farm
var family

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, title: String) -> void:
	checks+=1
	if ok: return
	failures+=1
	if failures<=10: printerr("FAIL ",title)

func sample(day: int,minute: int,fraction:=0.0) -> Array[Dictionary]:
	farm.day=day
	farm.minute_of_day=minute
	farm._clock_fraction=fraction
	var output: Array[Dictionary]=[]
	Yard.queue(w,output)
	return output

func _route_checks() -> void:
	# Staggered walk lanes must remain usable with all home expansions.
	for level in range(1,4):
		farm.home_level=level
		var previous: Array[Dictionary]=[]
		for step in range(180):
			var items:=sample(118,540+step/5,float(step%5)*0.2)
			if items.size()!=3:
				check(false,"weekend attendance")
				break
			for i in items.size():
				var p: Vector2=items[i].position
				check(w.Courtyard.YARD.has_point(p) and not w._is_blocked(p),"clear of walls")
				check(absf(p.x-372.0)>48.0 or p.y<287.0,"clear of gate roof")
				check(not items[i].player and items[i].y==p.y,"ordered at feet")
				for j in i: check(p.distance_to(items[j].position)>27,"separated family")
				if not previous.is_empty(): check(p.distance_to(previous[i].position)<7.0,"smooth changes")
			previous=items

func run() -> void:
	w=Scene.instantiate()
	var prefix:="user://qa_family_yard_%d_"%OS.get_process_id()
	w.options_path=prefix+"preferences.cfg"
	w.manual_path=prefix+"manual.json"
	w.night_path=prefix+"night.json"
	root.add_child(w)
	w.set_physics_process(false)
	w.title_screen.hide()
	farm=w.state
	family=farm.family
	check(sample(118,540).is_empty(),"no spontaneous family")
	for i in 6:
		family.spouse=i
		var actor:=sample(118,540)
		check(actor.size()==1 and actor[0].kin.frame==i and actor[0].kin.name==family.PEOPLE[i].name,"spouse identity")
		check(sample(113,479).size()==1 and sample(113,480).is_empty(),"weekday departure")
		check(sample(113,1019).is_empty() and sample(113,1020).size()==1,"weekday return")
		check(sample(118,1020).size()==1 and not w.regions.heart_location(farm,i).available,"no town duplicate")
	family.children.append({"name":"나래","born":118})
	check(sample(118,540).size()==1,"baby remains in the house")
	family.children[0].born=104
	var toddler:=sample(118,540)
	check(toddler.size()==2 and toddler[1].kin.small,"toddler in yard")
	check(sample(113,970).is_empty(),"young child indoors while spouse is away")
	family.children[0].born=44
	family.children.append({"name":"바다","born":82})
	var both:=sample(118,540)
	check(both.size()==3 and both[1].kin.frame==6 and both[2].kin.frame==7,"both children")
	check(sample(113,750).is_empty(),"school and work")
	check(sample(113,960).size()==2,"after school")
	check(sample(113,1020).size()==3,"evening family")
	for minute in [0,119,340,1200,1340]: check(sample(118,minute).is_empty(),"indoors at night")
	for date in [114,197]: check(sample(date,420).is_empty(),"rain or snow")
	check(sample(209,1090).is_empty(),"earlier winter sunset")
	check(sample(147,1090).size()==3,"late summer light")
	_route_checks()
	var fixed:=sample(118,540)
	w.player=fixed[0].position
	var overlap:=sample(118,540)
	check(overlap[0].kin.opacity<0.6 and overlap[0].kin.show_name,"player remains visible")
	check(not overlap[1].kin.show_name and not overlap[2].kin.show_name,"one label only")
	w.player=fixed[1].position-Vector2(0,15)
	var passing:=sample(118,540)
	check(passing[1].kin.show_name and absf(passing[1].kin.tag.x-passing[1].position.x)>30,"name clears player's face")
	w.player=w.START_POSITION
	for action in ["water","forage","rest"]:
		farm.day=118
		family.help_day=118
		family.help_kind=action
		var prior: Dictionary=farm.snapshot()
		var expected: String={"water":"water","forage":"gather","rest":"warm"}[action]
		var acts:={}
		for tick in 25:
			for entry in sample(118,540+tick):
				if entry.kin.activity==expected: acts[entry.kin.frame]=true
		check(acts.size()==3,"all helpers take part "+action)
		var reread:=sample(118,540)
		check(prior==farm.snapshot() and reread==sample(118,540),"presentation never awards goods "+action)
		check(sample(119,540)[0].kin.help=="","work animation resets")
	farm.day=118
	family.children[1].born=103
	w.queue_redraw()
	await process_frame
	await process_frame
	w.queue_free()
	await process_frame
	Art.clear_cache()
	print("FAMILY YARD ",checks," checks, ",failures," failures")
	quit(int(failures!=0))
