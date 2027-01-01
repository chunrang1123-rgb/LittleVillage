extends RefCounted
## Public road traffic lives only while visiting the village. It never changes
## the farm clock, the player's inventory or a resident's saved itinerary.
const District=preload("res://scripts/district.gd")
const FUEL=Vector2(762,-327)
const MART=Vector2(481,10)
const COOP=Vector2(466,1124)
const WIDTHS:={"bike":30,"scooter":37,"car":57,"pickup":63,"mart":62,"coop":64,"oil":71,"bus":77,"taxi":56,"kick":27,"tiller":60}
const SPEEDS:={"bike":39.0,"scooter":55.0,"car":73.0,"pickup":63.0,"mart":61.0,"coop":60.0,"oil":57.0,"bus":61.0,"taxi":74.0,"kick":43.0,"tiller":32.0}
# Route, start and end of service, first position near a landmark.
# Multiple buses and cars share the main street with the delivery rounds.
const DUTIES:=[
	["oil","fuel",360,1190,749,-127],
	["mart","grocer",360,1200,910,134],
	["coop","grain",360,1120,629,1192],
	["bike","through",360,1150,309,165],
	["scooter","through",360,1300,1369,202],
	["pickup","through",360,1370,1695,187],
	["car","through",360,1560,2337,171],
	["bus","school",360,1260,2855,1569],
	["car","through",390,1560,3324,143],
	["pickup","ridge",360,1170,3411,-717],
	["kick","through",360,1180,4588,180],
	["bike","school",410,1140,4644,1037],
	["taxi","through",360,1560,5021,180],
	["bus","through",360,1300,2597,154],
	["kick","ridge",425,1090,953,-686],
	["car","through",420,1150,4052,156],
	["tiller","grain",360,1120,1317,1044],
	["pickup","through",390,1170,2849,163],
	["scooter","through",415,1200,4514,198],
	["car","through",380,1230,1424,226],
	["taxi","through",360,1480,5902,160],
	["scooter","through",405,1320,6725,171],
	["bus","through",390,1310,5106,191],
	["car","through",405,1560,7270,158]
]
var vehicles:Array=[]
var _routes:={}
var _active:={}
var _day:=-1
var _minute:=-1
var _weather:=""
var _market:=false
var _retire:={}
const FAR:=Vector2(-20000,-20000)

# Fit short quadratic corners, retaining the intervening road segments.
class Route:
	var course:=Curve2D.new()
	var length:=0.0
	var stops:=[]
	func _init(points:Array)->void:
		course.bake_interval=3.0
		for i in points.size():
			var here:Vector2=points[i]
			var prev:Vector2=points[posmod(i-1,points.size())]
			var next:Vector2=points[(i+1)%points.size()]
			var bend:=minf(24,minf(here.distance_to(prev),here.distance_to(next))*0.38)
			var a:=here.move_toward(prev,bend)
			var b:=here.move_toward(next,bend)
			course.add_point(a,Vector2.ZERO,(here-a)*(2.0/3.0))
			course.add_point(b,(here-b)*(2.0/3.0))
		course.add_point(course.get_point_position(0))
		length=course.get_baked_length()
	func at(d:float)->Vector2:
		return course.sample_baked(fposmod(d,length))
	func heading(d:float)->Vector2:
		return at(d-4).direction_to(at(d+4))
	func halt(at_point:Vector2,message:String,seconds:float)->void:
		stops.append({"d":course.get_closest_offset(at_point),"text":message,"seconds":seconds})

static func _points(values:Array)->Array:
	var positions:=[]
	for i in range(0,values.size(),2): positions.append(Vector2(values[i],values[i+1]))
	return positions

# In screen coordinates positive y is south, the right of eastbound traffic.
static func _main(east:bool,from_x:int,to_x:int)->Array:
	var road:Array=District.TOWN_ROADS[0]
	var list:=[]
	for i in range(1,road.size()-1,2):
		if road[i]<from_x or road[i]>to_x: continue
		list.append(Vector2(road[i],road[i+1]+(11 if east else -11)))
	if not east: list.reverse()
	return list

