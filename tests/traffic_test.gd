extends SceneTree
const Traffic=preload("res://scripts/traffic.gd")
const Farm=preload("res://scripts/game_state.gd")
const District=preload("res://scripts/district.gd")
const Region=preload("res://scripts/region_map.gd")
var checks:=0
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<10: printerr("FAIL ",note)
		failures+=1

func sample_routes(t,area)->void:
	var bridges:={}
	for key in t._routes:
		var route=t._routes[key]
		var clear:=true
		var loops:=true
		for j in ceili(route.length):
			var pos:Vector2=route.at(j)
			if pos.x>=31 and pos.x<=District.TOWN.end.x-7 and area.blocked(pos): clear=false
			if absf(pos.x-District.RIVER_X)<2:
				for y in District.BRIDGES:
					if absf(pos.y-y)<20: bridges[y]=true
			if pos.distance_to(route.at(j+1))>1.3: loops=false
		check(clear,"avoids footprints "+key)
		check(loops,"closed course "+key)
	check(bridges.size()==3,"all three bridges used")

func run()->void:
	var farm=Farm.new()
	var t=Traffic.new()
	var area=Region.new()
	root.add_child(area)
	farm.minute_of_day=600
	area.open_region(farm,"village")
	t.reset(farm)
	var clear_count:int=t.vehicles.size()
	var clear_speed:float=t.vehicles[0].speed
	var kinds:={}
	for v in t.vehicles: kinds[v.kind]=true
	check(kinds.size()==11,"eleven kinds on a clear morning")
	sample_routes(t,area)
	var messages:={}
	var stops:={}
	var touched:={}
	var day1:=farm.snapshot()
	var blocked:=false
	var jumped:=false
	var first:={}
	for v in t.vehicles: first[v.id]=v.pos
	for second in 185:
		farm.minute_of_day=600+second
		var people:Array=area.residents()
		for tick in 4:
			t.advance(0.25,farm,Vector2(58,180),people)
			for v in t.vehicles:
				var p:Vector2=v.pos
				if p.x>31 and p.x<District.TOWN.end.x-7 and area.blocked(p): blocked=true
				if first[v.id].distance_to(p)>32: jumped=true
				first[v.id]=p
				if v.action!="":
					messages[v.action]=true
					if v.action=="승하차": stops[roundi(p.x/10)]=true
					if v.speed!=0: touched[v.id]=true
	for v in t.vehicles: check(v.length>1600.0,"sustained travel "+str(v.id))
	check(not blocked,"terrain respected when moving")
	check(not jumped,"continuous movement")
	check(touched.is_empty(),"vehicle stationary for each service")
	for name_ in ["마트 상차","장터 배달","농협 상차","마을 배달","기름 상차","난방유 배달","승하차"]:
		check(messages.has(name_),name_)
	for x in [1254, 4560, 6401, 2608, 1887]:
		check(stops.has(roundi(float(x)/10)),"bus stop "+str(x))
	farm.minute_of_day=600
	check(day1==farm.snapshot(),"ambient simulation never changes farm")
	farm.day=5
	t.reset(farm)
	check(t.vehicles.size()>clear_count,"more vehicles on market day")
	check(t.vehicles[0].speed<clear_speed,"slow down on a wet market day")
	farm.day=87
	t.reset(farm)
	check(t.vehicles[0].speed<clear_speed and t.vehicles.size()<clear_count,"less traffic in snow")
	farm.day=1
	t.reset(farm)
	var rider=t.vehicles[3]
	var forward:Vector2=rider.pos+rider.dir*43
	for step in 18: t.advance(0.05,farm,forward,[])
	check(rider.yielding and rider.speed<0.5 and rider.pos.distance_to(forward)>=20,"wait for crossing player")
	for step in 40: t.advance(0.05,farm,Traffic.FAR,[])
	check(rider.speed>20,"resumes on clear lane")
	t.reset(farm)
	rider=t.vehicles[3]
	for step in 18: t.advance(0.05,farm,Traffic.FAR,[{"pos":forward}])
	check(rider.yielding and rider.speed<0.5,"wait for a resident")
	var x0:Vector2=rider.pos
	t.advance(-1.0,farm,Traffic.FAR,[])
	t.advance(NAN,farm,Traffic.FAR,[])
	check(rider.pos==x0,"no invalid deltas")
	farm.minute_of_day=30
	t.reset(farm)
	check(t.vehicles.size()>0 and t.vehicles.size()<=5,"quiet overnight service")
	t.reset(null)
	check(t.vehicles.is_empty(),"leaving town clears vehicles")
	area.close_region()
	area.queue_free()
	await process_frame
	print("TRAFFIC ",checks," checks, ",failures," failures")
	quit(int(failures>0))
