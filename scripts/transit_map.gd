extends RefCounted
## Travel previews follow the same ground contacts as the painted roads.
## The graph is built once. Only the two boarding points live for one query.
const D=preload("res://scripts/district.gd")
const INK:=Color("29483f")
const CREAM:=Color("ffefc5")
const GOLD:=Color("ffd45f")
static var _net:AStar2D
static var _edges:Array[Vector2i]=[]

static func _node(p:Vector2)->int:
	var near:=_net.get_closest_point(p)
	if near>=0 and _net.get_point_position(near).distance_squared_to(p)<0.01: return near
	var id:=_net.get_available_point_id()
	_net.add_point(id,p)
	return id

static func _edge(a:int,b:int)->void:
	if a==b or _net.are_points_connected(a,b): return
	_net.connect_points(a,b)
	_edges.append(Vector2i(a,b))

static func _build()->void:
	_net=AStar2D.new()
	var parts:=[]
	var connectors:=[]
	for road in D.TOWN_ROADS:
		for i in range(1,road.size()-2,2):
			var a:=Vector2(road[i],road[i+1])
			var b:=Vector2(road[i+2],road[i+3])
			if a==b: continue
			parts.append({"a":a,"b":b,"cuts":[a,b],"width":float(road[0]),"ends":[i==1,i+4==road.size()]})
	for i in parts.size():
		var seg:Dictionary=parts[i]
		for j in range(i):
			var other:Dictionary=parts[j]
			var hit=Geometry2D.segment_intersects_segment(seg.a,seg.b,other.a,other.b)
			if hit!=null:
				seg.cuts.append(hit)
				other.cuts.append(hit)
		# At T-junctions a side road often ends just inside the shoulder.
		for e in 2:
			if not seg.ends[e]: continue
			var tip:Vector2=seg.a if e==0 else seg.b
			for other in parts:
				if other==seg: continue
				var foot:=Geometry2D.get_closest_point_to_segment(tip,other.a,other.b)
				if tip.distance_to(foot)>(seg.width+other.width)*0.5: continue
				other.cuts.append(foot)
				connectors.append([tip,foot])
	for seg in parts:
		var origin:Vector2=seg.a
		seg.cuts.sort_custom(func(a,b):return origin.distance_squared_to(a)<origin.distance_squared_to(b))
		var last:=_node(origin)
		for cut in seg.cuts:
			var next:=_node(cut)
			_edge(last,next)
			last=next
	for pair in connectors: _edge(_node(pair[0]),_node(pair[1]))

static func _snap(p:Vector2)->Dictionary:
	var best:=INF
	var out:={}
	for edge in _edges:
		var q:=Geometry2D.get_closest_point_to_segment(p,_net.get_point_position(edge.x),_net.get_point_position(edge.y))
		var d:=q.distance_squared_to(p)
		if d>=best: continue
		best=d
		out={"p":q,"edge":edge}
	return out

static func _insert(stop:Dictionary,temp:Array[int])->int:
	var edge:Vector2i=stop.edge
	var p:Vector2=stop.p
	for v in [edge.x,edge.y]:
		if _net.get_point_position(v).distance_squared_to(p)<0.01: return v
	var id:=_net.get_available_point_id()
	_net.add_point(id,p)
	_net.connect_points(id,edge.x)
	_net.connect_points(id,edge.y)
	temp.append(id)
	return id

static func path(start:Vector2,finish:Vector2)->PackedVector2Array:
	if not start.is_finite() or not finish.is_finite(): return PackedVector2Array()
	if _net==null: _build()
	var a:=_snap(start)
	var b:=_snap(finish)
	if a.p.is_equal_approx(b.p): return PackedVector2Array([a.p])
	if a.edge==b.edge: return PackedVector2Array([a.p,b.p])
	var temp:Array[int]=[]
	var from:=_insert(a,temp)
	var to:=_insert(b,temp)
	var route:=_net.get_point_path(from,to)
	for point in temp: _net.remove_point(point)
	return route

static func _point(box:Rect2,p:Vector2)->Vector2:
	var inset:=Vector2(12,11)
	var uv:Vector2=(p-D.TOWN.position)/D.TOWN.size
	return box.position+inset+uv*(box.size-inset*2)

static func _tree(c:Control,p:Vector2)->void:
	c.draw_rect(Rect2(p+Vector2(-1,-1),Vector2(2,3)),Color("796643"))
	c.draw_rect(Rect2(p+Vector2(-3,-4),Vector2(6,4)),Color("4b7d59"))
	c.draw_rect(Rect2(p+Vector2(-2,-6),Vector2(4,4)),Color("72a56d"))
	c.draw_rect(Rect2(p+Vector2(-1,-6),Vector2(2,1)),Color("bed692"))

static func _house(c:Control,p:Vector2,color:Color)->void:
	c.draw_rect(Rect2(p-Vector2(4,5),Vector2(9,6)),Color("806640"))
	c.draw_rect(Rect2(p-Vector2(3,4),Vector2(7,4)),CREAM)
	c.draw_rect(Rect2(p-Vector2(1,3),Vector2(2,3)),Color("764f3b"))
	c.draw_rect(Rect2(p-Vector2(5,6),Vector2(11,3)),color)
	c.draw_rect(Rect2(p-Vector2(3,8),Vector2(7,2)),color.lightened(0.12))

