extends RefCounted
## Presentation only. All rod measurements are in the creek's 640×360 canvas.
const BUTT := Vector2(14,218)
const GRIP := 105.0
const BLANK := 251.0
const STEPS := 64
const GUIDES := [14,28,39,48,55,60,64]
const INK := Color("#101923")
const GRAPHITE := Color("#273340")
const STEEL := Color("#83989b")
const SILVER := Color("#cdd9ce")
const LIGHT := Color("#fff6d6")
const BRASS := Color("#cd8945")
const RED := Color("#d64e34")
const LINE := Color("#fffae9e6")
const SHADOW := Color("#112232ad")
var angle := -0.59
var bend := 0.77
var crank := 0.0
var spine := PackedVector2Array()
var normals := PackedVector2Array()
var eyes := PackedVector2Array()

func local(x:float,y:float)->Vector2:
	return BUTT+Vector2(x,y).rotated(angle)

func shape(pitch:float,flex:float)->Vector2:
	angle=pitch
	bend=flex
	spine.resize(STEPS+1)
	normals.resize(STEPS+1)
	spine[0]=local(GRIP,0)
	normals[0]=Vector2.DOWN.rotated(angle)
	# Integrate a changing tangent along a constant-length graphite blank.
	# The thinner tip takes most of the load. Ferrules follow its local normal.
	for i in range(1,STEPS+1):
		var s:float=(i-0.5)/STEPS
		var direction:=angle+flex*s*s
		spine[i]=spine[i-1]+Vector2.from_angle(direction)*(BLANK/STEPS)
		normals[i]=Vector2.DOWN.rotated(direction)
	eyes.clear()
	for j in range(GUIDES.size()):
		var k:int=GUIDES[j]
		eyes.append(spine[k]+normals[k]*(12.5-1.73*j))
	return eyes[-1]

func _band(c:CanvasItem,x:float,y:float,w:float,h:float,tone:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),tone)

func _cork(c:CanvasItem,x:int,w:int)->void:
	_band(c,x,-6,w,12,INK)
	_band(c,x+1,-5,w-2,10,Color("#925431"))
	_band(c,x+1,-5,w-2,8,Color("#c8864c"))
	_band(c,x+1,-4,w-2,5,Color("#eeb873"))
	_band(c,x+2,-4,w-4,1,Color("#ffe0a1"))
	for i in range(1,w-2):
		if i%9==0: _band(c,x+i,-5,1,10,Color("#6f402359"))
		if i%3==0: _band(c,x+i,((i*i+7*i)%9)-4,1+i%2,1,Color("#7b482cbd"))

func _metal(c:CanvasItem,x:int,y:int,w:int,h:int)->void:
	_band(c,x,y,w,h,INK)
	_band(c,x+1,y+1,w-2,h-2,STEEL)
	_band(c,x+1,y+2,w-2,h*0.46,SILVER)
	_band(c,x+1,y+2,w-2,1,LIGHT)
	_band(c,x+1,y+h-4,w-2,2,Color("#485564"))

func _grip(c:CanvasItem)->void:
	_cork(c,5,48)
	_band(c,0,-6,7,12,INK)
	_band(c,1,-7,5,14,INK)
	_band(c,1,-5,5,4,GRAPHITE)
	_band(c,2,-5,4,1,STEEL)
	_band(c,6,-6,1,12,BRASS)
	_metal(c,52,-5,32,10)
	_metal(c,52,-6,7,12)
	_metal(c,76,-6,8,12)
	for i in range(60,76,3): _band(c,i,-4,1,6,Color("#41515c"))
	_cork(c,83,19)
	_band(c,101,-5,5,10,INK)
	_band(c,103,-5,1,10,BRASS)
	_band(c,106,-3,4,6,INK)
	_band(c,107,-3,1,6,RED)

func _reel(c:CanvasItem)->void:
	# The foot and curved stem lead down to the gear case under the seat.
	_band(c,57,3,21,4,INK)
	var stem:=PackedVector2Array([Vector2(70,5),Vector2(64,14),Vector2(65,23)])
	c.draw_polyline(stem,INK,6)
	c.draw_polyline(stem,STEEL,2)
	c.draw_line(Vector2(71,7),Vector2(66,14),SILVER,1)
	# Far side of the wire bail, spool and rotating skirt.
	var hub:=Vector2(68,27)
	var wire:=PackedVector2Array([Vector2(78,17),Vector2(84,13),Vector2(93,13),Vector2(99,18),Vector2(100,26),Vector2(96,35),Vector2(89,40),Vector2(80,38),Vector2(77,35)])
	c.draw_polyline(wire,INK,3)
	c.draw_polyline(wire,LIGHT,1.15)
	_band(c,53,23,22,8,INK)
	_band(c,55,24,12,4,STEEL)
	c.draw_circle(hub,11,INK)
	c.draw_circle(hub,9,GRAPHITE)
	c.draw_arc(hub,8,1.6,4.9,12,STEEL,2)
	_band(c,74,17,11,20,INK)
	_band(c,76,18,7,18,GRAPHITE)
	_band(c,76,20,7,3,STEEL)
	_band(c,77,20+fposmod(crank*3.0,14.0),6,1,BRASS)
	_metal(c,83,19,13,16)
	for i in range(86,93,2): _band(c,i,20,1,14,Color("#3c535a80"))
	_metal(c,82,17,4,20)
	_metal(c,93,17,4,20)
	_band(c,97,23,3,8,INK)
	_band(c,97,24,2,3,SILVER)
	_band(c,94,19,2,14,Color("#f8edce8c"))
	c.draw_circle(Vector2(79,18),3,INK)
	c.draw_circle(Vector2(79,18),1.6,BRASS)
	# Eccentric handle. The dark knob orbits the axle only on a real retrieve.
	var knob:=hub+Vector2(-13*cos(crank),6+9*sin(crank))
	c.draw_line(hub,knob,INK,5)
	c.draw_line(hub,knob,SILVER,2.5)
	c.draw_circle(hub,4.5,INK)
	c.draw_circle(hub,3,BRASS)
	c.draw_circle(hub,1.6,LIGHT)
	_band(c,knob.x-4,knob.y-3,8,7,INK)
	_band(c,knob.x-3,knob.y-2,6,2,STEEL)

