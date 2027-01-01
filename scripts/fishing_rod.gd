extends RefCounted
const Tuning=preload("res://scripts/gear_tuning.gd")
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
var rig_id := "float"
var grade:=1
var tune:=0
var coated:=false
var spine := PackedVector2Array()
var normals := PackedVector2Array()
var eyes := PackedVector2Array()

func local(x:float,y:float)->Vector2:
	return BUTT+Vector2(x,y).rotated(angle)

func shape(pitch:float,flex:float)->Vector2:
	angle=pitch
	bend=flex
	var length:=BLANK
	match rig_id:
		"pole": length=344.0
		"gyeonji": length=92.0
		"sea_float": length=276.0
		"surf": length=316.0
		"boat_jig": length=169.0
		"rock_float": length=295.0
		"lure": length=218.0
	spine.resize(STEPS+1)
	normals.resize(STEPS+1)
	spine[0]=local(GRIP,0)
	normals[0]=Vector2.DOWN.rotated(angle)
	# Integrate a changing tangent along a constant-length graphite blank.
	# The thinner tip takes most of the load. Ferrules follow its local normal.
	for i in range(1,STEPS+1):
		var s:float=(i-0.5)/STEPS
		var direction:=angle+flex*s*s
		spine[i]=spine[i-1]+Vector2.from_angle(direction)*(length/STEPS)
		normals[i]=Vector2.DOWN.rotated(direction)
	eyes.clear()
	if rig_id in ["pole","gyeonji"]:
		# A fixed line leaves the very tip. There is no spinning reel.
		eyes.append(spine[-1])
		return eyes[-1]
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
	if rig_id in ["sea_float","surf","boat_jig","rock_float","lure"]:
		# Lacquered marine rod with a wrapped, non-slip grip.
		var accent:=_accent()
		_band(c,0,-7,108,14,INK)
		_band(c,2,-5,104,10,GRAPHITE)
		_band(c,2,-4,103,3,Color("#50596d"))
		for i in range(7,52,4):
			c.draw_line(Vector2(i,-5),Vector2(i-4,5),INK,1.3)
		for i in [3,48,52,82,100]:
			_band(c,i,-6,3,12,accent)
			_band(c,i,-5,3,2,LIGHT)
		_metal(c,57,-5,22,10)
		for i in range(59,78,3): _band(c,i,-4,1,7,GRAPHITE)
		_band(c,0,-6,2,12,BRASS)
		return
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

func _accent()->Color:
	match rig_id:
		"sea_float":return Color("#de5847")
		"surf":return Color("#68cdd0")
		"boat_jig":return Color("#e9a736")
		"rock_float":return Color("#9fd776")
		"lure":return Color("#eb8dab")
	return Color("#53656b")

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
	_band(c,76,18,7,18,RED if rig_id=="sea_float" else GRAPHITE)
	_band(c,76,20,7,3,STEEL)
	_band(c,77,20+fposmod(crank*3.0,14.0),6,1,BRASS)
	_metal(c,83,19,13,16)
	if rig_id=="surf": _band(c,85,21,9,11,Color("#61b4b1"))
	for i in range(86,93,2): _band(c,i,20,1,14,Color("#3c535a80"))
	_metal(c,82,17,4,20)
	_metal(c,93,17,4,20)
	_band(c,97,23,3,8,INK)
	_band(c,97,24,2,3,SILVER)
	_band(c,94,19,2,14,Color("#f8edce8c"))
	c.draw_circle(Vector2(79,18),3,INK)
	c.draw_circle(Vector2(79,18),1.6,BRASS)
	# Eccentric handle. The dark knob orbits the axle only on a real retrieve.
	if tune:
		var alloy:Color=Tuning.TONES[tune]
		_band(c,86,21,7,12,alloy.darkened(.23))
		for y in range(21,34,3):_band(c,86,y,7,1,alloy)
		c.draw_arc(hub,8,0,TAU,24,alloy,1.8)
		for i in 4:
			var pin:=hub+Vector2.from_angle(crank+i*PI*.5)*6
			c.draw_circle(pin,1.3,alloy)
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

