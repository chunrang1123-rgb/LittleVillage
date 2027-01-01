extends RefCounted
## Limits are offsets from the same ground anchors used by the interaction map.
## The footpath stays open, even where a wide drive intersects a curved street.
const D=preload("res://scripts/district.gd")
const A=preload("res://scripts/minhwa_art.gd")
const Duty=preload("res://scripts/civic_walks.gd")
const Street=preload("res://scripts/street_people.gd")
const Prop=preload("res://scripts/precinct_props.gd")
enum {HALL,POST,COOP,FIRE,POLICE,CARE,SCHOOL,KINDER,HOME,DINER,STAGE,STORE}
enum {STONE,BRICK,RAIL,PLANT,TIMBER,CURB}
# left, right, back, front, trim, service driveway (signed), entrance colour
const CIVIC:=[
	[135,151,81,49,STONE,0,"346e7c"],
	[113,157,59,51,BRICK,1,"c64832"],
	[124,165,68,43,TIMBER,1,"4f814f"],
	[165,113,73,50,RAIL,-1,"bf4837"],
	[111,161,77,60,RAIL,1,"286794"],
	[148,160,91,49,PLANT,1,"258879"],
	[157,129,72,31,BRICK,-1,"e59e41"],
	[139,122,66,29,TIMBER,0,"d87548"]
]
const SLATE:=Color("443e3996")
const IVORY:=Color("f8ebcc")
static var rows:Array=[]
static var _seating:Array[Vector2]=[]

static func benches()->Array[Vector2]:
	_build()
	return _seating

static var _shop_rows:=false
static var _occupied:={}
static var _segments:Array=[]

static func _build()->void:
	if not rows.is_empty():return
	for r in D.TOWN_ROADS:
		var padding:=maxf(35.0,float(r[0])*.5+13)
		for i in range(1,r.size()-2,2):
			var a:=Vector2(r[i],r[i+1])
			var b:=Vector2(r[i+2],r[i+3])
			_segments.append([a,b,padding*padding,Rect2(a,Vector2.ZERO).expand(b).grow(padding+1)])
	# Preserve pedestrian routes, including the florist crossing the hall courtyard.
	for walk in Street.WALKERS:
		_segments.append([walk[3],walk[4],225.0,Rect2(walk[3],Vector2.ZERO).expand(walk[4]).grow(16)])
	# Leave side gates for the existing post round, patrol and fire inspections.
	for role in [[POST,Duty.NORTH_MAIL,Duty.SOUTH_MAIL],[POLICE,Duty.STATION_BEAT,Duty.MARKET_BEAT,Duty.BRIDGE_BEAT],[FIRE,Duty.SAFETY,Duty.HOMES]]:
		var door:=D.entrance(D.public_foot(role[0]))
		for route in role.slice(1):
			var a:=door
			for node in route+[[door.x,door.y]]:
				var b:=Vector2(node[0],node[1])
				_segments.append([a,b,225.0,Rect2(a,Vector2.ZERO).expand(b).grow(16)])
				a=b
	for i in CIVIC.size():
		var pt:Vector2=D.public_foot(i) if i<6 else D.SCHOOL_FEET[i-6]
		_add(pt,i,i,CIVIC[i])
	for i in D.VILLAS.size():
		if i in D.PUBLIC or i in [9,16,17]:continue
		var a:Array=D.VILLAS[i]
		var left:bool=i in [1,5,7,10,14,19]
		if i==1:
			_add(Vector2(a[1],a[2]),HOME,i,[62,78,55,36,STONE,0,"925636"])
			continue
		var wide:int=mini(123,a[3]/2+61)
		_add(Vector2(a[1],a[2]),HOME,i,[wide if left else 84,84 if left else wide,50+i%4*5,32+i%3*6,[TIMBER,STONE,PLANT][i%3],0,"925636"])
	for i in D.DINERS.size():
		_add(D.DINERS[i],DINER,i,[88 if i==5 else 122,139 if i==5 else 107,54+i%2*8,42-i%3*5,[TIMBER,CURB,CURB,BRICK,STONE,TIMBER][i],0,"a95f44"])
	for i in D.ARTS.size():
		var w:int=D.Motors.ARTS_SIZE[i].x/2+41
		_add(D.ARTS[i],STAGE,i,[w,w,58,34,[CURB,STONE,CURB,BRICK,CURB,PLANT,RAIL,CURB][i],0,"727876"])