func _build()->void:
	if not _routes.is_empty(): return
	# Two ends turn beyond the camera crop. No teleport across the map.
	var end_x:=int(District.TOWN.end.x+76)
	var trunk:=Route.new(_main(true,0,end_x)+_points([end_x,191,end_x,169])+_main(false,0,end_x)+_points([-64,169,-64,191]))
	if end_x>6401: trunk.halt(Vector2(6401,191),"승하차",6.0)
	trunk.halt(Vector2(1254,191),"승하차",5.8)
	trunk.halt(Vector2(4560,169),"승하차",5.2)
	_routes.through=trunk
	_routes.ridge=Route.new(_points([299,169,337,-5,344,-205,437,-334,642,-682,1166,-688,1580,-673,1998,-625,2350,-708,2942,-776,3360,-715,3694,-739,4064,-739,4462,-675,4274,-418,4190,-147,4194,41,4370,169])+_main(false,459,4070))
	# The grocer's apron is a short loop; the loading bay stays off the lane.
	var grocer:=Route.new(_points([990,169,644,169,561,52,536,10,429,10,392,78,392,171])+_main(true,462,2290)+_points([2282,186,2092,374,1868,488,1678,479,1646,472,1513,452,1206,508,981,524,966,306,955,202]))
	grocer.halt(MART,"마트 상차",4.4)
	grocer.halt(Vector2(1646,463),"장터 배달",4.6)
	_routes.grocer=grocer
	var grain:=Route.new(_points([804,1086,592,1201,350,1104,128,1164,-118,1164,-118,1186,130,1186,348,1124,590,1223,816,1106,1221,1106,1711,1121,2124,944,2514,856,2503,644,2486,393,2295,182])+_main(false,944,2035)+_points([931,169,958,517,844,772]))
	grain.halt(COOP,"농협 상차",4.8)
	grain.halt(Vector2(1362,1051),"마을 배달",4.0)
	_routes.grain=grain
	var fuel:=Route.new(_points([2010,149,1976,169])+_main(false,944,1906)+_points([749,169,749,-86,770,-293,770,-327,746,-327,746,-293,724,-86,724,162,640,169,487,169,298,169,337,-5,344,-205,437,-329,644,-682,1166,-688,1580,-673,1998,-625,2028,-506,2037,-364]))
	fuel.halt(FUEL,"기름 상차",5.0)
	fuel.halt(Vector2(927,-691),"난방유 배달",4.5)
	_routes.fuel=fuel
	var school:=Route.new(_points([2281,191,2362,191])+_main(true,2498,4403)+_points([4617,458,4572,789,4626,1020,4064,1141,3659,1141,3482,1104,3042,1178,2950,1388,2980,1586,2608,1575,2335,1574,1985,1596,1742,1506,1742,1359,1723,1114,2120,925,1830,711,1884,488,1963,441,2112,387]))
	school.halt(Vector2(2608,1566),"승하차",5.6)
	school.halt(Vector2(1887,491),"승하차",5.8)
	_routes.school=school

func _running(id:int,m:int)->bool:
	var duty:Array=DUTIES[id]
	if id>=20 and District.TOWN.end.x<3460: return false
	if id>=17 and id<=19 and not _market: return false
	if duty[0] in ["bike","kick"] and _weather=="Snow" and id!=3: return false
	if duty[0]=="oil" and _weather=="Snow": return m<1320
	return m>=duty[2] and m<duty[3]