func _bamboo(c:CanvasItem)->void:
	# A cane pole is tied at the tip. Each section tapers independently.
	for k in range(STEPS):
		var p:=spine[k]
		var q:=spine[k+1]
		var w:=lerpf(8.5,1.8,float(k)/STEPS)
		c.draw_line(p,q,Color("#402623"),w+1.5)
		c.draw_line(p,q,Color("#ca8744"),w)
		c.draw_line(p-normals[k]*w*0.2,q-normals[k+1]*w*0.2,Color("#ffda8c"),w*0.28)
		if k in [3,16,28,39,48,56,62]:
			c.draw_line(p,q,Color("#482c21"),w+1.5)
			c.draw_line(p,p.lerp(q,0.4),LIGHT,w)
			c.draw_line(q,q.lerp(p,0.26),RED,w)
	c.draw_set_transform(BUTT,angle)
	_cork(c,0,106)
	_band(c,0,-7,6,14,INK)
	for i in range(8,78,4):
		c.draw_line(Vector2(i+3,-6),Vector2(i,6),Color("#623929"),3)
	for i in [7,76,84,100]:
		_band(c,i,-6,3,12,RED)
		_band(c,i,-5,3,2,LIGHT)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_circle(eyes[0],1.8,RED)

func _gyeonji(c:CanvasItem)->void:
	# The wooden winding frame (설장) turns with the rod. Narrow its profile
	# on each half-turn so unwinding and retrieving are legible at pixel scale.
	c.draw_set_transform(BUTT,angle)
	_cork(c,0,100)
	for i in range(4,62,5):
		_band(c,i,-6,3,12,Color("#613e2b"))
	for i in [1,63,69,93]:
		_band(c,i,-6,4,12,INK)
		_band(c,i+1,-6,1,12,BRASS)
	_band(c,96,-4,12,8,INK)
	_band(c,96,-2,12,4,Color("#df9950"))
	c.draw_set_transform(Vector2.ZERO)
	var side:=sin(crank)
	var breadth:=5.0+15.0*absf(cos(crank))
	var near:=spine[0]
	var far:=spine[51]
	for s in [-1,1]:
		var rail:=PackedVector2Array([near,spine[5]+normals[5]*breadth*s,spine[45]+normals[45]*breadth*s,far])
		c.draw_polyline(rail,INK,6)
		c.draw_polyline(rail,Color("#b35e2e"),4)
		c.draw_polyline(rail,Color("#ffcb78"),1.6)
	for i in range(10,44,3):
		var offset:=fposmod(i+side*1.9,3.0)
		var a:=spine[i]+normals[i]*breadth
		var b:=spine[i+1]-normals[i+1]*breadth
		c.draw_line(a,b,Color("#462f24"),3.0)
		c.draw_line(a,b,Color("#ecc284") if i%2 else LIGHT,1.8)
		c.draw_line(a.lerp(b,0.23+offset*0.12),a.lerp(b,0.36+offset*0.12),Color.WHITE,1.7)
	c.draw_line(spine[40]+normals[40]*breadth,eyes[0],LIGHT,1)
	c.draw_polyline(spine.slice(49),INK,4.4)
	c.draw_polyline(spine.slice(49),Color("#ecc284"),2.2)
	c.draw_line(spine[57],spine[61],RED,4)
	c.draw_circle(eyes[0],3.0,INK)
	c.draw_circle(eyes[0],1.8,BRASS)

func _spinning(c:CanvasItem)->void:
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
	var accent:=_accent()
	c.draw_polyline(glint,accent,1.4 if rig_id!="float" else 0.78)
	if rig_id!="float":
		for k in [1,3,8,21,33]:
			c.draw_line(spine[k],spine[k+1],BRASS if k==3 else accent,5.0-k*0.08)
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
	if rig_id=="boat_jig":
		# Gold spool and a high-visibility tip for deep jigging.
		_band(c,85,19,10,16,BRASS)
		_band(c,85,21,9,6,Color("#ffd57d"))
		for i in [86,90,94]: _band(c,i,19,1,15,INK)
	c.draw_set_transform(Vector2.ZERO)
	if rig_id=="boat_jig":
		for i in range(45,63,3):
			c.draw_line(spine[i],spine[i+2],LIGHT if i%2 else RED,2.7)