static func _shops(c)->void:
	if _shop_rows:return
	_shop_rows=true
	for i in c.BLOCKERS.village.size():
		var r:Rect2=c.BLOCKERS.village[i]
		_add(Vector2(r.get_center().x,r.end.y).round(),STORE,i,[121 if i%2 else 85,86 if i%2 else 127,53,42,[PLANT,RAIL,CURB,BRICK][i],0,"8b7256"])
	for i in 3:
		var t:Array=c.TOWN_PROPS[i]
		_add(Vector2(t[1],t[2]),STORE,i+4,[51,86,36,27,CURB,0,"79604c"])
	_add(Vector2(c.MARKET_STALL.get_center().x,c.MARKET_STALL.end.y),STORE,7,[72,82,43,29,CURB,0,"927659"])

static func _lane(p:Vector2,roads:Array)->bool:
	for r in roads:
		if r[3].has_point(p) and Geometry2D.get_closest_point_to_segment(p,r[0],r[1]).distance_squared_to(p)<r[2]:return true
	return false

static func _add(p:Vector2,kind:int,i:int,style:Array)->void:
	var area:=Rect2(p.x-style[0],p.y-style[2],style[0]+style[1],style[2]+style[3])
	var lot:={"foot":p,"kind":kind,"index":i,"area":area,"style":style,"ink":Color(style[6]),"back":[],"front":[]}
	if kind in [HALL,POST,POLICE,CARE]:
		lot.bench=p+Vector2({HALL:-104,POST:-80,POLICE:-80,CARE:-115}[kind],-19 if kind!=POST else -15)
		_seating.append(lot.bench)
	var roads:=[]
	for r in _segments:
		if r[3].intersects(area):roads.append(r)
	var tl:=area.position+Vector2(4,4)
	var br:=area.end-Vector2(4,4)
	var bl:=Vector2(tl.x,br.y)
	var tr:=Vector2(br.x,tl.y)
	_span(lot,tl+Vector2(6,0),tr-Vector2(6,0),roads,false)
	for wall in [[tl,bl],[tr,br]]:
		var a:Vector2=wall[0]
		var b:Vector2=wall[1]
		_span(lot,a+Vector2(0,5),b-Vector2(0,6),roads,false)
	var apron:=31 if kind<=KINDER else 28 if kind==HOME else 47
	if style[5]>=0:_span(lot,bl+Vector2(6,0),Vector2(p.x-apron,br.y),roads,true)
	if style[5]<=0:_span(lot,Vector2(p.x+apron,br.y),br-Vector2(6,0),roads,true)
	rows.append(lot)

static func _span(lot:Dictionary,a:Vector2,b:Vector2,roads:Array,forward:bool)->void:
	var n:=ceili(a.distance_to(b)/6.0)
	var start:=-1
	for i in n+1:
		var open:bool=i<n and not _lane(a.lerp(b,(i+.5)/n),roads)
		if open and start<0:start=i
		if not open and start>=0:
			if i-start>=3:
				var s:=a.lerp(b,float(start)/n).round()
				var t:=a.lerp(b,float(i)/n).round()
				(lot.front if forward else lot.back).append([s,t])
				# Only solid retaining walls stop the player. Short curbs and
				# clipped borders remain walkable, including all shop fronts.
				if lot.kind<=KINDER and lot.style[4] in [STONE,BRICK,RAIL,TIMBER]:
					# At least 12 units thick so the route grid cannot skip a wall.
					var strip:=Rect2(s,t-s).grow(7)
					for x in range(floori(strip.position.x/96),floori(strip.end.x/96)+1):
						for y in range(floori(strip.position.y/96),floori(strip.end.y/96)+1):
							var cell:=Vector2i(x,y)
							if not _occupied.has(cell):_occupied[cell]=[]
							_occupied[cell].append(strip)
			start=-1

static func blocked(p:Vector2)->bool:
	_build()
	var cell:=Vector2i(floori(p.x/96),floori(p.y/96))
	if _occupied.has(cell):
		for r in _occupied[cell]:
			if r.has_point(p):return true
	return false

static func _cut(c,r:Rect2,edge:int,col:Color)->void:
	var x:=r.position.x
	var y:=r.position.y
	var u:=r.end.x
	var v:=r.end.y
	c.draw_colored_polygon(PackedVector2Array([Vector2(x+edge,y),Vector2(u-edge,y),Vector2(u,y+edge),Vector2(u,v-edge),Vector2(u-edge,v),Vector2(x+edge,v),Vector2(x,v-edge),Vector2(x,y+edge)]),col)

