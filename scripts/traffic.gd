extends RefCounted
## Public road traffic lives only while visiting the village. It never changes
## the farm clock, the player's inventory or a resident's saved itinerary.
const District=preload("res://scripts/district.gd")
const FUEL=Vector2(412,-94)
const MART=Vector2(260,88)
const COOP=Vector2(252,690)
const WIDTHS:={"bike":30,"scooter":37,"car":57,"pickup":63,"mart":62,"coop":64,"oil":71,"bus":77,"taxi":56,"kick":27,"tiller":60}
const SPEEDS:={"bike":39.0,"scooter":55.0,"car":73.0,"pickup":63.0,"mart":61.0,"coop":60.0,"oil":57.0,"bus":61.0,"taxi":74.0,"kick":43.0,"tiller":32.0}
# Route, start and end of service, first position near a landmark.
# Multiple buses and cars share the main street with the delivery rounds.
const DUTIES:=[
	["oil","fuel",360,1190,405,14],
	["mart","grocer",360,1200,492,155],
	["coop","grain",360,1120,340,727],
	["bike","through",360,1150,167,172],
	["scooter","through",360,1300,740,192],
	["pickup","through",360,1370,916,184],
	["car","through",360,1560,1263,175],
	["bus","school",360,1260,1543,931],
	["car","through",390,1560,1797,160],
	["pickup","ridge",360,1170,1844,-305],
	["kick","through",360,1180,2480,180],
	["bike","school",410,1140,2510,643],
	["taxi","through",360,1560,2714,180],
	["bus","through",360,1300,1404,166],
	["kick","ridge",425,1090,515,-288],
	["car","through",420,1150,2190,167],
	["tiller","grain",360,1120,712,647],
	["pickup","through",390,1170,1540,171],
	["scooter","through",415,1200,2440,190],
	["car","through",380,1230,770,205],
	["taxi","through",360,1480,3190,169],
	["scooter","through",405,1320,3635,175],
	["bus","through",390,1310,3375,168],
	["car","through",405,1560,3930,168]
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
	if end_x>3460: trunk.halt(Vector2(3460,191),"승하차",6.0)
	trunk.halt(Vector2(678,191),"승하차",5.8)
	trunk.halt(Vector2(2465,169),"승하차",5.2)
	_routes.through=trunk
	_routes.ridge=Route.new(_points([159,155,182,80,186,-28,236,-98,347,-286,630,-289,854,-281,1080,-255,1270,-300,1590,-337,1816,-304,1997,-317,2197,-317,2412,-282,2310,-143,2265,3,2267,105,2362,169])+_main(false,248,2200))
	# The grocer's apron is a short loop; the loading bay stays off the lane.
	var grocer:=Route.new(_points([535,169,348,169,303,111,290,88,232,88,212,125,212,164])+_main(true,250,1210)+_points([1227,202,1130,274,1053,315,998,362,907,347,890,333,818,323,652,361,536,377,527,248,524,192]))
	grocer.halt(MART,"마트 상차",4.4)
	grocer.halt(Vector2(890,333),"장터 배달",4.6)
	_routes.grocer=grocer
	var grain:=Route.new(_points([442,664,320,726,189,676,69,707,-64,707,-64,729,70,729,188,697,319,749,444,687,660,684,925,693,1148,597,1359,550,1350,431,1341,295,1230,181])+_main(false,510,1100)+_points([497,169,511,357,451,500]))
	grain.halt(COOP,"농협 상차",4.8)
	grain.halt(Vector2(736,651),"마을 배달",4.0)
	_routes.grain=grain
	var fuel:=Route.new(_points([1083,163,1068,169])+_main(false,510,1030)+_points([415,169,414,18,424,-72,424,-94,395,-94,395,-70,387,35,381,155,346,169,263,169,161,163,182,80,186,-28,236,-95,348,-286,630,-289,854,-281,1080,-255,1096,-191,1101,-114]))
	fuel.halt(FUEL,"기름 상차",5.0)
	fuel.halt(Vector2(501,-291),"난방유 배달",4.5)
	_routes.fuel=fuel
	var school:=Route.new(_points([1235,207,1277,191])+_main(true,1350,2380)+_points([2488,330,2468,509,2495,631,2197,696,1978,696,1882,676,1639,716,1591,833,1603,934,1410,929,1262,928,1073,940,940,903,921,828,940,682,1136,576,976,476,1003,343,1061,340,1144,294]))
	school.halt(Vector2(1410,929),"승하차",5.6)
	school.halt(Vector2(1020,335),"승하차",5.8)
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
