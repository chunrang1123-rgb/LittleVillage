extends RefCounted
## A step, a crouch and an actual hoe/planting stroke with a planted foot.
## All points start at the worker's boots. Never change the region transform.
const Ink=preload("res://scripts/minhwa_art.gd")
const EDGE:=Color("#3a2b2c")
const SKIN:=Color("#e3a36b")
const GLOVE:=Color("#f6cd8e")
const SOLE:=Color("#343044")

static func working(f)->bool:
	return f.minute_of_day>=395 and f.minute_of_day<([1090,1140,1050,980][f._season_index()]) and f.weather_name() not in ["Rain","Snow"]

static func _limb(c,a:Vector2,b:Vector2,w:float,col:Color)->void:
	c.draw_line(a,b,EDGE,w+1.5)
	c.draw_line(a,b,col,w)
	c.draw_circle(a,w*.5,col)

static func _cap(c,face:Vector2,d:int,band:Color,bend:float,cloth:bool)->void:
	var rim:=face+Vector2(d*2,-6+roundi(3*bend))
	if cloth:
		c._r(Rect2(rim.x-d*7-4,rim.y-5,7,14),"#47212b")
		c._r(Rect2(rim.x-d*7-3,rim.y-4,5,12),"#b54549")
		c.draw_circle(rim-Vector2(0,2),8,EDGE)
		c.draw_circle(rim-Vector2(0,2),7,band)
		c._r(Rect2(rim.x-6,rim.y-5,11,2),"#ffbf8d")
		c._r(Rect2(rim.x-8+d*3,rim.y,16,3),"#61283a")
		c._r(Rect2(rim.x-8+d*3,rim.y,16,1),"#ffc086")
		for k in 3:c._r(Rect2(rim.x-6+k*4,rim.y-3,1,1),"#ffebbd")
		return
	c._r(Rect2(rim.x-13,rim.y-2,26,5),"#653b29")
	c._r(Rect2(rim.x-9,rim.y-4,18,8),"#9c582d")
	c._r(Rect2(rim.x-12,rim.y-2,24,3),"#efb75b")
	c._r(Rect2(rim.x-7,rim.y-8,14,7),"#733b25")
	c._r(Rect2(rim.x-6,rim.y-8,12,6),"#dc903d")
	c._r(Rect2(rim.x-5,rim.y-9,9,2),"#ffe497")
	c._r(Rect2(rim.x-7,rim.y-4,14,2),"#365350")
	for j in 6:c._r(Rect2(rim.x-10+j*4,rim.y-2,2,2),"#ffde89")

static func farm(c,center:Vector2,wet:bool,s:int,d:int)->void:
	if not working(c._farm):return
	var phase:float=c._clock*(.93 if wet else 1.14)+center.x*.043+center.y*.03
	var beat:=fposmod(phase,4.8)
	var walk:=smoothstep(0,1.2,beat)
	var n:=posmod(floori(phase/4.8),6)
	var sign_x:=d if n<3 else -d
	var at:=center+Vector2(d*(-12+8*(n+walk if n<3 else 6-n-walk)),0).round()
	if c.avatar.distance_squared_to(at)<280:return
	var bend:=smoothstep(1.1,2.42,beat)*(1-smoothstep(3.2,4.34,beat))
	var stroke:=smoothstep(1.95,2.54,beat)*(1-smoothstep(3.35,4.3,beat))
	var step:=sin(walk*TAU)
	var coat:=Color("#35848e") if wet else Color("#ca5444") if d>0 else Color("#5477a3")
	if s==3:coat=Color("#685187")
	var hip:=at+Vector2(-sign_x*bend,-12+4*bend)
	var shoulder:=hip+Vector2(sign_x*(1+9*bend),-11+6*bend)
	var face:=shoulder+Vector2(sign_x*(1+4*bend),-7+2*bend)
	var hand:=at+Vector2(sign_x*(12+5*stroke),-16+15*stroke)
	var tool:=Vector2(sign_x*(9+3*stroke),-15+18*stroke)
	if wet:hand.x-=sign_x*2
	c._ellipse_shadow(at,24,7)
	for side in [-1,1]:
		var knee:=hip+Vector2(sign_x*(2+bend*3)+side*3,6-3*bend)
		var heel:=at+Vector2(side*4+step*side*2,-2-maxf(0,side*step*2))
		_limb(c,hip,knee,5,Color("445275"))
		_limb(c,knee,heel,4,SOLE)
		c._r(Rect2(heel.x-3+sign_x,heel.y,7,3),"#251e29")
		c._r(Rect2(heel.x-2,heel.y-3,4,1),"#eba044")
	_limb(c,hip,shoulder,11,coat)
	_limb(c,hip+Vector2(-sign_x*4,-1),shoulder+Vector2(-sign_x*3,3),4,coat.darkened(.2))
	c._r(Rect2(hip.x-6,hip.y-1,13,2),"#41314a")
	if wet:
		for dx in [-3,0,3]:
			c.draw_line(hand,hand+Vector2(dx,-7),Color("#bddf62"),2)
		c.draw_arc(at+Vector2(sign_x*16,-1),3+stroke*5,0,PI,9,Color("#d7ebe8b8"),1)
		c._r(Rect2(at.x-6,at.y+2,14,1),"#cee5d2")
	else:
		# Both hands follow the handle. Particles appear only on contact.
		var head:=hand+tool
		var grip:=hand-tool*.49
		_limb(c,grip,head,2,Color("#c59450"))
		var edge:=head+Vector2(-5*sign_x,-2)
		_limb(c,edge,head+Vector2(sign_x*2,1),4,Color("#b4c2c5"))
		if beat>2.44 and beat<2.96:
			var age:=(beat-2.44)/.52
			for j in 5:
				var speck:=head+Vector2((j-2)*5*age,-sin(age*PI)*(j+3))
				c._r(Rect2(speck.x,speck.y,2,2),"#9b5631" if s<3 else "#f8fafa")
	for side in [-1,1]:
		var palm:Vector2=hand+tool*(.26*side) if not wet else hand+Vector2(-sign_x*7,-4) if side<0 else hand
		var elbow:=shoulder.lerp(palm,.52)+Vector2(-sign_x*(3+side),3+side)
		_limb(c,shoulder,elbow,5,coat.lightened(.08))
		_limb(c,elbow,palm,3,SKIN)
		c.draw_circle(palm,2.4,GLOVE)
	c.draw_circle(face,7.5,EDGE)
	c.draw_circle(face+Vector2(sign_x*1,1),6,SKIN)
	c._r(Rect2(face.x+sign_x*3-1,face.y,2,2),"#3b2326")
	c._r(Rect2(face.x+sign_x-1,face.y+2,2,2),"#e67757")
	c._r(Rect2(face.x+sign_x*3-1,face.y+4,3,1),"#99422e")
	_cap(c,face,sign_x,coat,bend,d<0 and not wet)
	if wet:
		c._box(Rect2(center.x-33,center.y-6,12,9),"#825633","#563427")
		for i in 4:Ink.sprite(c,"crops",14,Rect2(center.x-35+i*3,center.y-13,8,8))