func _thread(c:CanvasItem,path:PackedVector2Array)->void:
	c.draw_polyline(path,SHADOW,1.95)
	c.draw_polyline(path,LINE,0.85)

func draw_rig(c:CanvasItem,end:Vector2,sag:float)->void:
	# Width diminishes continuously from the foregrip to the tip-top.
	var upper:=PackedVector2Array()
	var lower:=PackedVector2Array()
	var glint:=PackedVector2Array()
	for i in range(STEPS+1):
		var n:=normals[i]
		var radius:=lerpf(2.6,0.82,float(i)/STEPS)
		upper.append(spine[i]-n*radius)
		lower.append(spine[i]+n*radius)
		glint.append(spine[i]-n*(radius*0.5))
	lower.reverse()
	c.draw_polyline(upper,Color("#fbedbb94"),1.8)
	c.draw_colored_polygon(upper+lower,INK)
	c.draw_polyline(glint,Color("#53656b"),0.78)
	for j in range(GUIDES.size()):
		var k:int=GUIDES[j]
		var n:=normals[k]
		var t:=Vector2(n.y,-n.x)
		var radius:=4.3-0.5*j
		var foot:=spine[k]-t*radius
		c.draw_line(foot,eyes[j]-n*radius,INK,1.9)
		c.draw_line(spine[k],eyes[j]-n*radius,INK,1.4)
		c.draw_line(foot,spine[k],GRAPHITE,radius+1.4)
		c.draw_line(foot,foot+t*1.35,BRASS,radius+1.5)
		c.draw_circle(eyes[j],radius,INK,false,1.9)
		c.draw_arc(eyes[j],radius,-0.2,1.9,9,SILVER,0.9)
	_thread(c,PackedVector2Array([local(96,22)])+eyes)
	c.draw_set_transform(BUTT,angle)
	_grip(c)
	_reel(c)
	c.draw_set_transform(Vector2.ZERO)
	var free:=PackedVector2Array()
	for i in range(19):
		var u:=float(i)/18.0
		free.append(eyes[-1].lerp(end,u)+Vector2.DOWN*(sag*4*u*(1-u)))
	_thread(c,free)

func hook(c:CanvasItem,eye:Vector2)->void:
	c.draw_set_transform(eye)
	var barb:=PackedVector2Array([Vector2.ZERO,Vector2(0,12),Vector2(-2,15),Vector2(-6,16),Vector2(-9,15),Vector2(-11,12),Vector2(-11,7),Vector2(-8,10)])
	c.draw_polyline(barb,INK,3.3)
	c.draw_polyline(barb,SILVER,1.35)
	c.draw_circle(Vector2.ZERO,2.6,INK)
	c.draw_circle(Vector2.ZERO,1.15,LIGHT)
	_band(c,-1.5,2,3,3,RED)
	c.draw_set_transform(Vector2.ZERO)

func float_and_wake(c:CanvasItem,at:Vector2,time:float,water:bool,dip:float,splash:bool)->void:
	c.draw_set_transform(at)
	if water:
		for i in range(3):
			var u:=fposmod(time*0.7+i/3.0,1.0)
			var ring:=PackedVector2Array()
			for k in range(33):
				ring.append(Vector2.from_angle(TAU*k/32.0)*Vector2(1,0.22)*(7+u*26))
			c.draw_polyline(ring,Color(0.83,0.98,0.95,0.88-u*0.8),1.1)
		if splash:
			for i in range(9):
				var u:=fposmod(time*2.6+i*0.62,1.0)
				var x:float=(8+i%4*5)*u*(1 if i%2 else -1)
				_band(c,x,-sin(u*PI)*(7+i%4*4),2,2+(i%2),LIGHT)
	c.draw_set_transform(at+Vector2.DOWN*dip)
	_band(c,-1.5,-17,3,20-dip,INK)
	_band(c,-1,-16,2,8,BRASS)
	_band(c,-1,-16,2,4,LIGHT)
	var depth:=smoothstep(3,10,dip)
	var blue:=Color("#35738170")
	var red:=RED.lerp(blue,depth)
	var ivory:=LIGHT.lerp(blue,depth)
	c.draw_circle(Vector2(0,-4),5.5,INK.lerp(blue,depth))
	c.draw_circle(Vector2(0,-4),4.4,ivory)
	_band(c,-4,-7,8,4,red)
	_band(c,-3,-8,6,2,red)
	_band(c,-3,-7,2,2,ivory)
	if water:
		_band(c,-7,-dip,14,1,Color("#d5f2dc"))
		if dip>3: _band(c,-4,-dip+2,10,1,Color("#d5f2dc8c"))
	c.draw_set_transform(Vector2.ZERO)
