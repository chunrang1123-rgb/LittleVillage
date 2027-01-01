extends RefCounted
## Street widths, crossings and navigation share the drive centrelines.
## Baked segments are bucketed in world space, never by camera pixels.
const WIDTH:={0:50,1:45,2:32,13:24,14:38,16:36,19:37,24:40,25:37,26:36,27:32,29:38,30:37,32:36,41:27,42:28}
const CROSSINGS:=[
	[503,180,0],[154,180,0],[362,180,0],[503,10,2],[1221,180,0],[1733,180,0],[2707,180,0],[3478,180,0],
	[4484,180,0],[5587,180,0],[6294,180,0],[7160,180,0],[7959,180,0],
	[422,-599,14],[992,-702,14],[1706,-675,14],[2187,-690,14],
	[437,1153,24],[1332,1098,26],[2553,1586,29],[3245,1612,41],[1619,478,25]]
var paths:={}
var segments:=[]
var grid:={}
var bars:=[]
var seams:=[]
var crossings:=[]
var compiled:=false
const BUCKET=96
static func cell(p:Vector2)->Vector2i:return Vector2i((p/BUCKET).floor())

func bake(roads:Array)->void:
	if compiled:return
	compiled=true
	for idx in WIDTH:
		var r:Array=roads[idx]
		var line:=PackedVector2Array()
		for j in range(1,r.size(),2):
			var p:=Vector2(r[j],r[j+1])
			line.append(p)
			if j<=1:continue
			var a:Vector2=line[-2]
			var dir:=a.direction_to(p)
			var rect:=Rect2(a,Vector2.ZERO).expand(p).grow(44)
			var item:=[a,p,dir,dir.orthogonal(),WIDTH[idx]*0.5,idx,rect]
			segments.append(item)
			var start:=cell(rect.position)
			var end:=cell(rect.end)
			for x in range(start.x,end.x+1):
				for y in range(start.y,end.y+1):
					var k:=Vector2i(x,y)
					if not grid.has(k):grid[k]=[]
					grid[k].append(item)
		paths[idx]=line
	for raw in CROSSINGS:
		var q:=Vector2(raw[0],raw[1])
		var best:=INF
		var row:=[]
		for s in segments:
			if s[5]!=raw[2]:continue
			var p:=Geometry2D.get_closest_point_to_segment(q,s[0],s[1])
			if p.distance_squared_to(q)<best:
				row=[p,s[2],s[3],s[4]]
				best=p.distance_squared_to(q)
		crossings.append(row)
	for s in segments:
		var a:Vector2=s[0]
		var d:Vector2=s[2]
		var n:Vector2=s[3]
		var w:float=s[4]
		var count:=ceili(a.distance_to(s[1])/7)
		var step:=a.distance_to(s[1])/count
		for j in count:
			var p:=a+d*((j+.5)*step)
			var clear:=not junction(p,s[5])
			if not clear:continue
			var cross:=false
			for row in crossings:
				if p.distance_squared_to(row[0])<21*21:cross=true;break
			if not cross:
				bars.append([p,d*(step*.52),n,w,s[5],j])
			if j%2==0:
				for sign_ in [-1,1]:
					var edge:Vector2=p+n*(w+3)*sign_
					if junction(edge,s[5]) or junction(edge+n*8*sign_,s[5]):continue
					seams.append([edge,n*(12 if s[5]==0 else 8)*sign_,d,j])

func junction(p:Vector2,idx:int)->bool:
	for s in grid.get(cell(p),[]):
		if s[5]==idx:continue
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,s[0],s[1]))<=s[4]+4:return true
	return false

func margin(p:Vector2)->float:
	var edge:=1000.0
	for s in grid.get(cell(p),[]):
		edge=minf(edge,p.distance_to(Geometry2D.get_closest_point_to_segment(p,s[0],s[1]))-s[4])
	return edge

func path_cost(p:Vector2)->float:
	var m:=margin(p)
	if m>14:return 1.22
	if m>=0:return 1.0
	for row in crossings:
		if p.distance_squared_to(row[0])<30*30:return 1.03
	return 2.8

func _cross(c,row:Array)->void:
	var p:Vector2=row[0]
	var d:Vector2=row[1]
	var n:Vector2=row[2]
	var w:float=row[3]
	for i in range(-int(w)+3,int(w)-1,5):
		var mid:=p+n*i
		c.draw_line(mid-d*9,mid+d*9,Color("f4f2db"),3.0)
	for s in [-1,1]:
		var a:Vector2=p+n*(w+4)*s
		c.draw_line(a-d*8,a+d*8,Color("f0bd42"),4)
		for i in range(-7,8,3):c.draw_circle(a+d*i,0.8,Color("aa733a"))
		var stop:Vector2=p+d*15*s
		c.draw_line(stop,stop+n*(w-2)*s,Color("ebeddb"),2.2)

