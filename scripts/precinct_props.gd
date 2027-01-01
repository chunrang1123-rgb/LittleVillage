extends RefCounted
const A=preload("res://scripts/minhwa_art.gd")
const CREAM:=Color("#fff4ce")
const SHADOW:=Color("#554230")
const SEA:=Color("#37595b")
const RED:=Color("#be352b")

static func _brick(c,p:Vector2,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(p.x+x,p.y+y,w,h),col)

static func arrow(c,p:Vector2)->void:
	_brick(c,p,-2,-6,4,9,CREAM)
	for i in 5:_brick(c,p,-7+i,i+1,14-i*2,1,CREAM)

static func _letters(c,p:Vector2)->void:
	# Freestanding Korean street post box, rain hood and pickup-time card.
	c._ellipse_shadow(p,24,7)
	_brick(c,p,-9,-3,18,4,SHADOW)
	_brick(c,p,-4,-17,8,15,Color("803229"))
	_brick(c,p,-2,-15,4,11,RED)
	_brick(c,p,-10,-34,20,24,Color("7f271e"))
	_brick(c,p,-9,-34,16,22,RED)
	_brick(c,p,-8,-35,14,3,Color("f98552"))
	_brick(c,p,-11,-34,21,2,RED)
	_brick(c,p,-8,-30,14,4,SHADOW)
	_brick(c,p,-9,-31,16,2,Color("edb482"))
	_brick(c,p,-6,-23,10,6,CREAM)
	_brick(c,p,-5,-22,7,1,Color("c15f48"))
	_brick(c,p,-5,-20,5,1,SHADOW)

static func _stacks(c,p:Vector2,n:int)->void:
	c._ellipse_shadow(p,n*13,6)
	for i in n:
		var q:=p+Vector2(i*13-6*n,-i%2*3)
		for j in 1+i%2:
			var pt:=q-Vector2(0,9*j)
			_brick(c,pt,0,-9,14,10,Color("855536"))
			_brick(c,pt,1,-9,11,8,Color("d9a365"))
			_brick(c,pt,4,-9,3,8,Color("ffd88c"))
			_brick(c,pt,0,-10,13,2,Color("edba80"))
			_brick(c,pt,8,-6,3,2,SHADOW)

static func _hydrant(c,p:Vector2)->void:
	c._ellipse_shadow(p,16,5)
	_brick(c,p,-6,-4,12,4,Color("752722"))
	_brick(c,p,-4,-17,8,15,Color("9e392e"))
	_brick(c,p,-4,-17,5,14,Color("d65233"))
	_brick(c,p,-7,-13,14,5,RED)
	_brick(c,p,-2,-13,5,5,SHADOW)
	_brick(c,p,-2,-13,4,3,Color("dda567"))
	_brick(c,p,-5,-18,10,2,Color("ef9446"))
	_brick(c,p,-3,-20,6,2,RED)

static func _emblem(c,p:Vector2,ink:Color,kind:int)->void:
	# Small coloured gate markers without competing text labels.
	c._ellipse_shadow(p,20,5)
	_brick(c,p,-9,-3,18,4,SHADOW)
	_brick(c,p,-7,-24,14,22,Color("897a63"))
	_brick(c,p,-7,-23,12,20,Color("ead8ad"))
	_brick(c,p,-9,-23,18,17,ink.darkened(.32))
	_brick(c,p,-9,-23,16,15,ink)
	_brick(c,p,-9,-24,18,2,ink.lightened(.55))
	match kind:
		0,2:
			_brick(c,p,-2,-18,2,8,CREAM)
			_brick(c,p,-6,-20,4,5,CREAM)
			_brick(c,p,0,-18,5,4,CREAM)
		1:
			_brick(c,p,-6,-19,11,7,CREAM)
			c.draw_polyline(PackedVector2Array([p+Vector2(-6,-18),p+Vector2(-1,-15),p+Vector2(4,-18)]),RED,1)
		3:
			for i in 5:_brick(c,p,-5+i,-13-i*2,9-i*2,2,Color("ffda75"))
			_brick(c,p,-2,-15,3,4,CREAM)
		4:
			for i in 5:_brick(c,p,-6+i,-20+i*2,11-i*2,2,Color("ffdf7a"))
			_brick(c,p,-3,-18,5,2,ink)
		5:
			_brick(c,p,-6,-17,11,4,CREAM)
			_brick(c,p,-2,-20,4,10,CREAM)
		6,7:
			_brick(c,p,-6,-18,10,6,CREAM)
			_brick(c,p,-2,-19,2,8,ink)
	if c._farm.minute_of_day>=1080:
		c.draw_circle(p-Vector2(1,15),14,Color("fdf1ab2d"))

