extends RefCounted
## Inside the grower’s bay, looking along the rafters towards the service
## doors. Shared by the main view and the close-up of the front planter.
## Coordinates use the farm's 352-wide canvas. No gameplay RNG in this file.
const STEEL:=["","","56685b","396565","684742","24465a","2f3654"]
const TRIM:=["","","f3e6b6","e3f8db","ffdc96","a8edf2","e0e3ff"]
const TINT:=["","","88bbae","7cc4d1","ce8770","4a9dae","5b62a6"]
const GLOW:=["","","fff4b8","fffae2","ffd985","a5fff3","ffabd5"]
const FLOOR:=["","","b89261","85a394","b1825e","738e97","677895"]
var c
var stage:=2
var time:=0.
var dark:=false
var lit:=false
var edge:Color
var trim:Color
var tint:Color
var floor_color:Color
var light:Color

func box(x:float,y:float,w:float,h:float,col)->void:
	c.draw_rect(Rect2(roundf(x),roundf(y),w,h),Color(col) if col is String else col)

func bar(x:float,y:float,u:float,v:float,col,w:=1.)->void:
	c.draw_line(Vector2(x,y),Vector2(u,v),Color(col) if col is String else col,w)

func dot(x:float,y:float,a:float,col)->void:
	c.draw_circle(Vector2(roundf(x),roundf(y)),a,Color(col) if col is String else col)

func poly(vertices:Array,col:Color)->void:
	c.draw_colored_polygon(PackedVector2Array(vertices),col)

func draw(canvas,level:int,t:float,night:bool,weather:String,working:bool)->void:
	c=canvas
	stage=level
	time=t
	dark=night
	lit=stage==4 or stage==5 or (stage==6 and working)
	edge=Color(STEEL[stage])
	trim=Color(TRIM[stage])
	tint=Color(TINT[stage])
	floor_color=Color(FLOOR[stage])
	light=Color(GLOW[stage])
	# Only the material behind the glazing takes the outside weather.
	if dark:
		tint=tint.lerp(Color("233455"),.75)
		trim=trim.lerp(Color("6479a1"),.42)
		floor_color=floor_color.darkened(.28)
	elif weather=="Rain":tint=tint.darkened(.13)
	elif weather=="Snow":tint=tint.lightened(.32)
	_envelope(weather)
	_floor()
	_door()
	if stage==2:_hoops()
	else:_trusses()
	_equipment()
	c=null

func _envelope(weather:String)->void:
	for i in 26:
		var back:=tint.lerp(trim,.65*sin(i*PI/25))
		box(0,4*i,352,4,back)
	# Translucent side curtains and condensation. No sky layer, ground
	# foliage, falling snow or free-falling rain under the ridge.
	for s:int in [-1,1]:
		var outer:=176+176*s
		var inner:=176+65*s
		poly([Vector2(outer,0),Vector2(inner,29),Vector2(inner,77),Vector2(outer,102)],Color(edge,.22))
		for j in 18:
			var x:=outer-s*j*6
			var y:=8+j*2
			box(x,y,2,91-y-j,Color(trim,.18 if j%2 else .09))
		for i in 6:
			var x:=inner+i*s*19
			bar(x,39-i*4,x-s*8,63-i*4,Color(trim,.26),3)
		if weather in ["Rain","Snow"]:
			for j in 18:
				var x:=inner+s*(2+posmod(29*j,108))
				var y:=24+fposmod(j*17+time*(1+j%4),41)
				box(x,y,1,3+j%3,Color(trim,.53))
				box(x-1,y+3+j%3,2,1,trim)
	# Longitudinal curtain rails.
	for s:int in [-1,1]:
		for dx:int in [30,80,150]:
			bar(176+s*dx,0,176+s*dx*.37,46,edge,2)
			bar(176+s*dx,0,176+s*dx*.37,45,trim)