# Check both arrowheads, not just the centre of the paint mark.
func _arrow_clear(x:int)->bool:
	for row in crossings:
		if row[0].distance_squared_to(Vector2(x,180))<42*42:return false
	for offset in [-20,0,20]:
		if junction(Vector2(x+offset,180),0):return false
	return true

func draw(c,visible:Rect2)->void:
	var view:=visible.grow(45)
	var wet:bool=c._farm.weather_name()=="Rain"
	var snow:bool=c._farm.season_name()=="Winter"
	var top:=Color("495562" if wet else "60646a" if snow else "575961")
	var sides:=Color("ced2ca" if snow else "bcafa1" if wet else "d1bda6")
	var here:=[]
	for s in segments:
		if s[6].intersects(view):here.append(s)
	if here.is_empty():return
	# Whole network passes keep kerbs and paving out of intersections.
	for layer in 6:
		for s in here:
			var pad:=15.0 if s[5]==0 else 11.0
			var w:float=s[4]
			var thickness:float=w+[pad+2,pad,pad-3,3.5,2.2,0][layer]
			var color:Color=[Color("675e50"),sides,sides.darkened(.075),Color("827e77"),Color("f2e6ce"),top][layer]
			c.draw_line(s[0],s[1],color,thickness*2)
			c.draw_circle(s[1],thickness,color)
			if s[0]==paths[s[5]][0]:c.draw_circle(s[0],thickness,color)
	for edge in seams:
		var p:Vector2=edge[0]
		if not view.has_point(p):continue
		c.draw_line(p,p+edge[1],Color("786d6366"),.95)
		if edge[3]%12==0:
			var v:Vector2=edge[2]
			for j in 4:
				var z:=p+v*(j*2-3)
				c.draw_line(z,z+edge[1]*.32,Color("555457"),1.0)
	for mark in bars:
		var p:Vector2=mark[0]
		if not view.has_point(p):continue
		var d:Vector2=mark[1]
		var n:Vector2=mark[2]
		var w:float=mark[3]
		var j:int=mark[5]
		if w>=16:
			c.draw_line(p-d,p+d,Color("ffca4a"),1.8 if w>=22 else 1.35)
		for side in [-1,1]:
			var e:Vector2=p+n*side*(w-2.0)
			if not junction(e-d,mark[4]) and not junction(e+d,mark[4]):c.draw_line(e-d,e+d,Color("e7e4d7"),1.15)
		var chip:=p+n*(fposmod(p.x*5.38+p.y*1.62,w*1.6)-w*.8)
		c.draw_line(chip,chip+d*.52,Color("dde5e744" if wet else "16182530"),1.25)
		if j%9==0 and w>17:
			var lid:=p+n*(w*.52)
			c.draw_circle(lid,3.2,Color("383d43"))
			c.draw_circle(lid,2.1,Color("787b79"))
			c.draw_line(lid-d*.6,lid+d*.6,Color("393c41"),1)
	for row in crossings:
		if view.has_point(row[0]):_cross(c,row)
	for x in [229,858,1399,2111,2902,3534,4083,4967,5411,5957,6795,7718,8336]:
		if not view.has_point(Vector2(x,180)):continue
		if not _arrow_clear(x):continue
		for side in [-1,1]:
			var a:Vector2=Vector2(x,180+side*12)
			c.draw_line(a-Vector2(side*9,0),a+Vector2(side*9,0),Color("e8e6d6"),2.3)
			for t in [-1,1]:c.draw_line(a+Vector2(side*9,0),a+Vector2(side*2,t*4),Color("e8e6d6"),2)
	for row in [[180,41],[-754,30],[1151,30]]:
		var x:float=c.District.river(row[0])
		if not view.has_point(Vector2(x,row[0])):continue
		for side in [-1,1]:
			var y:int=row[0]+row[1]*side
			c.draw_rect(Rect2(x-60,y-2,120,5),Color("505858"))
			c.draw_rect(Rect2(x-60,y-3,120,2),Color("ddd9c9"))
			for j in range(-60,61,20):
				c.draw_rect(Rect2(x+j-2,y-7,5,10),Color("757675"))
				c.draw_rect(Rect2(x+j-2,y-7,5,2),Color("f9d58a"))