static func _flag(c,p:Vector2)->void:
	c._ellipse_shadow(p,13,5)
	_brick(c,p,-3,-4,7,5,SHADOW)
	_brick(c,p,-1,-51,2,47,SEA)
	_brick(c,p,-2,-53,4,4,Color("ffde94"))
	for i in 20:
		var dy:=roundi(1.3*sin(i*.35-c._clock*3))
		_brick(c,p,i+1,-48+dy,1,13,Color("fff7e7"))
		if i>=7 and i<=12:
			_brick(c,p,i+1,-45+dy,1,3,RED)
			_brick(c,p,i+1,-42+dy,1,3,Color("27549c"))
		elif i in [2,3,16,17]:
			_brick(c,p,i+1,-46+dy,1,2,SEA)
			_brick(c,p,i+1,-39+dy,1,2,SEA)

static func _flowers(c,p:Vector2,seed_:int,winter:bool)->void:
	c._ellipse_shadow(p,29,5)
	_brick(c,p,-13,-5,26,6,SHADOW_BROWN)
	_brick(c,p,-13,-5,24,4,Color("b26b40"))
	_brick(c,p,-14,-7,28,3,Color("da9560"))
	if winter:
		_brick(c,p,-13,-9,25,3,Color("f3f5ee"))
		return
	for j in 6:
		var q:=p+Vector2(-11+4*j,-8-(j+seed_)%3*2)
		_brick(c,q,-2,-1,5,6,Color("507333"))
		_brick(c,q,-2,-2,4,4,[CREAM,Color("f46a4b"),Color("ffce54"),Color("f2a3bc")][(j+seed_)%4])

const SHADOW_BROWN:=Color("794b32")

static func details(c,row:Dictionary,winter:bool)->void:
	var p:Vector2=row.foot
	var kind:int=row.kind
	var k:int=row.index
	var style:Array=row.style
	if kind<=7:
		var face:=Vector2(1,0) if kind in [3,6,7] else Vector2(-1,0)
		_emblem(c,p+face*54+Vector2(0,style[3]-10),row.ink,kind)
		if kind==0:
			_flag(c,p-Vector2(117,42))
			_flowers(c,p+Vector2(-102,17),3,winter)
		if kind==1:
			_letters(c,p+Vector2(-89,30))
			_stacks(c,p+Vector2(44,15),2)
		if kind==2:
			_stacks(c,p+Vector2(-86,14),3)
			A.sprite(c,"market_life",3,Rect2(p+Vector2(-95,-47),Vector2(37,29)))
		if kind==3:
			_hydrant(c,p+Vector2(78,8))
			for j in 3:
				var cone:=p+Vector2(42+11*j,14)
				_brick(c,cone,-5,-2,10,3,SHADOW)
				for h in 4:_brick(c,cone,-4+h,-4-2*h,8-2*h,2,CREAM if h==2 else Color("ec6c32"))
		if kind==4:
			_flowers(c,p+Vector2(-79,12),2,winter)
			for j in [-1,1]:
				var stick:=p+Vector2(34*j,21)
				_brick(c,stick,-3,-14,6,14,Color("25495a"))
				_brick(c,stick,-3,-12,6,4,Color("ffcc5b"))
		if kind==5:
			for x in [-116,-86]:_flowers(c,p+Vector2(x,16),0,winter)
			for x in [-20,20]:
				_brick(c,p,x,4,3,18,Color("746954"))
				_brick(c,p,x,3,2,16,Color("d4eeea"))
		if kind==6:_flag(c,p+Vector2(98,-2))
		if kind==7:
			for j in 4:
				var q:=p+Vector2(73+j*7,7)
				_brick(c,q,-2,-18,5,18,[RED,Color("f9cc43"),Color("91bf5f"),Color("539acc")][j])
				_brick(c,q,-1,-20,3,3,Color("debf8a"))
	elif kind==8:
		var side:float=-1 if style[0]<style[1] else 1
		_flowers(c,p+Vector2(64*side,14),k,winter)
	elif kind==9:
		if k==5:_flowers(c,p+Vector2(-52,24),k,winter)
		elif k%2==0:_stacks(c,p+Vector2(48,19),2)
	elif kind==11 and k==0:
		_stacks(c,p+Vector2(70,26),2)