static func _floor(c,row:Dictionary,winter:bool)->void:
	var b:Rect2=row.area
	var p:Vector2=row.foot
	var kind:int=row.kind
	var k:int=row.index
	var plan:Color=row.ink
	var stone:Color=[Color("ceb89c"),Color("d8bd9f"),Color("ceae7d"),Color("b7aa99"),Color("b9b1a0"),Color("c2c7b5"),Color("d3b88a"),Color("dec596"),Color("d9b983"),Color("c7a27b"),Color("baac9f"),Color("c9ae8a")][kind]
	if winter:stone=stone.lerp(Color("e1e7e1"),.46)
	_cut(c,Rect2(b.position+Vector2(2,4),b.size),11,Color("42332948"))
	_cut(c,b,9,stone.darkened(.29))
	_cut(c,b.grow(-2),8,stone.lightened(.37))
	_cut(c,b.grow(-4),7,stone)
	var inner:=b.grow(-6)
	A.tile(c,1,inner,Color(1,1,1,.26 if kind in [HOME,COOP] else .12),88)
	if kind==DINER and k in [1,5]:
		for y in range(int(inner.position.y),int(inner.end.y),6):
			c.draw_rect(Rect2(inner.position.x,y,inner.size.x,2),Color("64362647"))
	elif kind not in [HOME,COOP,KINDER]:
		for y in range(int(inner.position.y)+7,int(inner.end.y),13):
			c.draw_rect(Rect2(inner.position.x,y,inner.size.x,1),Color("3e342412"))
			for x in range(int(inner.position.x)+6+posmod(y,2)*15,int(inner.end.x),30):
				c.draw_rect(Rect2(x,y-8,1,8),Color("3c352913"))
	# Uneven side beds break up the geometry of the paving.
	var left:bool=row.style[5]>=0
	var garden:bool=(kind not in [FIRE,STAGE,STORE]) and row.style[4]!=CURB
	if garden:
		var w:=48 if kind in [CARE,HALL,POST,POLICE] else 31 if kind<=KINDER else 20
		var bed:=Rect2(inner.position.x+3 if left else inner.end.x-w-3,inner.position.y+4,w,inner.size.y-15)
		_cut(c,bed,6,stone.darkened(.38))
		_cut(c,bed.grow(-2),5,Color("dce1d5") if winter else Color("8f9f57"))
		if not winter:A.tile(c,0,bed.grow(-4),Color("eff3cdce"),76)
		if row.has("bench"):
			var feet:Vector2=row.bench
			c._ellipse_shadow(feet,34,6)
			A.sprite(c,"park",1,Rect2(feet-Vector2(21,29),Vector2(42,29)))
	if kind==HOME:
		for j in 4:
			var center:=p+Vector2((k%3-1)*j*2,10+j*11)
			_cut(c,Rect2(center-Vector2(11,4),Vector2(22,9)),3,Color("897662"))
			_cut(c,Rect2(center-Vector2(10,4),Vector2(20,7)),2,Color("dcc9a5"))
		return
	# Small open lane from the gates to the road, kept beneath the sidewalk.
	if kind in [HALL,POST,POLICE,CARE]:
		var apron_h:int={HALL:32,POST:20,POLICE:40,CARE:29}[kind]
		var width:=38 if kind!=POST else 55
		var apron:=Rect2(p.x-width*.5,b.end.y-3,width,apron_h)
		_cut(c,apron,5,stone.darkened(.27))
		_cut(c,apron.grow(-1),4,stone)
		for y in range(int(apron.position.y)+6,int(apron.end.y)-3,6):
			c.draw_rect(Rect2(apron.position.x+2,y,width-4,1),stone.darkened(.15))
	var path:=Rect2(p.x-21,p.y+4,42,b.end.y-p.y+4)
	c.draw_rect(path,stone.lightened(.24))
	for j in [-1,1]:
		var x:float=p.x+19*j
		c.draw_rect(Rect2(x,p.y+4,2,path.size.y),plan)
	for y in range(int(p.y)+10,int(path.end.y)-4,7):
		c.draw_rect(Rect2(p.x-17,y,34,1),Color("4636282a"))
	if kind<6:
		# Ribbed tactile guide, paired curb cuts and an open wheelchair ramp.
		c.draw_rect(Rect2(p.x-12,p.y+5,6,path.size.y-4),Color("e0a345"))
		for y in range(int(p.y)+6,int(path.end.y)-1,4):
			c.draw_rect(Rect2(p.x-11,y,4,2),Color("ffe680"))
		if row.style[5]!=0:
			var bay_x:float=p.x+row.style[5]*102
			var drive:=Rect2(bay_x-50,p.y-26,100,b.end.y-p.y+26)
			if kind in [CARE,POLICE,COOP]:
				var apron_h:int={CARE:21,POLICE:54,COOP:41}[kind]
				var podium:=Rect2(bay_x-28,b.end.y-12,56,apron_h+10)
				_cut(c,podium,7,Color("807969"))
				_cut(c,podium.grow(-2),5,Color("999184"))
			_cut(c,drive,5,Color("676b679f") if kind!=COOP else Color("95704178"))
			for x in [-47,46]:c.draw_rect(Rect2(bay_x+x,p.y+18,2,drive.size.y-48),IVORY)
			if kind in [FIRE,POLICE,CARE,POST] and drive.size.y>=70:
				Prop.arrow(c,Vector2(bay_x,p.y+32))
	if kind in [SCHOOL,KINDER]:
		c.draw_rect(Rect2(p.x-17,p.y+9,34,14),Color("ffd050"))
		for dx in [-6,6]:
			c.draw_rect(Rect2(p.x+dx-2,p.y+11,4,6),Color("926335"))
			c.draw_rect(Rect2(p.x+dx-2,p.y+18,4,2),Color("926335"))

