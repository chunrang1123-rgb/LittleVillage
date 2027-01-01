extends SceneTree
const Map=preload("res://scripts/transit_map.gd")
const D=preload("res://scripts/district.gd")
const BOX:=Rect2(40,89,560,170)
var STOPS:=[
	Vector2(1254,225),Vector2(1887,509),Vector2(2607,1604),Vector2(4560,142),
	D.GAS,D.entrance(D.public_foot(4)),D.entrance(D.public_foot(5)),D.entrance(D.public_foot(2)),
	Vector2(69,180),Vector2(5291,180),Vector2(6401,184),Vector2(7470,180)
]
var checks:=0
var failures:=0
var edges:={}
var bounds:=true

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,note:String)->void:
	checks+=1
	if not ok:
		if failures<8: printerr("FAIL ",note)
		failures+=1

func segment(a:Vector2,b:Vector2)->void:
	var edge:=[a,b]
	if edges.has(edge): return
	edges[edge]=true
	var measured:=a.distance_to(b)
	var samples:=maxi(1,ceili(measured/4.0))
	for n in range(samples+1):
		var v:=a.lerp(b,float(n)/samples)
		if absf(v.x-D.river(v.y))<36 and not D.bridge(v.y):
			check(false,"river outside bridge at "+str(v))
			return
		if D.blocked("village",v):
			check(false,"blocked by a building at "+str(v))
			return
		var close:=false
		for road in D.TOWN_ROADS:
			for i in range(1,road.size()-2,2):
				var p:=Vector2(road[i],road[i+1])
				var q:=Vector2(road[i+2],road[i+3])
				if v.distance_to(Geometry2D.get_closest_point_to_segment(v,p,q))<=road[0]*0.5+0.25:
					close=true
					break
			if close: break
		if not close:
			check(false,"off road at "+str(v))
			return
	check(true,"on road and clear")

func run()->void:
	check(Map.path(Vector2(INF,0),STOPS[0]).is_empty(),"invalid start")
	check(Map.path(STOPS[1],Vector2(1,NAN)).is_empty(),"invalid destination")
	var count:=-1
	for a in STOPS:
		var still:=Map.path(a,a)
		check(still.size()==1 and still[0].distance_to(a)<52,"snap "+str(a))
		if count<0: count=Map._net.get_point_count()
		for b in STOPS:
			if a==b: continue
			var route:=Map.path(a,b)
			check(route.size()>=2,"connected "+str(a)+" -> "+str(b))
			if route.size()<2: continue
			check(route[0].is_equal_approx(still[0]) and route[-1].distance_to(b)<52,"the correct two stops")
			check(Map._net.get_point_count()==count,"temporary stops released")
			check(Map._progress(route,-1)[-1]==route[0] and Map._progress(route,2)[-1]==route[-1],"clamped progress")
			var distance:=0.0
			for j in range(1,route.size()):
				var prev:=route[j-1]
				var curr:=route[j]
				segment(prev,curr)
				distance+=prev.distance_to(curr)
			var mid:=Map._progress(route,0.5)
			var halfway:=0.0
			for j in range(1,mid.size()): halfway+=mid[j-1].distance_to(mid[j])
			check(absf(halfway-distance*0.5)<0.1,"progress by distance")
			check(distance<=route[0].distance_to(route[-1])*3.0+130,"reasonable detour")
			for p in route:
				if not BOX.has_point(Map._point(BOX,p)): bounds=false
	check(bounds,"projected routes stay in the preview")
	var short:=Map.path(Vector2(55,180),Vector2(77,180))
	check(short.size()==2 and short[0].distance_to(short[-1])<24,"no detour along the same segment")
	var frame:=Control.new()
	root.add_child(frame)
	var route:=Map.path(STOPS[0],STOPS[3])
	if not route.is_empty():
		frame.draw.connect(func():
			var p:=Map.draw(frame,BOX,route,0.35)
			check(p.is_equal_approx(Map._point(BOX,Map._progress(route,0.35)[-1])),"drawn vehicle follows the illuminated route")
			check(Map.draw(frame,BOX,PackedVector2Array(),0)==BOX.get_center(),"empty preview")
		)
		frame.queue_redraw()
	await process_frame
	await process_frame
	frame.queue_free()
	await process_frame
	print("TRANSIT MAP ",checks," checks, ",failures," failures")
	quit(int(failures>0))
