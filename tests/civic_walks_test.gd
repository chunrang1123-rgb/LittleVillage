extends SceneTree
const Walks=preload("res://scripts/civic_walks.gd")
const Area=preload("res://scripts/region_map.gd")
const Farm=preload("res://scripts/game_state.gd")
const Street=preload("res://scripts/street_people.gd")
const Neighbors=preload("res://scripts/village_day.gd")
var errors:=0
var count:=0
var seen:={}
var collisions:={}
var area:=Area.new()
var f:=Farm.new()

func check(ok:bool,note:String) -> void:
	if ok: return
	errors+=1
	if errors<12: printerr("FAIL ",note)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(area)
	area.id="village"
	for day in [1,2,4,5,29,42,57,85,98]:
		f.day=day
		walk()
	f.day=1
	f.minute_of_day=504
	f._clock_fraction=0.25
	var before:=f.snapshot()
	var batch:=Walks.people(f)
	check(batch.size()==3 and batch[0].activity=="deliver","morning handoff and both patrols")
	for i in [0,2,5]: check(Walks.bulletin(f,i).is_empty(),"no fabricated round")
	for i in 3:
		var office:int=[1,4,3][i]
		var reading:=Walks.bulletin(f,office)
		check(reading.get("pos")==batch[i].pos and batch[i].name in reading.text and batch[i].label in reading.text,"map shows the correct person")
	for t in [360,479,760,1351,0,119]:
		f.minute_of_day=t
		var notice:=Walks.bulletin(f,1)
		check(not notice.has("pos") and notice.text.ends_with("14:00" if t==760 else "08:00"),"next delivery including midnight")
		check(("다음 날" in notice.text)==(t<360 or t>840),"day label")
	f.minute_of_day=504
	check(before==f.snapshot(),"sampling a route cannot change inventory, money, clock or letters")
	var loaded:=Farm.new()
	check(collisions.is_empty(),"overlapping stationary villagers "+str(collisions))
	check(loaded.restore(JSON.parse_string(JSON.stringify(before))),"save restores")
	check(Walks.people(loaded)==batch,"rounds resume from farm time")
	for spot in ["감나무집","기와집","돌담집","식당가","시장 소화기","식당","마을 소화전","야간 순찰"]:
		check(seen.has(spot),"missing "+spot)
	for minute in [0,119,359,1440,1559]:
		f.minute_of_day=minute
		check(Walks.people(f).is_empty(),"after hours")
	area.queue_free()
	await process_frame
	print("CIVIC WALKS ",count," samples, ",errors," failures")
	quit(int(errors>0))

func walk() -> void:
	var last:={}
	var doors:={}
	var neighbors:=Neighbors.new()
	var rounds:={}
	for minute in range(360,1440):
		f.minute_of_day=minute
		f._clock_fraction=0.375
		var positions:={}
		var waiting:=[]
		var batch:=Walks.people(f)
		if not batch.is_empty():
			for other in neighbors.residents(f)+Street.people("village",f):
				if not other.walking: waiting.append(other)
		for person in batch:
			count+=1
			var key:String=person.id
			var p:Vector2=person.pos
			check(not positions.has(key),"duplicate worker "+key)
			check(not area.blocked(p),"blocked %s at %s %s"%[key,p,minute])
			check(person.opacity>=0.0 and person.opacity<=1.0 and person.facing.is_finite(),"opacity or facing")
			check(person.line!="" and person.label!="" and person.lesson=="","occupation details")
			seen[person.spot]=true
			seen[person.label]=true
			if last.has(key):
				check(last[key].distance_to(p)<=Walks.STAFF[["courier","constable","firefighter"].find(key)][3]+0.01,"shift jump %s %s %s %s"%[key,minute,last[key],p])
				for i in range(1,7):
					var middle:Vector2=p.lerp(last[key],i/7.0)
					check(not area.blocked(middle),"crossed wall %s at %s %s"%[key,middle,minute])
			else:
				doors[key]=p
				rounds[key]=rounds.get(key,0)+1
				check(not person.walking,"begins on doorstep "+key)
				check(person.activity=="inspect","checks in before leaving")
				check(person.label in ["편지 분류","순찰 준비","장비 확인"],"shift start")
			if person.has("drop"):
				check(person.id=="courier" and person.drop>=0 and person.drop<=1 and not person.walking,"only stationary courier puts letters in boxes")
			if not person.walking:
				for other in waiting:
					if other.pos.distance_to(p)<16:
						var label:String=key+person.spot+" "+other.id+" "+other.spot
						collisions[label]=int(collisions.get(label,0))+1
				waiting.append(person)
			positions[key]=p
		# A long route must never time out in the street, even in snow.
		for key in last:
			if not positions.has(key):
				check(last[key]==doors[key],"return to station %s on day %d at %d"%[key,f.day,minute])
		last=positions
	check(last.is_empty(),"all staff checked in by midnight")
	check(rounds=={"courier":2,"constable":6,"firefighter":4},"complete daily rounds "+str(rounds))
