extends SceneTree

const Region = preload("res://scripts/region_map.gd")
const Work = preload("res://scripts/regional_work.gd")
const Farm = preload("res://scripts/game_state.gd")
const Shore = preload("res://scripts/shore_life.gd")
var area := Region.new()
var farm := Farm.new()
var failure_count := 0
var samples := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool,label:String) -> void:
	if not ok:
		failure_count+=1
		if failure_count<8: printerr("FAIL ",label)

func resident(id:String,minute:int,fraction:=0.0)->Dictionary:
	farm.minute_of_day=minute
	farm._clock_fraction=fraction
	return Work.person(id,farm,Region.NPC[id][1],Region.NPC_ART[id].x)

func clear_of_services(id:String,p:Vector2)->bool:
	if area.blocked(p): return false
	for gate in Region.GATES[id]:
		if p.distance_to(gate[1])<=Region.REACH: return false
	if id in Region.FISHING and p.distance_to(Region.FISHING[id])<=Region.REACH: return false
	if id=="range" and p.distance_to(Region.MINE)<=Region.REACH: return false
	if id=="coast" and p.distance_to(Shore.FISHER)<=Region.REACH: return false
	if id=="backmountain" and p.distance_to(Region.HILLSIDE)<=Region.REACH: return false
	return true

func sample(id:String,day:int)->void:
	farm.day=day
	var key:="%s day %d" % [id,day]
	var start:=resident(id,360)
	check(start.pos==Region.NPC[id][1] and start.frame==Region.NPC_ART[id].x,key+" dawn")
	check(resident(id,0).is_empty() and resident(id,119,0.99).is_empty(),key+" after midnight")
	var before:=resident(id,685,0.77)
	var previous:Vector2=start.pos
	var walking:=0
	var jobs:={}
	var left:=false
	var faded:=false
	for minute in range(360,1220):
		var person:=resident(id,minute)
		if person.is_empty():
			left=true
			continue
		samples+=1
		if left or person.pos.distance_to(previous)>Work.SPEED+0.002:
			check(false,key+" discontinuity at "+str(minute))
		if not clear_of_services(id,person.pos):
			check(false,key+" invalid path at "+str(person.pos))
		if person.walking: walking+=1
		else: jobs[person.activity]=true
		if person.opacity<1.0: faded=true
		previous=person.pos
	check(left and faded and walking>=40,key+" trip home and active movement")
	check(jobs.has("lunch") and jobs.size()>=3,key+" lunch and shifts")
	check(resident(id,685,0.77)==before,key+" reconstruct from clock")
	check(before.id==id and not before.label.is_empty() and not before.line.is_empty(),key+" text")
	farm.minute_of_day=379
	farm._clock_fraction=0.5
	var snapshot:=farm.snapshot()
	var a:=resident(id,379,0.5)
	check(snapshot==farm.snapshot() and a.pos.is_finite(),key+" no save mutation")

func run()->void:
	root.add_child(area)
	check(Work.person("village",farm,Vector2.ZERO,1).is_empty(),"village separate")
	for id in Work.STOPS:
		area.open_region(farm,id)
		# Every season, each possible weather, and a different month of the next year.
		for day in [1,2,4,29,31,32,57,58,59,85,86,88,122]:
			sample(id,day)
		farm.day=2
		var wet:=resident(id,615)
		farm.day=1
		check(wet!=resident(id,615),"rain changes work "+id)
		var dawn:=resident(id,360)
		var motion:=false
		for m in range(360,370):
			var a:=resident(id,m,0.25)
			var b:=resident(id,m,0.5)
			var dist:float=a.pos.distance_to(b.pos)
			if dist>0.0:
				motion=true
				check(dist<=Work.SPEED*0.25+0.003 and b.pos!=dawn.pos,"sub-minute motion "+id)
		check(motion,"visible work within ten seconds "+id)
		area.close_region()
	area.queue_free()
	await process_frame
	print("REGIONAL WORK ",samples," samples · ",failure_count," failures")
	quit(int(failure_count>0))