func _spawn(id:int,avatar:Vector2)->void:
	var job:Array=DUTIES[id]
	var kind:String=job[0]
	var track:Route=_routes[job[1]]
	var d:=track.course.get_closest_offset(Vector2(job[4],job[5]))
	# Different afternoons start on another leg, not at the morning loading bay.
	d=fposmod(d+float(posmod(_minute-360,240))*float(SPEEDS[kind])*0.33,track.length)
	for j in 48:
		var origin:=track.at(d)
		var fits:=avatar.distance_squared_to(origin)>720*720 and absf(origin.x-58)>70 and absf(origin.x-District.TOWN.end.x+34)>70
		if fits:
			for other in vehicles:
				if origin.distance_squared_to(other.pos)<100*100:
					fits=false
					break
		if fits:
			var base:float=SPEEDS[kind]
			if _weather=="Rain": base*=0.83
			elif _weather=="Snow": base*=0.67
			if _market: base*=0.92
			var v:={"id":id,"kind":kind,"pos":origin,"dir":track.heading(d),"speed":base,"action":"",
				"yielding":false,"route":track,"d":d,"limit":base,"rest":0.0,"wait":0.0,
				"width":float(WIDTHS[kind]),"length":0.0,"bias":0.0,"pass":0.0,"shift":0.0,"passes":0,"queued":0.0,"priority":0.0}
			vehicles.append(v)
			_active[id]=v
			return
		d=fposmod(d+147.0,track.length)

func reset(farm)->void:
	vehicles.clear()
	_active.clear()
	_retire.clear()
	_day=-1
	_minute=-1
	if farm==null: return
	_build()
	_service(farm,FAR)

func _service(farm,avatar:Vector2)->void:
	var minute:int=farm.minute_of_day
	if _minute==minute and _day==farm.day: return
	_day=farm.day
	_minute=minute
	_weather=farm.weather_name()
	_market=_day%5==0
	var m:=minute+1440 if minute<360 else minute
	for id in DUTIES.size():
		if _running(id,m):
			_retire.erase(id)
			if not _active.has(id): _spawn(id,avatar)
		elif _active.has(id):
			_retire[id]=true

func advance(delta:float,farm,avatar:Vector2,people:Array)->void:
	if farm==null or not is_finite(delta) or delta<=0.0: return
	if _day<0: reset(farm)
	_service(farm,avatar)
	# A duty ending off camera must never make a nearby truck disappear.
	for id in _retire.keys():
		var old:Dictionary=_active[id]
		if avatar.distance_squared_to(old.pos)<720*720: continue
		vehicles.erase(old)
		_active.erase(id)
		_retire.erase(id)
	var walkers:=PackedVector2Array()
	for p in people:
		if p.get("opacity",1.0)>0.45: walkers.append(p.pos)
	var remaining:=minf(delta,1.0)
	while remaining>0.00001:
		var dt:=minf(remaining,0.05)
		for vehicle in vehicles: _drive(vehicle,dt,avatar,walkers)
		remaining-=dt