# Draw a short lane from each open gate to the nearest road on its own
# bank. Reuse the pavement mesh, and never cut through the next yard.
static var _walks:Array=[]
static var _linked:=false

static func _entrances(c,view:Rect2,winter:bool)->void:
	if not _linked:
		_linked=true
		for lot in rows:
			var start:=Vector2(lot.foot.x,lot.area.end.y-5)
			var joint:=start+Vector2(0,19)
			var end:=joint
			var best:=471.0
			for road in D.TOWN_ROADS+c.Alley.PATHS:
				for k in range(1,road.size()-2,2):
					var a:=Vector2(road[k],road[k+1])
					var b:=Vector2(road[k+2],road[k+3])
					var point:=Geometry2D.get_closest_point_to_segment(joint,a,b)
					var dist:=joint.distance_to(point)
					if point.y<joint.y-7 or dist>=best:continue
					if (point.x-D.RIVER_X)*(start.x-D.RIVER_X)<0:continue
					var clear:=true
					for other in rows:
						if lot.foot!=other.foot and other.area.grow(9).intersects(Rect2(joint,Vector2.ZERO).expand(point),true):
							clear=false
							break
					if clear:
						best=dist
						end=point
			if best<10 or best>=471:continue
			var w:=17 if lot.kind==HOME else 25 if lot.kind in [FIRE,POST,CARE,POLICE] else 20
			_walks.append([Rect2(start,Vector2.ZERO).expand(joint).expand(end).grow(18),
				[w,start.x,start.y,joint.x,joint.y,end.x,end.y],w,lot.kind])
	for lane in _walks:
		if not lane[0].intersects(view):continue
		var earth:=Color("ead0a9") if lane[3]==HOME else Color("d5c5af")
		if winter:earth=Color("dedcd5")
		c.scenery._ribbon(c,lane[1],lane[2]+5,1,Color("a5846954"))
		c.scenery._ribbon(c,lane[1],lane[2],1,earth)
		if lane[3]==HOME and not winter:
			var start:=Vector2(lane[1][1],lane[1][2])
			var joint:=Vector2(lane[1][3],lane[1][4])
			var end:=Vector2(lane[1][5],lane[1][6])
			for j in mini(6,1+floori(joint.distance_to(end)/12)):
				var p:=start.lerp(joint,0.63) if j==0 else joint.move_toward(end,j*12-5)
				p.x+=2 if j%2 else -2
				_cut(c,Rect2(p,Vector2(8,6)),2,Color("665344a9"))
				_cut(c,Rect2(p-Vector2(0,1),Vector2(8,5)),2,Color("c8b59a"))

static func on_walk(p:Vector2)->bool:
	for lane in _walks:
		if not lane[0].grow(10).has_point(p):continue
		var q:Array=lane[1]
		var near:=Geometry2D.get_closest_point_to_segment(p,Vector2(q[3],q[4]),Vector2(q[5],q[6]))
		if near.distance_to(p)<lane[2]*0.5+13:return true
	return false

