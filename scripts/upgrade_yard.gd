extends RefCounted
## Hardware is mounted on the existing well, jar stand and barn walls.
## The walks, fences and family routes therefore stay where they were.
const Art=preload("res://scripts/minhwa_art.gd")

static func _box(c,p:Vector2,x:int,y:int,w:int,h:int,col:String,a:=1.0)->void:
	var tint:=Color(col)
	tint.a*=a
	c.draw_rect(Rect2(p+Vector2(x,y),Vector2(w,h)),tint)

static func _fade(c,p:Vector2,width:float)->float:
	return 0.46 if absf(c.player.x-p.x)<width and c.player.y<=p.y and c.player.y>p.y-53 else 1.0

static func tank(c,well:Vector2,winter:bool)->void:
	var n:int=c.state.improvements.level("well")
	if n==0:return
	var p:=well+Vector2(-31,-5)
	var a:=_fade(c,p,18)
	var h:=19+n*5
	var w:=8+n*2
	c._shadow(p,2*w+6,7,0.15)
	# Glazed enamel reservoir with a ribbed shell, roof gutter and stopcock.
	_box(c,p,-w-1,-h,2*w+2,h-3,"#263e47",a)
	_box(c,p,-w+1,-h-2,2*w-2,h+1,"#293f43",a)
	_box(c,p,-w,-h+1,w*2,h-5,"#21617a",a)
	_box(c,p,-w+1,-h+2,w*2-6,h-6,"#338ead",a)
	_box(c,p,-w+3,-h+2,4,h-6,"#78bfd0",a)
	_box(c,p,-w+4,-h+2,1,h-6,"#aed3ca",a)
	for y in range(-h+5,-5,6):
		_box(c,p,-w,y,2*w,1,"#174a61",a)
		_box(c,p,-w+1,y+1,2*w-6,1,"#73b3bf",a)
	_box(c,p,-w+2,-h-3,2*w-4,5,"#416676",a)
	_box(c,p,-w+3,-h-3,2*w-7,2,"#fcffff" if winter else "#8bc8cc",a)
	_box(c,p,-4,-h-6,8,4,"#34444a",a)
	_box(c,p,-3,-h-6,6,1,"#96a9a3",a)
	_box(c,p,-1,-43,3,43-h-4,"#464745",a)
	_box(c,p,-1,-43,13,3,"#474440",a)
	_box(c,p,0,-43,12,1,"#f4e5b7",a)
	_box(c,p,-7,-5,15,4,"#353837",a)
	_box(c,p,w-4,-9,12,3,"#4d3931",a)
	_box(c,p,w-4,-9,12,1,"#ddaa68",a)
	_box(c,p,w-2,-12,2,5,"#735133",a)
	_box(c,p,w-4,-12,6,2,"#ed6832",a)
	if n>=2:
		_box(c,p,0,-h+5,6,15,"#1a475d",a)
		_box(c,p,1,-h+6,4,13,"#e1eadf",a)
		_box(c,p,1,-h+10,4,9,"#66cfc9",a)
		for y in [7,10,13,16]:_box(c,p,1,-h+y,2,1,"#385960",a)
	if n==3:
		_box(c,p,-w-4,-14,12,13,"#273d41",a)
		_box(c,p,-w-3,-13,10,10,"#acb8a8",a)
		for y in [-11,-9,-7]:
			_box(c,p,-w-2,y,5,1,"#405853",a)
		_box(c,p,-w+4,-11,2,2,"#9deb82" if sin(c.ambience_phase*3.0)>0 else "#658c55",a)

static func _crate(c,p:Vector2,red:bool,a:float)->void:
	_box(c,p,0,-11,16,11,"#5a3928",a)
	for i in 4:
		var y:=-11-i%2
		_box(c,p,1+3*i,y,4,5,"#8f361e" if red else "#35592d",a)
		_box(c,p,1+3*i,y,3,3,"#e76236" if red else "#77a344",a)
		_box(c,p,1+3*i,y,2,1,"#ffbd65" if red else "#b1d759",a)
	for y in [-7,-4]:
		_box(c,p,1,y,14,2,"#cd8941",a)
		_box(c,p,1,y,13,1,"#ffca70",a)
	for x in [2,12]:_box(c,p,x,-7,2,6,"#93542b",a)