func draw_rig(c:CanvasItem,end:Vector2,sag:float)->void:
	match rig_id:
		"pole": _bamboo(c)
		"gyeonji": _gyeonji(c)
		_: _spinning(c)
	if grade>1:
		c.draw_set_transform(BUTT,angle)
		var ring:=SILVER if grade==2 else Color("#efb848")
		for i in grade:
			var x:=12+i*8
			_band(c,x-1,-7,7,14,INK)
			_band(c,x,-6,5,12,ring)
			_band(c,x,-4,5,2,LIGHT)
		_band(c,83,-6,9,12,ring)
		_band(c,83,-5,9,2,LIGHT)
		_band(c,85,0,5,3,Color("#4b3f65"))
		c.draw_set_transform(Vector2.ZERO)
		if grade==3:
			var gem:=local(87,-1)
			c.draw_line(gem-Vector2(0,6),gem+Vector2(0,6),LIGHT,1.0)
			c.draw_line(gem-Vector2(5,0),gem+Vector2(5,0),LIGHT,1.0)
	if tune:
		# Fixed poles and gyeonji share the strengthened line, never a spinning reel.
		var alloy:Color=Tuning.TONES[tune]
		c.draw_set_transform(BUTT,angle)
		for i in tune:
			var x:=36+i*5
			_band(c,x,-6,4,12,INK)
			_band(c,x+1,-6,2,12,alloy)
			_band(c,x+1,-5,2,2,LIGHT)
		c.draw_set_transform(Vector2.ZERO)
		for i in tune:
			var joint:=60-3*i
			c.draw_line(spine[joint],spine[joint+1],alloy,3.0)
	var free:=PackedVector2Array()
	for i in range(19):
		var u:=float(i)/18.0
		free.append(eyes[-1].lerp(end,u)+Vector2.DOWN*(sag*4*u*(1-u)))
	_thread(c,free)

func _minnow(c:CanvasItem,eye:Vector2,tilt:float)->void:
	# A small jointed minnow with two dark treble hooks and a bright belly.
	c.draw_set_transform(eye,tilt)
	for x in [12,25]:
		var hook_points:=PackedVector2Array([Vector2(x,3),Vector2(x,10),Vector2(x+3,10),Vector2(x+4,6)])
		c.draw_polyline(hook_points,INK,2.3)
		c.draw_polyline(hook_points,SILVER,0.85)
		c.draw_line(Vector2(x,10),Vector2(x-3,7),INK,1.4)
	_band(c,19,-2,11,5,INK)
	_band(c,25,-4,6,9,INK)
	_band(c,25,-2,5,6,RED)
	_band(c,1,-4,20,9,INK)
	_band(c,4,-6,12,13,INK)
	_band(c,2,-3,18,7,Color("#ffe589") if coated else SILVER)
	_band(c,4,-4,13,4,Color("#e16e38") if coated else Color("#288383"))
	_band(c,4,2,13,2,LIGHT)
	for i in [10,13,16]: _band(c,i,-3,1,4,Color("#234753"))
	c.draw_circle(Vector2(5,-1),2.6,LIGHT)
	c.draw_circle(Vector2(5,-1),1.6,INK)
	c.draw_set_transform(Vector2.ZERO)

func hook(c:CanvasItem,eye:Vector2)->void:
	if rig_id=="lure":
		_minnow(c,eye,0.89)
		return
	c.draw_set_transform(eye)
	if rig_id=="boat_jig":
		_band(c,-2,-26,4,26,INK)
		_band(c,-3,-20,6,11,RED)
		_band(c,-2,-19,3,16,LIGHT)
		_band(c,-3,-16,5,4,BRASS)
	elif rig_id=="surf":
		_metal(c,-3,-22,6,12)
		_band(c,-2,-24,4,3,RED)
	elif rig_id=="gyeonji":
		_band(c,-2,-19,4,6,INK)
		_band(c,-1,-18,2,4,BRASS)
	elif rig_id=="pole": _slender_float(c,Vector2(0,-18))
	elif rig_id in ["sea_float","rock_float"]: _sea_float(c,Vector2(0,-20))
	var barb:=PackedVector2Array([Vector2.ZERO,Vector2(0,12),Vector2(-2,15),Vector2(-6,16),Vector2(-9,15),Vector2(-11,12),Vector2(-11,7),Vector2(-8,10)])
	c.draw_polyline(barb,INK,3.3)
	c.draw_polyline(barb,SILVER,1.35)
	c.draw_circle(Vector2.ZERO,2.6,INK)
	c.draw_circle(Vector2.ZERO,1.15,LIGHT)
	_band(c,-1.5,2,3,3,RED)
	c.draw_set_transform(Vector2.ZERO)