func _floor()->void:
	box(0,78,352,122,floor_color)
	for i in range(-6,7):
		bar(176+i*13,78,176+i*66,198,Color(edge,.51),1)
	for y:int in [81,87,98,114,134,161,194]:
		box(0,y,352,1,Color(edge,.54))
		box(0,y+1,352,1,Color(trim,.42))
	for i in 130:
		box(posmod(71*i,352),80+posmod(29*i,118),2+i%4,1,Color(edge,.2))
	for side:int in [-1,1]:
		var x0:=176+side*74
		var x1:=176+side*176
		for y:int in [0,3]:
			bar(x0,77+y,x1,99+y,edge if not y else trim,3)
		var x:=176+side*151
		box(x,93,8,106,edge)
		box(x+1,93,5,106,tint)
		for j in range(96,198,4):box(x+1,j,5,2,edge)
	# Soft bands of light cross the walkway.
	if not dark:
		for x:int in [3,111,239]:
			poly([Vector2(x+40,149),Vector2(x+81,149),Vector2(x+41,199),Vector2(x,199)],Color("fff5b825"))

func _door()->void:
	var high:=33 if stage==2 else 24
	box(101,high,150,79-high,edge)
	for i in 6:
		var x:=103+i*25
		box(x,high+1,22,73-high,tint.lerp(trim,.36))
		box(x,high+1,1,72-high,trim)
		bar(x+3,high+20,x+12,high+7,Color(trim,.46),3)
		box(x,high+24,22,2,edge)
		box(x,69,22,5,tint)
	box(153,42,46,38,edge)
	box(155,43,42,35,trim)
	for j in 2:
		var x:=156+20*j
		box(x,45,19,32,edge)
		box(x+1,46,17,20,tint.lightened(.16 if not dark else .03))
		bar(x+2,61,x+10,48,Color(trim,.64),3)
		box(x+1,67,17,8,tint)
		box(x+14-11*j,59,2,6,trim)
	box(151,78,50,2,"334345")
	box(153,80,46,2,trim)
	# Window over the double sliding door.
	box(166,31,20,9,edge)
	for j in 4:box(167+j*5,32,3,7,tint)
	for x:int in [121,230]:
		_fan(x,55,8)
	for x:int in [106,203]:
		_seedlings(x,76,7)

func _fan(x:int,y:int,m:int)->void:
	box(x-m-2,y-m-2,m*2+4,m*2+4,edge)
	box(x-m-1,y-m-1,m*2+2,m*2+2,trim)
	dot(x,y,m,"263c45")
	for i in 4:
		var a:=time*(2.1+stage*.47)+i*PI*.5
		bar(x,y,x+cos(a)*m*.73,y+sin(a)*m*.73,tint.lightened(.2),m*.37)
	dot(x,y,m*.22,trim)

func _seedlings(x:int,y:int,n:int)->void:
	box(x-2,y-1,6*n+1,4,edge)
	box(x-2,y-1,6*n+1,1,trim)
	for j in n:
		var k:=x+j*6
		var h:=y-5-(j*3)%5
		bar(k+2,y-1,k,h,"36633f",2)
		bar(k+1,y-4,k+4,h-1,"649440",3)
		box(k+3,h-2,3,2,"bfd864")
		box(k-2,h,3,2,"82b74c")

func _hoops()->void:
	for data in [[74,24,48],[98,15,60],[130,4,76],[167,-6,99],[209,-20,130]]:
		var w:int=data[0]
		var y:int=data[1]
		var h:int=data[2]
		var pts:=PackedVector2Array()
		for j in 49:
			var a:=PI*j/48
			pts.append(Vector2(roundf(176+w*cos(a)),roundf(y+h*(1-sin(a)))))
		c.draw_polyline(pts,edge,4)
		c.draw_polyline(pts,trim,1.5)
		for s:int in [-1,1]:
			var x:=176+s*w
			if w>176:continue
			box(x-2,y+h-1,4,25,edge)
			box(x-1,y+h,1,22,trim)
	# Roll-up side film, green clamp bands, and tension cords.
	for s:int in [-1,1]:
		var x:=176+176*s
		var k:=176+74*s
		bar(x,47,k,59,edge,6)
		bar(x,46,k,58,"e2dbac",4)
		for j in 6:
			box(x-s*(6+j*17),43+2*j,2,8,"53755a")
		bar(x,75,k,69,edge,2)
		for j in 4:
			var u:=x-s*(10+j*22)
			bar(u,50+j*2,u,84-j*3,Color("fcf3bbab"))
	_hanging_lamp(176,24,11)