static func _terrain(c:Control,box:Rect2)->void:
	c.draw_rect(box,INK)
	c.draw_rect(box.grow(-2),Color("b2ca93"))
	# Planted plots, tree lines and mountain ridges leave the streets readable.
	var plots:=[Vector2(549,683),Vector2(1360,759),Vector2(1719,844),Vector2(2910,404),
		Vector2(3534,900),Vector2(4155,-477),Vector2(5002,-504),Vector2(1345,-382),
		Vector2(388,881),Vector2(5809,1177),Vector2(6198,1222),Vector2(6900,938),Vector2(7254,942)]
	for j in plots.size():
		var center:Vector2=plots[j]
		var rect:=Rect2(_point(box,center).round()-Vector2(11,5),Vector2(22,10))
		c.draw_rect(rect,Color("829f63"))
		for k in 4:
			c.draw_rect(Rect2(rect.position+Vector2(1,1+2*k),Vector2(20,1)),Color("d6d888") if j%3==0 else Color("a7cb71"))
	for j in 30:
		var x:=D.TOWN.position.x+D.TOWN.size.x*(j+0.5)/30
		if abs(x-D.RIVER_X)<78: continue
		var p:=_point(box,Vector2(x,-1141+45*sin(j*0.8))).round()
		var h:=4+(3*j+5)%7
		c.draw_colored_polygon(PackedVector2Array([p-Vector2(14,0),p-Vector2(0,h),p+Vector2(13,0)]),Color("89ae7d" if j%2==0 else "789f77"))
	for pos in D.TOWN_TREES:
		_tree(c,_point(box,Vector2(pos[0],pos[1])).round())
	var river:=PackedVector2Array()
	for j in 49:
		var y:=lerpf(D.TOWN.position.y,D.TOWN.end.y,j/48.0)
		var p:=_point(box,Vector2(D.river(y),y))
		if j==0: p.y=box.position.y+2
		if j==48: p.y=box.end.y-2
		river.append(p)
	c.draw_polyline(river,Color("78a39c"),15)
	c.draw_polyline(river,Color("72b6bd"),11)
	c.draw_polyline(river,Color("96d4cd"),3)
	for y in D.BRIDGES:
		var p:=_point(box,Vector2(D.river(y),y)).round()
		c.draw_rect(Rect2(p-Vector2(11,4),Vector2(22,8)),Color("865e44"))
	for road in D.TOWN_ROADS:
		var points:=PackedVector2Array()
		for j in range(1,road.size(),2):
			points.append(_point(box,Vector2(road[j],road[j+1])))
		c.draw_polyline(points,Color("f4e9bd"),road[0]*0.102,true)
	for i in D.VILLAS.size():
		var h:Array=D.VILLAS[i]
		if i==9: continue
		_house(c,_point(box,Vector2(h[1],h[2])).round(),Color("45677c") if i in D.PUBLIC else Color("ac664b"))
	for p in D.ARTS: _house(c,_point(box,p).round(),Color("765479"))
	for p in D.DINERS: _house(c,_point(box,p).round(),Color("c3833e"))
	for p in [Vector2(492,-108),Vector2(1136,-40),Vector2(1772,-130),Vector2(1669,391),D.GAS-Vector2(0,20)]:
		_house(c,_point(box,p).round(),Color("347968"))

# Both the marker and the lit portion use distance travelled, never vertex count.
static func _progress(route:PackedVector2Array,t:float)->PackedVector2Array:
	if route.size()<2 or t>=1: return route
	var total:=0.0
	for i in range(1,route.size()): total+=route[i-1].distance_to(route[i])
	var remaining:=total*maxf(0,t) if is_finite(t) else 0.0
	var covered:=PackedVector2Array([route[0]])
	for i in range(1,route.size()):
		var d:=route[i-1].distance_to(route[i])
		if d<=0: continue
		if remaining<=d:
			if remaining>0: covered.append(route[i-1].move_toward(route[i],remaining))
			break
		covered.append(route[i])
		remaining-=d
	return covered

static func _pin(c:Control,p:Vector2,col:Color)->void:
	var top:=p-Vector2(0,9)
	c.draw_line(p,top,INK,3)
	c.draw_circle(top,6,INK)
	c.draw_circle(top,5,col)
	c.draw_circle(top,2,CREAM)

static func draw(c:Control,box:Rect2,route:PackedVector2Array,t:float)->Vector2:
	_terrain(c,box)
	if route.is_empty(): return box.get_center()
	var planned:=PackedVector2Array()
	for p in route: planned.append(_point(box,p))
	var covered:=PackedVector2Array()
	for p in _progress(route,t): covered.append(_point(box,p))
	if planned.size()>1:
		c.draw_polyline(planned,INK,6,true)
		c.draw_polyline(planned,Color("f1bf7d"),2,true)
	if covered.size()>1: c.draw_polyline(covered,GOLD,4,true)
	_pin(c,planned[0],Color("2b9576"))
	_pin(c,planned[-1],Color("d45138"))
	return covered[-1]