static func ground(c,view:Rect2)->void:
	_build()
	_shops(c)
	var winter:bool=c._farm.season_name()=="Winter"
	var autumn:bool=c._farm.season_name()=="Autumn"
	_entrances(c,view,winter)
	for row in rows:
		if not row.area.grow(36).intersects(view):continue
		_floor(c,row,winter)
		for pair in row.back:_wall(c,pair,row,winter,autumn)
		Prop.details(c,row,winter)

static func front(c,view:Rect2)->void:
	_build()
	var winter:bool=c._farm.season_name()=="Winter"
	var autumn:bool=c._farm.season_name()=="Autumn"
	for row in rows:
		if not row.area.grow(38).intersects(view):continue
		for pair in row.front:_wall(c,pair,row,winter,autumn)

static func _wall(c,pair:Array,row:Dictionary,winter:bool,autumn:bool)->void:
	var a:Vector2=pair[0]
	var b:Vector2=pair[1]
	var kind:int=row.style[4]
	var horizontal:=a.y==b.y
	var span:=b-a
	var h:=12 if row.kind<=KINDER else 8
	if kind==CURB:h=3
	var ink:Color=[Color("857567"),Color("9f5743"),Color("247471"),Color("4c743d"),Color("956139"),Color("998b78")][kind]
	if kind==RAIL:ink=row.ink.darkened(.15)
	var cap:=Color("eef4f3") if winter else ink.lightened(.42)
	var divs:=maxi(1,roundi(span.length()/(10 if kind==PLANT else 16)))
	var base:=Rect2(a,span).grow(2)
	c.draw_rect(Rect2(base.position+Vector2(2,3),base.size),SLATE)
	c.draw_rect(base,ink.darkened(.25))
	if horizontal:
		if kind==RAIL or kind==TIMBER:
			for dh in [-h+2,-3]:
				c.draw_rect(Rect2(a.x,a.y+dh,span.x,3),ink.darkened(.4))
				c.draw_rect(Rect2(a.x,a.y+dh,span.x,1),cap)
		else:
			c.draw_rect(Rect2(a.x,a.y-h,span.x,h),ink)
			c.draw_rect(Rect2(a.x,a.y-h,span.x,2),cap)
			if kind in [STONE,BRICK]:c.draw_rect(Rect2(a.x,a.y-h/2,span.x,1),ink.darkened(.24))
	elif kind!=PLANT:
		c.draw_rect(Rect2(a.x-3,a.y-h,5,span.y+h),ink.darkened(.14))
		c.draw_rect(Rect2(a.x-3,a.y-h,2,span.y+h),cap)
	if kind==CURB:return
	for j in divs+1:
		var pt:=a.lerp(b,float(j)/divs).round()
		var edge:=j==0 or j==divs
		if kind==PLANT:
			var leaf:=Color("b08034") if autumn else ink
			var top:=Color("e7eff3") if winter else leaf.lightened(.26)
			var q:=pt-Vector2(0,h-4+j%3)
			c.draw_rect(Rect2(q-Vector2(6,3),Vector2(12,9)),leaf.darkened(.27))
			c.draw_rect(Rect2(q-Vector2(5,5),Vector2(10,8)),leaf)
			c.draw_rect(Rect2(q-Vector2(4,5),Vector2(7,3)),top)
			if not winter and j%3==0:c.draw_rect(Rect2(q+Vector2(2,0),Vector2(3,2)),IVORY)
		elif kind in [STONE,BRICK] and not edge:
			if horizontal:
				c.draw_rect(Rect2(pt.x,pt.y-h+2,1,h/2-2),ink.darkened(.29))
				c.draw_rect(Rect2(pt.x-7,pt.y-h/2,1,h/2),ink.darkened(.29))
			else:c.draw_rect(Rect2(pt.x-3,pt.y,5,1),ink.darkened(.35))
		else:
			var w:=7 if edge else 4
			c.draw_rect(Rect2(pt.x-w/2,pt.y-h-2,w,h+4),ink.darkened(.34))
			c.draw_rect(Rect2(pt.x-w/2,pt.y-h-1,w-2,h+1),ink)
			c.draw_rect(Rect2(pt.x-w/2-1,pt.y-h-3,w+2,3),cap)
			if edge and row.kind<=KINDER:
				c.draw_rect(Rect2(pt.x-2,pt.y-h-8,5,5),Color("ffe886"))
				if c._farm.minute_of_day>1080 or c._farm.minute_of_day<390:
					c.draw_circle(pt-Vector2(0,h+6),9,Color("ffde7430"))

static func contains(p:Vector2)->bool:
	_build()
	for row in rows:
		if row.area.has_point(p):return true
	return false