func _trusses()->void:
	# A glazed gable seen through the successive steel frames.
	for data in [[74,16,48],[102,5,49],[134,-8,51],[168,-24,53],[223,-48,55]]:
		var w:int=data[0]
		var y:int=data[1]
		var bottom:int=data[2]
		for s:int in [-1,1]:
			var x:=176+s*w
			bar(176,y,x,bottom,edge,4)
			bar(176,y-1,x,bottom-1,trim,1.6)
			if w<=176:
				var end:=78+(w-74)*.22
				box(x-2,bottom-1,5,end-bottom+3,edge)
				box(x-1,bottom,1,end-bottom+1,trim)
				bar(x,bottom+13,x-s*20,bottom-9,edge,2)
				box(x-3,bottom-2,7,3,trim)
	for s:int in [-1,1]:
		var outer:=176+176*s
		var inner:=176+74*s
		for y:int in [0,11,26]:
			bar(inner,48+y,outer,54+1.6*y,edge,3)
			bar(inner,47+y,outer,53+1.6*y,trim)
		for i in 4:
			var x:int=176+s*[88,117,149,172][i]
			bar(x,8,x,81+i*5,Color(edge,.4))
		# Vents propped open on warm days.
		if stage==3:
			var v:=4 if dark else 10
			poly([Vector2(176+s*98,25),Vector2(176+s*148,22),Vector2(176+s*148,22+v),Vector2(176+s*98,25+v)],edge)
			bar(176+s*98,25,176+s*148,22,trim,3)
			for j in 5:
				bar(176+s*(100+10*j),25-j*.7,176+s*(102+10*j),25-j*.7+v,trim)
	box(0,28,352,3,edge)
	box(0,28,352,1,trim)
	for x:int in [52,298]:
		bar(x,29,x+17,13,edge,2)
		bar(x,29,x-17,13,edge,2)
		if stage>=4:_fan(x,45,10)
	if stage==4:
		for y:int in [58,63,68]:
			for x:int in [0,251]:
				box(x,y,101,4,"764837")
				box(x,y,101,2,"f5a354")
				box(x,y,101,1,"ffda80")
		for x:int in [26,97,176,255,326]:_hanging_lamp(x,37,13)
	elif stage>=5:
		var led:=light if lit else Color("a7c4cc")
		for x:int in [14,106,198,290]:
			var w:=48
			for u in [x+4,x+w-5]:box(u,30,1,8,edge)
			box(x-1,37,w+2,5,edge)
			box(x,37,w,1,trim)
			if lit:
				poly([Vector2(x,42),Vector2(x+w,42),Vector2(x+w+14,82),Vector2(x-14,82)],Color(light,.14))
				box(x-2,39,w+4,6,Color(light,.26))
			for j in 12:box(x+4*j,40,3,2,led)
		if stage==6:
			box(0,20,352,4,edge)
			box(0,21,352,1,"90c2ed")
			for j in 32:box(11*j,23,3,1,light)
	else:
		for x:int in [63,176,289]:_hanging_lamp(x,36,9)

func _hanging_lamp(x:int,y:int,w:int)->void:
	var on:=dark or lit
	box(x-1,maxi(0,y-17),2,15,edge)
	if on:
		poly([Vector2(x-w,y),Vector2(x+w,y),Vector2(x+w*2,y+34),Vector2(x-w*2,y+34)],Color(light,.19))
		dot(x,y+1,w,Color(light,.19))
		dot(x,y+1,w*.55,Color(light,.28))
	dot(x,y+1,3,"fffad7" if on else trim)
	for j in 5:
		var k:=roundi(w*(.28+.18*j))
		box(x-k,y+j-5,2*k,1,edge)
		box(x-k,y+j-5,2,1,trim)
	box(x-w,y,2*w,2,light if on else edge)