static func store(c,base:Vector2,winter:bool)->bool:
	var n:int=c.state.improvements.level("larder")
	if n==0:return false
	var p:=base+Vector2(14,0)
	var a:=_fade(c,p,36)
	var w:=21+4*n
	var h:=25+4*n
	c._shadow(p,w*2+5,10,0.18)
	_box(c,p,-w,-h,w*2,h-3,"#573524",a)
	_box(c,p,-w+2,-h,2*w-4,h-8,"#413025",a)
	for x in range(-w+5,w-3,5):
		_box(c,p,x,-h,3,h-6,"#724731",a)
	_box(c,p,-w-1,-6,2*w+2,5,"#584535",a)
	_box(c,p,-w,-6,2*w,2,"#bd9765",a)
	for x in [-w,w-4]:
		_box(c,p,x,-h,4,h-5,"#622f1d",a)
		_box(c,p,x,-h,2,h-5,"#cd8148",a)
	# Cool jar shelf stays on the left even when the cold room expands.
	Art.sprite(c,"courtyard",4,Rect2(p+Vector2(-w+4,-25),Vector2(26,19)),Color(1,1,1,a))
	if n>=2:
		var x:=w-25
		_box(c,p,x,-h+2,20,h-6,"#344845",a)
		_box(c,p,x+1,-h+3,18,h-9,"#b5cfc4",a)
		_box(c,p,x+2,-h+4,3,h-11,"#dee7d3",a)
		_box(c,p,x+10,-h+3,1,h-9,"#5b8786",a)
		_box(c,p,x+8,-20,4,6,"#4f5855",a)
		_box(c,p,x+12,-h+6,5,3,"#1b524f",a)
		_box(c,p,x+13,-h+7,3,1,"#94eea7",a)
		_box(c,p,x+3,-9,14,1,"#56716d",a)
	if n==3:
		_box(c,p,-7,-26,13,14,"#3d3e36",a)
		_box(c,p,-6,-25,11,11,"#a2aaa0",a)
		for y in range(-24,-14,2):_box(c,p,-5,y,9,1,"#40595a",a)
		_crate(c,p+Vector2(-8,-2),false,a)
	else:
		_crate(c,p+Vector2(4,-2),false,a)
	_crate(c,p+Vector2(-w+3,0),true,a)
	# Green ribbed metal canopy with a rolled sunblind.
	for j in 6:
		var x:=-w+3-j
		var y:=-h-11+2*j
		var roof:="#31524e" if j==0 else ("#e2f3ec" if winter else "#588678")
		_box(c,p,x,y,-2*x,2,"#2c3736",a)
		_box(c,p,x+1,y,-2*x-2,2,roof,a)
		for rib in range(x+3,-x-1,5):
			_box(c,p,rib,y,1,2,"#aecac0" if winter else "#719b83",a)
			_box(c,p,rib+1,y,1,2,"#93acac" if winter else "#436959",a)
	_box(c,p,-w-3,-h+1,w*2+6,4,"#433327",a)
	_box(c,p,-w-2,-h+1,w*2+4,2,"#b86a34",a)
	_box(c,p,-w-1,-h+1,w*2+1,1,"#f5ce7c",a)
	return true

static func vent(c,id:String)->void:
	if not c.state.frontier or not c.state.housing_built(id):return
	var n:int=c.state.improvements.level("barn")
	if n==0:return
	var body:Rect2=c._housing_body(id)
	var tiny:bool=c._yard_coop(id)
	var wide:bool=c.state.housing_level(id)>1
	var span:=24 if tiny else (53 if wide else 37)
	var p:=Vector2(roundf(body.get_center().x),body.end.y-(32 if tiny else (56 if wide else 44)))
	for side in ([1] if tiny or n<3 else [-1,1]):
		var at:=p+Vector2(side*(19 if tiny else span),0)
		var a:=_fade(c,at,12)
		var radius:=6 if tiny else 8
		_box(c,at,-radius-2,-radius-2,radius*2+4,radius*2+4,"#47362a",a)
		_box(c,at,-radius-1,-radius-1,radius*2+2,radius*2+2,"#b7b29a",a)
		if n==1:
			for y in range(-radius,radius,3):_box(c,at,-radius,y,radius*2,2,"#515a50",a)
			continue
		c.draw_circle(at,radius,Color(0.14,0.2,0.22,a))
		for i in 4:
			var v:=Vector2.from_angle(i*PI/2+c.ambience_phase*6.0)
			var end:=at+v*float(radius-2)
			c.draw_line(at,end,Color(0.65,0.79,0.77,a),2)
			c.draw_line(end,end+v.orthogonal()*2,Color(0.84,0.87,0.73,a),2)
		_box(c,at,-1,-1,3,3,"#dd8737",a)
		if n==3 and c.state.season_name()=="Summer":
			_box(c,at,-2,radius+2,4,3,"#567878",a)
			for j in 10:
				var t:=fposmod(c.ambience_phase*0.7+j*0.37,1.0)
				var mist:=Vector2(sin(float(j)*3.83+t)*t*11,radius+5+t*17)
				c.draw_circle(at+mist,1.0+t*1.35,Color(0.78,0.96,1.0,0.61*(1.0-t)*a))