func _slender_float(c:CanvasItem,at:Vector2)->void:
	c.draw_line(at+Vector2(0,-19),at+Vector2(0,6),INK,3.7)
	for i in range(5):
		c.draw_line(at+Vector2(0,-19+3*i),at+Vector2(0,-16+3*i),RED if i%2==0 else LIGHT,2.3)
	c.draw_line(at+Vector2(0,-5),at+Vector2(0,4),INK,6)
	c.draw_line(at+Vector2(0,-5),at+Vector2(0,4),Color("#ffb649"),4)
	c.draw_line(at-Vector2(1,4),at-Vector2(1,1),LIGHT,1)

func _sea_float(c:CanvasItem,at:Vector2)->void:
	if rig_id=="rock_float":
		c.draw_line(at-Vector2(0,9),at+Vector2(0,8),INK,3)
		c.draw_circle(at,6.7,INK)
		c.draw_circle(at,5.5,Color("#b7e564"))
		c.draw_line(at-Vector2(5,0),at+Vector2(5,0),Color("#ec4b30"),3.2)
		c.draw_circle(at+Vector2(-1,-3),1.8,LIGHT)
		return
	c.draw_circle(at,8.3,INK)
	c.draw_circle(at,7.2,Color("#ef6131"))
	c.draw_circle(at+Vector2(0,-1),5.8,Color("#ff9132"))
	c.draw_line(at+Vector2(-6,2),at+Vector2(6,2),LIGHT,2.1)
	c.draw_circle(at+Vector2(-3,-3),1.6,LIGHT)
	c.draw_circle(at+Vector2(0,-7),1.6,INK)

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
	if rig_id=="lure":
		_minnow(c,at+Vector2(0,dip-15),0.19+sin(time*9)*0.17)
		return
	if rig_id in ["surf","gyeonji","boat_jig"]:
		# The weight moves under the surface. There is no floating bobber.
		var weight:=Vector2(0,dip-15)
		c.draw_line(weight,Vector2(0,1),LINE,0.9)
		if not water:
			if rig_id=="boat_jig":
				_band(c,-2,-15,4,15,RED)
				_band(c,-1,-15,2,13,LIGHT)
			elif rig_id=="surf": _metal(c,-3,-15,6,10)
			else: c.draw_circle(weight,2,BRASS)
		else:
			var below:=Vector2(0,17) if rig_id=="boat_jig" else Vector2(-5,10)
			c.draw_line(Vector2(0,1),below,Color("#d5f2dc79"),1)
			c.draw_circle(below,2.0,Color("#fac3768f"))
			if rig_id=="gyeonji":
				for i in 3:
					var u:=fposmod(time*2.1+i/3.0,1.0)
					var p:=Vector2(-26*u,3.2*sin(5.0*u))
					c.draw_line(p,p-Vector2(8,0.0),Color(0.92,0.98,0.83,0.65*(1.0-u)),1)
		c.draw_set_transform(Vector2.ZERO)
		return
	if rig_id in ["sea_float","rock_float","pole"]:
		# A cane float rises on a bite, a sea float dives.
		if rig_id=="pole": _slender_float(c,Vector2(0,dip+3))
		else: _sea_float(c,Vector2(0,dip-7))
		if water:
			_band(c,-9,0,18,1,Color("#d5f2dc"))
			if dip>0: _band(c,-9,1,18,dip+1,Color("#285f708e"))
		c.draw_set_transform(Vector2.ZERO)
		return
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
