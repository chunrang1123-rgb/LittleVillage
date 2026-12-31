extends SceneTree
## Clock-driven appointments, off-map work, dialogue and traversable footpaths.
const Day = preload("res://scripts/village_day.gd")
const Map = preload("res://scripts/region_map.gd")
const State = preload("res://scripts/game_state.gd")
const Light = preload("res://scripts/seasonal_light.gd")
var farm := State.new()
var day := Day.new()
var area := Map.new()
var failures := 0
var paths := {}

func check(ok: bool, note: String) -> void:
	if ok: return
	failures+=1
	if failures<=10: printerr("FAIL ",note)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(area)
	area.id="village"
	clock_and_saves()
	appointments()
	weather_and_seasons()
	routes()
	area.queue_free()
	await process_frame
	print("VILLAGE DAY ",paths.size()," distinct route segments, ",failures," failures")
	quit(int(failures!=0))

func at(date: int, minute: int, fraction:=0.0) -> Dictionary:
	farm.day=date
	farm.minute_of_day=minute
	farm._clock_fraction=fraction
	var result:={}
	for p in day.residents(farm):
		check(not result.has(p.id),"duplicate "+p.id)
		check(not p.name.is_empty() and not p.line.is_empty() and not p.label.is_empty(),"missing introduction "+p.id)
		check(p.opacity>=0.0 and p.opacity<=1.0 and p.pos.is_finite(),"finite pose "+p.id)
		result[p.id]=p
	return result

func clock_and_saves() -> void:
	var dawn:=at(1,360)
	check(dawn.has("village") and dawn.village.pos==Map.NPC.village[1],"chief meets early visitors")
	check(at(1,0).is_empty() and at(1,119,0.999).is_empty() and at(1,120).is_empty(),"sleep and midnight are quiet")
	at(1,119,0.875)
	farm.tick(0.125)
	check(farm.day==2 and farm.minute_of_day==360 and not day.residents(farm).is_empty(),"automatic 02:00 sleep begins next itinerary")
	# Find a live walking interval, without assuming a specific route or frame rate.
	farm.day=5
	farm.minute_of_day=360
	var walker:={}
	for i in range(240):
		farm.tick(0.25)
		for p in day.residents(farm):
			if p.walking:
				walker=p
				break
		if not walker.is_empty(): break
	check(not walker.is_empty(),"resident walks while player stands still")
	if walker.is_empty(): return
	var before:=farm.snapshot()
	var now:=day.residents(farm)
	check(day.residents(farm)==now and before==farm.snapshot(),"sampling leaves time, world, items and RNG alone")
	farm.tick(0.125)
	for p in day.residents(farm):
		if p.id==walker.id:
			var dist:float=p.pos.distance_to(walker.pos)
			check(dist>0.01 and dist<=float(Day.PEOPLE[p.id][3])*0.125+0.001,"smooth fractional movement")
	var loaded:=State.new()
	check(loaded.restore(JSON.parse_string(JSON.stringify(before))),"reload farm in mid-walk")
	check(Day.new().residents(loaded)==now,"same itinerary, positions and gait after reload")
	at(85,850)
	check(day.residents(loaded)==now,"region reentry cannot restart or retain a stale daily plan")

func remark(date:int,minute:int,who:String) -> String:
	var p:Dictionary=at(date,minute).get(who,{})
	if p.is_empty(): return ""
	return Day.remark(p,minute,farm.season_name(),farm.weather_name())