func _tank(x:int,y:int,col:Color)->void:
	box(x-13,y-34,26,34,edge)
	box(x-11,y-33,22,31,col)
	for j in [5,14,25]:
		box(x-12,y-32+j,24,2,edge)
		box(x-12,y-32+j,24,1,col.lightened(.46))
	box(x-8,y-33,3,30,Color(trim,.38))
	box(x-13,y-35,26,2,trim)
	box(x+4,y-38,5,3,edge)
	box(x+5,y-39,3,2,light)
	dot(x,y-6,2,trim)

func _panel(x:int,y:int)->void:
	box(x-2,y,4,28,edge)
	box(x-15,y-12,30,23,edge)
	box(x-14,y-11,28,21,trim)
	box(x-12,y-10,24,15,"1c3645")
	for i in 7:
		var h:=roundi(5+3*sin(time*1.2+i+2.1))
		box(x-10+3*i,y+3-h,2,h,"6becbc" if i<5 else "ffcb6c")
	for i in 3:
		dot(x-9+i*4,y+7,1,edge)
	box(x+4,y+6,6,2,"277663" if sin(time*3)<.5 else "63ffd2")

func _crate(x:int,y:int)->void:
	box(x,y,27,14,"633e30")
	for j in 3:
		box(x+1,y+j*4+1,25,3,"cd8745")
		box(x+1,y+j*4+1,25,1,"ffca7b")
	for s:int in [2,22]:box(x+s,y,3,13,"985a35")
	box(x+9,y+2,9,2,"704735")

func _equipment()->void:
	if stage==2:
		_tank(328,114,Color("438c9f"))
		for j in 3:
			c.draw_arc(Vector2(317+j*2,132),11,-.7,TAU-.8,22,Color("207866"),2)
		bar(319,119,328,108,"226859",3)
		for i in 4:
			box(13+i*6,76-i%2*8,2,44,"894f36")
			box(11+i*6,115,6,9,edge)
			box(12+i*6,115,3,6,trim)
		_crate(9,118)
		_crate(11,132)
		for s:int in [61,277]:_seedlings(s-16,85,6)
	elif stage==3:
		for i in [0,1]:
			var x:int=5+i*314
			for j in 3:
				var y:=85+17*j
				_seedlings(x+3,y-1,5)
				box(x,y,29,3,edge)
				box(x,y,29,1,trim)
				for d in [1,26]:box(x+d,y,2,17,edge)
			_crate(x,136)
	elif stage==4:
		for x:int in [17,335]:
			_tank(x,110,Color("bd633f"))
			dot(x,85,6,edge)
			dot(x,85,4,trim)
			bar(x,85,x+2,83,edge,1)
			box(x-10,111,20,24,edge)
			for j in 4:box(x-7,116+3*j,14,2,"ffa348" if j%2==0 else "bd6233")
			for j in 3:
				var q:=fposmod(time*.55+j*.32,1)
				bar(x+sin(q*8)*2,68-q*14,x+sin(q*8+1)*2,63-q*14,Color("fff2bd61"),2)
	else:
		for x:int in [17,335]:
			_tank(x,135,Color("48a295") if stage==5 else Color("746faf"))
			_panel(x,79)
		if stage==6:
			for x:int in [71,218]:
				box(x,55,56,23,"273245")
				for j in 3:
					box(x+1,56+j*7,54,1,"9daeda")
					for k in 9:
						box(x+3+k*6,58+j*7,3,4,"76b597" if (j+k)%3 else "add97c")
			# Scanning head runs on the near rail.
			var sx:=roundi(176+118*sin(time*.37))
			box(sx-8,19,16,8,edge)
			box(sx-6,20,12,5,"e6f2ff")
			box(sx-4,26,8,6,"182d43")
			box(sx-2,29,4,2,"56ffdb")
	# A cart, seedling trays and harvest tubs frame the aisle.
	for x:int in [13,335]:
		dot(x,188,4,edge)
		dot(x+10,188,4,edge)
		box(x-10,181,29,6,edge)
		if stage<5:
			_crate(x-9,168)
			_seedlings(x-6,169,4)
		else:
			box(x-8,167,25,15,edge)
			box(x-7,168,23,11,tint)
			box(x-8,167,25,2,trim)
			box(x,170,8,2,edge)