# Clamp the distance so a long rendered frame cannot skip a service stop.
func _drive(v:Dictionary,dt:float,avatar:Vector2,walkers:PackedVector2Array)->void:
	if v.rest>0:
		v.rest=maxf(0,v.rest-dt)
		return
	v.action=""
	v.yielding=false
	var route:Route=v.route
	var d:float=v.d
	var heading:Vector2=v.dir
	var speed:float=v.limit
	var bend:=heading.dot(route.heading(d+24.0))
	if bend<0.87: speed*=clampf(0.53+bend*0.36,0.38,0.87)
	var due:={}
	var gap:=100000.0
	if v.kind in ["bus","mart","oil","coop"]:
		for stop in route.stops:
			var dist:=fposmod(stop.d-d,route.length)
			if dist<0.0001 or dist>=gap: continue
			gap=dist
			due=stop
		speed=minf(speed,sqrt(185.0*gap))
	var safe:=_space(v,avatar,walkers,dt)
	if safe<43:
		v.yielding=true
		speed=minf(speed,sqrt(200.0*safe))
	v.speed=move_toward(v.speed,speed,dt*(138.0 if v.speed>speed else 67.0))
	var step:=minf(v.speed*dt,safe)
	if step<0.01 and safe<0.01: v.speed=0.0
	if step>=gap:
		step=gap
		v.rest=due.seconds
		v.passes+=1
		v.action=due.text
		v.yielding=false
		v.speed=0.0
	v.queued=v.queued+dt if step<0.005 else 0.0
	v.priority=maxf(0,v.priority-step)
	v.length+=step
	v.d=fposmod(d+step,route.length)
	v.dir=route.heading(v.d)
	var shift:=move_toward(v.bias,v.shift if v.pass>0 else 0.0,dt*22.0)
	var base:=route.at(v.d)
	var lateral:=Vector2(-v.dir.y,v.dir.x)
	if absf(base.x-District.RIVER_X)<62:
		var limit:float=16.0
		for y in District.BRIDGES:
			if absf(base.y-y)<23:
				if absf(lateral.y)>0.5:
					shift=clampf(shift*lateral.y,y-limit-base.y,y+limit-base.y)/lateral.y
	if not is_zero_approx(shift) and District.blocked("village",base+lateral*shift): shift=0
	v.bias=shift
	v.pos=base+lateral*shift
	if step>0.0: v.pass=maxf(0.0,v.pass-step)

# Project traffic and pedestrians onto our direction. A stopped pedestrian on
# the lane gets a complete halt first, then a cautious pass on the clear side.
func _space(v:Dictionary,avatar:Vector2,walkers:PackedVector2Array,dt:float)->float:
	var gap:=10000.0
	var half:float=v.width*0.5
	var heading:Vector2=v.dir
	var pos:Vector2=v.pos
	for other in vehicles:
		if v.id==other.id: continue
		var offset:Vector2=other.pos-pos
		if offset.length_squared()>15000: continue
		var ahead:=offset.dot(heading)
		if ahead<0: continue
		var side:=absf(heading.cross(offset))
		var alignment:=heading.dot(other.dir)
		if alignment< -0.90:
			if side<17.0 and ahead<76 and v.pass<=0.0:
				v.shift=8.0
				v.pass=85.0
			continue
		if alignment<0.45:
			# If approaches and departures form a stopped triangle, release
			# a single waiting turn in stable ID order. Never pass a queue
			# straight through the vehicle directly in front.
			if v.queued>2.0 and other.queued>1.0 and v.id<other.id and other.priority<=0.0 and side>13:
				v.priority=45.0
			if v.priority>0 and side>13 and other.priority<=0.0: continue
			# Crossing traffic with the shortest distance to the junction
			# clears it first. Stable IDs decide a tie.
			var their_ahead:float=-offset.dot(other.dir)
			if their_ahead>ahead or (is_equal_approx(their_ahead,ahead) and v.id<other.id): continue
			if side<other.width*0.5+11.0 and (alignment> -0.65 or side<15):
				gap=minf(gap,ahead-half-17)
		elif side<17.0:
			gap=minf(gap,ahead-half-other.width*0.5-7.0)
	var person:=10000.0
	var avoid:=0.0
	for i in range(-1,walkers.size()):
		var offset:Vector2=(avatar if i<0 else walkers[i])-pos
		if offset.length_squared()>9000: continue
		var ahead:=offset.dot(heading)
		var side:=heading.cross(offset)
		if ahead<0.0 or absf(side)>13.0: continue
		if ahead-half-10.0<person:
			person=ahead-half-10.0
			avoid=-1.0 if side>0.0 else 1.0
	if person<1.5 and gap>1.5:
		v.wait+=dt
		if v.wait>1.65 and v.pass<=0:
			v.shift=avoid*16.0
			v.pass=half*2.0+48.0
	elif person>4: v.wait=0.0
	if v.pass>0 and absf(v.bias)>12.5 and v.wait>1.65: person=1000.0
	return maxf(0.0,minf(gap,person))