func appointments() -> void:
	var market:=at(5,490)
	check(market.has("market") and not at(4,490).has("market") and not at(6,490).has("market"),"vendor appears only on market days")
	check(not at(5,1097).has("market"),"vendor packs up in evening")
	var departing:=at(1,471,0.75)
	check(at(1,465).has("child") and departing.has("child") and is_equal_approx(departing.child.opacity,0.25),"pupil fades at village edge")
	check(not at(1,472).has("child") and not at(1,472,0.01).has("child") and not at(1,720).has("child") and not at(1,927).has("child"),"pupil is away during school hours")
	check(at(1,929).has("child") and at(1,929).child.line.contains("받아쓰기"),"child comes back and shares school news")
	check(at(6,630).has("child") and at(7,630).has("child") and at(85,630).has("child"),"weekend and winter break")
	check(not at(1,1060).has("mail") and at(1,1190).has("food") and at(1,1301).is_empty(),"different closing times")
	check(at(1,530).smith.activity=="repair" and at(1,530).smith.line.contains("호미"),"smith at work")
	check(at(1,680).cook.activity=="cook" and at(1,680).cook.line.contains("국물"),"lunch service")
	check(remark(1,469,"mail").contains("편지") and remark(1,475,"village").contains("아랫집"),"morning letter exchange")
	check(remark(1,478,"village").is_empty() and remark(1,475,"mail").is_empty(),"remarks end and alternate")
	check(remark(1,962,"child").contains("다녀") and remark(1,967,"grandma").contains("손"),"school homecoming exchange")
	var shared_lines:={}
	for date in [1,29,57,85]:
		var lunch:=at(date,714)
		var job:="warm" if date==85 else "lunch"
		check(lunch.village.activity==job and lunch.grandma.activity==job,"shared lunch in season "+str(date))
		var separation:float=lunch.village.pos.distance_to(lunch.grandma.pos)
		check(separation>=20 and separation<66,"sit across from one another")
		var opening:=remark(date,714,"grandma")
		check(not opening.is_empty() and not shared_lines.has(opening) and not remark(date,720,"village").is_empty(),"seasonal remarks at real rendezvous")
		shared_lines[opening]=true
		check(remark(date,728,"grandma").is_empty(),"conversation has a quiet ending")
		var evening:=Light.sun_times(date).y
		check(at(date,evening).has("village") and not at(date,evening+23).has("village"),"retires according to sunset")

func weather_and_seasons() -> void:
	for date in [1,29,58,85,86,2]:
		var task: String={1:"hoe",29:"water",58:"harvest",85:"shovel",86:"repair",2:"inspect"}[date]
		var worker:Dictionary=at(date,690).farmer
		check(worker.activity==task,"field work depends on season and weather on day "+str(date))
	check(at(2,530).village.activity=="shelter" and at(2,530).village.covered,"chief shelters from rain")
	check(at(2,690).farmer.line.contains("물꼬"),"rain changes work dialogue")
	check(at(4,499).seeds.line.contains("바람"),"shopkeeper secures awning")
	check(at(85,361).seeds.activity=="shovel" and at(1,361).seeds.activity=="sweep","snow replaces morning sweeping")
	check(at(29,1100).has("village") and not at(85,1100).has("village"),"shorter winter day")

func check_spacing(date:int, rests:Array, conflicts:Dictionary) -> void:
	# Inspect the exact time intervals instead of sampling just on the hour.
	rests.sort_custom(func(a,b):return a[0]<b[0])
	for i in range(rests.size()):
		var a:Array=rests[i]
		for j in range(i+1,rests.size()):
			var b:Array=rests[j]
			if b[0]>=a[1]-0.0001: break
			if a[3]==b[3] or a[2].distance_squared_to(b[2])>=256.0: continue
			var key:="%s at %s and %s at %s"%[a[3],a[2],b[3],b[2]] if a[3]<b[3] else "%s at %s and %s at %s"%[b[3],b[2],a[3],a[2]]
			if not conflicts.has(key):
				conflicts[key]="D%d %.2f–%.2f"%[date,b[0],minf(a[1],b[1])]

func routes() -> void:
	# Check each unique line segment, not just its endpoints. Different weather,
	# market days and weekdays change circuits. Shared paths need only one scan.
	var conflicts:={}
	for date in range(1,113):
		var rests:=[]
		farm.day=date
		farm.minute_of_day=720
		day.residents(farm)
		for who in day._plans:
			var previous:Array=[]
			for leg in day._plans[who]:
				if not previous.is_empty() and (absf(leg[0]-previous[1])>0.0001 or leg[2]!=previous[3]):
					check(false,"D%d %s discontinuity at %.2f"%[date,who,leg[0]])
				if leg[1]<=leg[0] or leg[0]<360 or leg[1]>1440:
					check(false,"invalid interval %s %s"%[who,leg])
				var a:Vector2=leg[2]
				var b:Vector2=leg[3]
				if a.distance_to(b)>float(Day.PEOPLE[who][3])*(leg[1]-leg[0])+0.001:
					check(false,"excess speed %s %s"%[who,leg])
				previous=leg
				if a==b and leg[5]!="away": rests.append([leg[0],leg[1],a,who])
				var key:=Vector4(a.x,a.y,b.x,b.y)
				if paths.has(key): continue
				paths[key]=true
				var steps:=maxi(1,ceili(a.distance_to(b)*2.0))
				for i in range(steps+1):
					var point:=a.lerp(b,float(i)/steps)
					if area.blocked(point):
						check(false,"D%d %s blocked at %s on %s→%s"%[date,who,point,a,b])
						break
		check_spacing(date,rests,conflicts)
	for key in conflicts: check(false,"stationary overlap "+key+" "+conflicts[key])
	check(paths.size()>100,"nontrivial region coverage")
