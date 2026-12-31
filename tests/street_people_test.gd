extends SceneTree
## No rendering needed. Check the road actually walked, including both sides
## of the tent, the stream bridges and the return from each table.
const Street=preload("res://scripts/street_people.gd")
const Map=preload("res://scripts/district.gd")
const Food=preload("res://scripts/eateries.gd")
const Farm=preload("res://scripts/game_state.gd")
var farm:=Farm.new()
var errors:=0
var samples:=0
var chores:={}
var seated:={}
var ordered:={}
var ids:={}

func check(ok:bool,note:String) -> void:
	if ok: return
	errors+=1
	if errors<=12: printerr("FAIL ",note)

func _initialize() -> void:
	for id in ["village","westfield"]:
		for m in [0,119,355]:
			farm.minute_of_day=m
			check(Street.people(id,farm).is_empty(),"after midnight")
		for date in [1,2,29,57,85]:
			farm.day=date
			walk(id)
	check(Street.people("coast",farm).is_empty(),"no extra workers in other areas")
	check(ids.size()==22,"six hosts, six regulars, four walkers, six helpers")
	check(ordered.size()==Food.PLACES.size(),"customers ask for a dish by name")
	check(seated.size()==Food.PLACES.size(),"all eateries and cafe get customers")
	check(chores.has("cook") and chores.has("shovel") and chores.has("shelter"),"day jobs and seasons")
	farm.day=1
	farm.minute_of_day=1130
	farm._clock_fraction=0.75
	var before:=farm.snapshot()
	var evening:=Street.people("village",farm)
	check(farm.snapshot()==before,"no time, sale or inventory mutations")
	var loaded:=Farm.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(before))),"restore game")
	check(Street.people("village",loaded)==evening,"clock alone restores the same dinners")
	for i in Food.PLACES.size():
		var venue:Dictionary=Food.PLACES[i]
		for time in [venue.start-1,venue.start,venue.end-1,venue.end%1440]:
			farm.minute_of_day=time
			var count:=0
			for p in Street.people("village",farm):
				if p.id=="cook_%d"%i:
					count+=1
					check(p.name.contains(venue.host),"keeper matches menu")
			check(count==int(Food.is_open(i,farm)),"keeper matches venue hours "+venue.title)
	after_purchase()
	print("STREET PEOPLE ",samples," positions at ",ids.size()," neighbours, ",errors," failures")
	quit(int(errors!=0))

func walk(id:String) -> void:
	var prior:={}
	for minute in range(360,1440):
		farm.minute_of_day=minute
		farm._clock_fraction=0.375
		var positions:={}
		var waiting:Array[Vector2]=[]
		for p in Street.people(id,farm):
			samples+=1
			var point:Vector2=p.pos
			var key:String=p.id
			ids[key]=true
			check(not positions.has(key),"same person twice "+key)
			check(point.is_finite() and Map.limits(id).grow(-6).has_point(point),"outside map "+key)
			check(not Map.blocked(id,point),"blocked %s at %s"%[key,point])
			check(not p.label.is_empty() and not p.line.is_empty() and p.lesson=="","speech "+key)
			check(p.opacity>=0 and p.opacity<=1 and p.facing.is_finite(),"visible "+key)
			if prior.has(key):
				var distance:float=point.distance_to(prior[key])
				check(distance<=31.001,"jump %s at %s from %s to %s"%[key,minute,prior[key],point])
				if distance>0.1:
					var n:=ceili(distance/4.0)
					for j in range(1,n):
						var along:=point.lerp(prior[key],float(j)/n)
						check(not Map.blocked(id,along),"through obstacle %s at %s"%[key,along])
			if not p.walking:
				for other in waiting:
					check(point.distance_to(other)>=16,"shared seat "+key)
				waiting.append(point)
				chores[p.activity]=true
				if p.has("remark"):
					check(p.line.contains(p.remark.trim_suffix(" 주세요!")),"order matches speech bubble")
					ordered[p.spot]=true
				if key.begins_with("visitor_") and p.activity=="lunch":
					seated[p.spot]=true
					var available:=false
					for i in Food.PLACES.size():
						if Food.PLACES[i].title==p.spot: available=Food.is_open(i,farm)
					check(available,"served at closed shop "+key)
			positions[key]=point
		prior=positions

func after_purchase() -> void:
	var f:=Farm.new()
	f.coins=1200000
	f.day=561
	for d in f.coop.SHIFT_LIMIT:
		for i in Street.WORKERS.size(): f.coop.act(f,i)
		f.sleep_until_morning()
	f.minute_of_day=600
	var before:=Street.people("westfield",f)
	for i in Street.WORKERS.size(): f.coop.upgrade(f,i)
	var after:=Street.people("westfield",f)
	check(after.size()==6 and before.size()==6,"six independent volunteers")
	for i in mini(before.size(),after.size()):
		check(before[i].name!=after[i].name,"new role at acquired site")
		check(before[i].id==after[i].id and before[i].pos==after[i].pos,"same person after purchase, no jump")
	check(after[4].name=="지원자 은실" and after[4].label=="일자리 문의","new owner must hire before anyone sells")
	var shop=f.coop.shop
	f.add_item("wood",9)
	f.add_item("iron",2)
	f.add_item("carrot",4)
	shop.hire(f,1)
	var first:=Street.people("westfield",f)
	check(first.size()==6 and first[4].name.ends_with("다래"),"hired candidate replaces applicant")
	shop.hire(f,1)
	check(Street.people("westfield",f)==after,"ending shift restores applicant")
	shop.hire(f,0)
	for batch in 3:
		var result:Dictionary=shop.list_goods(f,{"carrot":1})
		check(result.ok,"worker lists real sale")
		var seen_sale:=false
		for minute in 12:
			for p in Street.people("westfield",f):
				if p.id=="helper_4" and p.label in ["채소 고르기","손님 맞이"]: seen_sale=true
			f.tick(1.0)
		check(seen_sale,"active seller")
		f.tick(result.minutes-12)
		var seen_receipt:=false
		for minute in 5:
			for p in Street.people("westfield",f):
				if p.id=="helper_4" and p.label=="정산 기다리기": seen_receipt=true
			f.tick(1.0)
		check(seen_receipt,"receipt dialogue")
		f.coop.act(f,4)
		if batch!=1:
			f.coop.upgrade(f,4)
			shop.hire(f,shop.staff.size())
	check(shop.staff.size()==3,"all three on staff")
	f.minute_of_day=600
	var before_draw:=f.snapshot()
	var team:=Street.people("westfield",f)
	check(team.size()==8,"three staff and five other workers")
	for i in 3:
		var data:Dictionary=shop.PEOPLE[i]
		var person:Dictionary=team[4+i]
		check(person.name.ends_with(data.name) and person.sheet==data.sheet and person.frame==data.frame,"portrait and hire match")
	check(before_draw==f.snapshot(),"world display never awards money or consumes goods")
	var restored:=Farm.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(before_draw))) and Street.people("westfield",restored)==team,"world restores staff at the same place")
	for m in range(360,1440,2):
		f.minute_of_day=m
		var staff:=Street.people("westfield",f)
		for i in staff.size():
			var person:Dictionary=staff[i]
			if not person.id.begins_with("clerk_") and person.id!="helper_4": continue
			check(m>=412 and m<Street.Sun.sun_times(f.day).y-36,"daily staffing window")
			check(not Map.blocked("westfield",person.pos),"clear work path")
			check(person.pos.distance_to(Map.entrance(Map.SITES[4]))>=40,"leave the entry clear")
			for j in i:
				check(person.pos.distance_to(staff[j].pos)>38,"no shared staff workspace")
