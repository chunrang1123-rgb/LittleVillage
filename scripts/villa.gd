extends RefCounted
## The same centre steps and chimney serve all three remodels. Bake once
## per combination on the farm canvas, without changing its world transform.
const Pixels=preload("res://scripts/interior_pixels.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const INK:=0x392a30
const OAK:=0x9f5934
const AMBER:=0xd8894c
const SLATE:=0x3e495b
const BLUE:=0x293341

static func paint(c,b:Rect2,tier:int)->void:
	var season:int=c.state._season_index()
	var night:bool=Sun.darkness(c.state.day,c.state.minute_of_day)>0.22
	var key:=Vector3i(tier,season,int(night))
	if not c.has_meta(&"solnae_villa"):c.set_meta(&"solnae_villa",{})
	var cache:Dictionary=c.get_meta(&"solnae_villa")
	if not cache.has(key):cache[key]=ImageTexture.create_from_image(bake(tier,season,night))
	c.draw_texture_rect(cache[key],b,false)
	if night:
		var k:=b.size/Vector2(260,142)
		var pulse:float=0.0 if c.get(&"gentle") else sin(c.ambience_phase*2)
		for x in [110,150]:
			var at:=b.position+Vector2(x,92)*k
			for j in 3:
				c.draw_circle(at,(7+j*5+pulse)*k.x,Color(1.0,0.69,0.3,0.12-j*0.03))

static func _stone(p:Pixels,x:int,y:int,w:int,h:int)->void:
	p.r(x,y,w,h,0xc8ac92)
	for j in range(0,h-1,5):
		var u:=0
		while u<w:
			var d:=mini(p.rng.randi_range(7,17),w-u)
			p.r(x+u,y+j,d-1,mini(4,h-j),[0xf7ddbc,0xfce9cb,0xe5c6a5,0xeed2b3][p.rng.randi_range(0,3)])
			u+=d

static func _post(p:Pixels,x:int,y:int,h:int)->void:
	p.r(x-3,y,7,h,INK)
	p.r(x-2,y,4,h-2,OAK)
	p.r(x-2,y,1,h-2,AMBER)
	p.r(x-4,y+h-5,9,5,INK)
	p.r(x-3,y+h-4,7,3,0x99867c)
	p.r(x-3,y+h-4,6,1,0xe4cba7)

static func _glass(p:Pixels,x:int,y:int,w:int,h:int,panes:int,night:bool,lattice:=false)->void:
	p.panel(x-2,y-2,w+4,h+5,INK,OAK)
	p.r(x,y,w,h,BLUE)
	# Reflected layered mountain ridges, then vertical streaks and mullions.
	for i in range(1,w-1):
		var ridge:=roundi(h*(.35+.14*sin((x+i)*.2)+.05*cos(i*.55)))
		var hill:=roundi(h*(.66+.1*cos((x+i)*.3)))
		p.r(x+i,y+1,1,h-2,0xffd887 if night else 0xa3d5d3)
		p.r(x+i,y+ridge,1,h-ridge-1,0xffefb7 if night else 0x5f9098)
		p.r(x+i,y+hill,1,h-hill-1,0xe8914d if night else 0x345869)
		if (i+3)%21 in [0,3,4]:p.r(x+i,y+2,1,h-5,0xffe6a5 if night else 0x8cbec2)
	for j in range(panes):
		var u:=x+roundi(w*float(j)/panes)
		p.r(u,y,2,h,INK)
		p.r(u+2,y+1,1,h-2,0xffdb89 if night else 0x426271)
	if lattice:
		for j in range(y+5,y+h-2,5):p.r(x,j,w,1,0x704837)
	else:p.r(x,y+int(h*.22),w,2,INK)
	p.r(x-2,y+h+1,w+3,1,0xe5ac73)

static func _hip(p:Pixels,x:int,y:int,w:int,h:int,snow:bool,curved:=false)->void:
	var inset:=mini(h,w/5)
	for j in range(h):
		var left:=roundi(inset*(1.0-float(j)/h))
		p.r(x+left,y+j,w-2*left,1,INK)
		p.r(x+left+2,y+j,w-2*left-4,1,SLATE if j%8<6 else BLUE)
	for i in range(2,w-2,7):
		var at:=x+inset+roundi(i*float(w-2*inset)/w)
		p.line(at,y,x+i,y+h-3,BLUE,3)
		p.line(at,y,x+i,y+h-3,0x758294)
		if snow:
			p.line(at+1,y,x+i+1,y+int(h*.77)+p.rng.randi_range(-3,2),0xd4e1ef,4)
	if snow:
		for j in range(h/2):
			var off:=inset-roundi(inset*float(j)/h)
			p.r(x+off,y+j,w-off*2,1,0xfffaf0 if j<4 else 0xdfe9f3)
	p.panel(x+inset-3,y-2,w-2*inset+6,6,BLUE,0xf8fbfa if snow else 0x687388)
	for i in w:
		var t:=0
		if curved:t=roundi(pow(absf(i*2.0/w-1.0),5)*10)
		var end:=y+h-t
		p.r(x+i,end-2,1,8,INK)
		p.r(x+i,end-2,1,3,0xe9f3fa if snow else 0x596474)
		p.r(x+i,end+2,1,2,AMBER if i%7<4 else OAK)
		if i%7==3:p.r(x+i-1,end-2,3,2,BLUE)

static func _gable(p:Pixels,mid:int,y:int,radius:int,h:int,snow:bool,night:bool)->void:
	for j in range(h+1):
		var a:=roundi(radius*float(j)/h)
		p.r(mid-a,y+j,a*2+1,1,INK)
		p.r(mid-a+4,y+j,a*2-7,1,AMBER if j%4 else OAK)
		p.r(mid-a+11,y+j,a*2-21,1,0xffcc72 if night else 0x8cbbbd)
		for i in range(-a+11,a-10):
			if absi(i)%12<2:p.r(mid+i,y+j,1,1,INK)
			elif j>h*.7+sin(i*.21)*4:p.r(mid+i,y+j,1,1,0xffeba5 if night else 0x4d7988)
	for side in [-1,1]:
		var end:int=mid+radius*side
		p.line(mid-3,y-2,end-3,y+h-2,BLUE,7)
		p.line(mid-2,y-2,end-2,y+h-2,0xfffbf2 if snow else 0x677486,4)
		p.line(mid-1,y+4,end-1,y+h+4,0xfbc480,2)
	p.r(mid-radius+4,y+h,radius*2-8,5,INK)
	p.r(mid-radius+4,y+h+1,radius*2-8,2,OAK)

static func _door(p:Pixels,night:bool)->void:
	p.panel(114,77,32,43,INK,0x663b2d)
	p.panel(117,80,26,40,INK,OAK)
	for i in range(118,143,4):p.r(i,82,1,36,AMBER)
	_glass(p,119,83,22,17,4,night,true)
	p.r(129,81,2,38,INK)
	for x in [126,132]:
		p.r(x,104,2,7,INK)
		p.r(x,104,1,6,0xffd47a)
	for x in [110,150]:
		p.panel(x-3,86,7,12,INK,0xffdda0 if night else 0xe6a856)
		p.r(x-1,87,2,10,0xfffee3)
		p.r(x-4,85,9,2,INK)
		p.r(x-1,98,3,3,OAK)

static func _porch(p:Pixels,tier:int,snow:bool)->void:
	p.panel(9,117,242,16,INK,0x744435)
	for j in range(118,127,3):
		p.r(10,j,239,2,0xd99355)
		p.r(11,j,238,1,0xf1b572)
		for i in range((j*5)%35+12,248,35):p.r(i,j,1,2,OAK)
	for j in range(4):
		var w:=18+j*4
		p.panel(130-w,124+4*j,2*w,6,INK,0x987365)
		p.r(131-w,125+4*j,2*w-2,2,0xfff5eb if snow else 0xeac9a5)
	for i in [14,166]:
		var w:=80
		if tier==1:w=66
		for j in range(i,i+w,10):p.r(j,111,3,16,INK)
		p.panel(i-3,109,w,4,INK,AMBER)
		if snow:p.r(i-3,108,w,2,0xfff8ee)

static func _planting(p:Pixels,x:int,y:int,w:int,s:int)->void:
	p.bevel(x,y,w,10,INK)
	p.r(x+2,y+1,w-4,7,0x9d6451)
	p.r(x+1,y+1,w-2,2,0xe4b081)
	for i in range(x+5,x+w-3,4):
		var yy:=y-p.rng.randi_range(0,4)
		p.oval(i,yy,4,4,0x304941)
		p.oval(i,yy-2,3,3,0x61824a)
		p.oval(i-1,yy-3,2,1,0xa7b65e)
		if s==3:p.oval(i,yy-5,4,2,0xfff9ec)
		elif p.rng.randf()>.3:p.flower(i,yy-5,[0xff94a9,0xffefe5,0xe67736][s])

static func _pine(p:Pixels,x:int,y:int,snow:bool)->void:
	p.line(x,y,x+5,y-20,INK,5)
	p.line(x+5,y-20,x-3,y-33,INK,4)
	p.line(x+1,y,x+6,y-20,0x965839,2)
	p.line(x+6,y-20,x-2,y-33,0x965839,2)
	p.line(x+2,y-14,x-11,y-24,INK,3)
	p.line(x+4,y-21,x+14,y-30,INK,3)
	for v in [Vector2i(-9,-24),Vector2i(14,-30),Vector2i(-1,-38)]:
		var pos:Vector2i=Vector2i(x,y)+v
		for i in 4:
			var u:=pos.x-7+i*5
			var h:=pos.y+absi(i-2)*2
			p.oval(u,h,6,5,0x2c4943)
			p.oval(u,h-3,6,4,0x447257)
			p.oval(u-1,h-5,4,2,0x88a758)
			if snow:p.oval(u,h-6,6,3,0xfffcf2)

static func bake(tier:int,season:int,night:bool)->Image:
	var p:=Pixels.new()
	p.new_image(260,142,912+tier)
	var snow:=season==3
	# Exterior masonry chimney meets the farmhouse's existing smoke source.
	p.panel(13,14,17,88,INK,0xb89477)
	_stone(p,14,15,15,73)
	p.r(26,15,3,64,0x927463)
	p.panel(10,11,23,6,INK,SLATE)
	p.r(11,10,21,2,0xfff9ea if snow else 0x748394)
	p.panel(14,55,232,65,INK,OAK)
	_stone(p,16,57,228,61)
	match tier:
		1:
			# Paper lattices under an overhanging curved eave.
			for x in [20,64,102,158,196,240]:_post(p,x,61,58)
			for x in [28,72,166,204]:
				_glass(p,x,78,28,29,5,night,true)
				p.panel(x-3,110,34,5,INK,AMBER)
			p.panel(14,61,232,11,INK,OAK)
			p.r(16,69,228,2,AMBER)
			for x in range(17,240,11):p.panel(x,60,7,8,INK,AMBER)
			_hip(p,2,8,256,50,snow,true)
		2:
			# Standing-seam roof and a deep, projecting timber garden room.
			_hip(p,25,16,231,41,snow)
			_glass(p,163,69,65,46,4,night)
			_post(p,238,63,56)
			p.panel(15,44,88,77,INK,OAK)
			for i in range(17,100,4):p.r(i,48,2,69,AMBER)
			_glass(p,23,56,71,57,5,night)
			_gable(p,59,4,55,46,snow,night)
			_post(p,17,54,65)
			_post(p,101,54,65)
			p.panel(104,65,53,8,INK,OAK)
			p.r(104,66,53,2,0xfff6db if snow else 0x936b54)
		_:
			# An offset upper gallery and glazed ridge above a wraparound deck.
			p.panel(30,22,199,61,INK,OAK)
			for i in range(32,228,4):p.r(i,26,2,50,AMBER)
			_glass(p,42,33,79,31,5,night)
			_hip(p,18,6,205,20,snow)
			p.panel(132,28,100,43,INK,0xb77d55)
			_glass(p,139,36,85,28,6,night)
			_gable(p,181,3,56,29,snow,night)
			for x in [35,129,228]:_post(p,x,32,34)
			# Brass handrail over the planter boxes.
			for i in range(28,236,9):p.r(i,51,2,16,BLUE)
			p.panel(24,49,214,4,INK,0xefbd76)
			_planting(p,47,61,41,season)
			_planting(p,170,61,41,season)
			p.panel(6,65,248,11,INK,SLATE)
			p.r(8,66,244,2,0xf9ede1 if snow else 0x778291)
			p.r(9,71,242,3,AMBER)
			for i in range(14,244,8):p.r(i,71,4,4,OAK)
			for i in [23,160]:_glass(p,i,79,76,37,5,night)
			for i in [17,103,156,242]:_post(p,i,75,44)
	_door(p,night)
	_porch(p,tier,snow)
	_pine(p,22,131,snow)
	_planting(p,4,128,38,season)
	_planting(p,55,125,39,season)
	_planting(p,166,126,47,season)
	for x in [219,238,232]:
		p.jar(x,133,18 if x==238 else 13,0x844534,0x512e2a)
		p.r(x-4,133-(18 if x==238 else 13),9,2,0xfff6e9 if snow else INK)
	return p.im
