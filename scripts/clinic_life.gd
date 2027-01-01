extends RefCounted
## Tiny clinic portraits and animated poses. The anchors are in room coordinates.
const INK:=Color("392e39")
const WARM:=Color("f8c18b")
const SKIN:=Color("ffdaab")
const IVORY:=Color("fffaf1")
const METAL:=Color("85abb5")
const MINT:=Color("42aa9f")
const HAIR:=[Color("372b39"),Color("643e30"),Color("938488"),Color("2b3443")]

# Match the cutaway effect on the beds when the player walks behind one.
class Cutaway:
	var canvas
	func _init(target)->void:
		canvas=target
	func draw_rect(r:Rect2,col:Color,fill:=true,w:=-1.0)->void:
		canvas.draw_rect(r,Color(col,col.a*.28),fill,w)
	func draw_circle(p:Vector2,r:float,col:Color)->void:
		canvas.draw_circle(p,r,Color(col,col.a*.28))
	func draw_line(a:Vector2,b:Vector2,col:Color,w:float)->void:
		canvas.draw_line(a,b,Color(col,col.a*.28),w)
	func draw_polyline(points:PackedVector2Array,col:Color,w:float)->void:
		canvas.draw_polyline(points,Color(col,col.a*.28),w)
	func draw_set_transform(p:Vector2,angle:=0.0,scale:=Vector2.ONE)->void:
		canvas.draw_set_transform(p,angle,scale)

static func _box(c,x:int,y:int,w:int,h:int,col:Color)->void:
	c.draw_rect(Rect2(x,y,w,h),col)

static func _ink(c,x:int,y:int,w:int,h:int,col:Color)->void:
	_box(c,x,y,w,h,INK)
	_box(c,x+1,y+1,w-2,h-2,col)

static func _disc(c,x:int,y:int,r:float,col:Color)->void:
	c.draw_circle(Vector2(x,y),r+1,INK)
	c.draw_circle(Vector2(x,y),r,col)

static func _line(c,x:int,y:int,u:int,v:int,width:int,col:Color)->void:
	c.draw_line(Vector2(x,y),Vector2(u,v),INK,width+2)
	c.draw_line(Vector2(x,y),Vector2(u,v),col,width)

# Leftward gaze for the medical team. Resting faces are rolled on the pillow.
static func _face(c,x:int,y:int,style:int,closed:bool,masked:bool,look:int=0)->void:
	var hair:Color=HAIR[style]
	if style==1:_disc(c,x+6,y-7,5,hair)
	_disc(c,x,y-2,10,hair)
	_disc(c,x-9,y+2,2,WARM)
	_disc(c,x+9,y+2,2,WARM)
	_disc(c,x,y+1,8.9,WARM)
	c.draw_circle(Vector2(x,y+1),7.8,SKIN)
	_box(c,x-8,y-7,16,3,hair)
	for j in 6:
		var length:=2+posmod(style*3+j*5,4)
		_box(c,x-9+j*3,y-7,3,length,hair)
	for j in 3:_box(c,x-6+3*j,y-9+j%2,3,1,hair.lightened(.25))
	_box(c,x-9,y-6,2,6,hair)
	_box(c,x+7,y-6,2,6,hair)
	for u in [-4,4]:
		var eye:int=x+u+look
		_box(c,eye-1,y-2,3,1,hair)
		if closed:
			_box(c,eye-1,y+1,3,1,INK)
		else:
			_box(c,eye-1,y,2,3,INK)
			_box(c,eye-1,y,1,1,IVORY)
		_box(c,x+u+signi(u)-2,y+4,4,2,Color("ee987d"))
	_box(c,x-2+look,y+6,3,1,Color("a65d50"))
	if masked:
		_box(c,x-8,y+3,16,1,METAL)
		_ink(c,x-6+look,y+3,13,7,Color("a9dedc"))
		_box(c,x-5+look,y+4,11,2,IVORY)
		_box(c,x-4+look,y+7,9,1,IVORY)

static func _rest(c,foot:Vector2,x:int,y:int,w:int,t:float,k:int)->void:
	# The pillow in the clinic bed illustration is left of centre.
	if foot.y<y-4 and foot.y>y-w and absf(foot.x-x)<w*.46:c=Cutaway.new(c)
	var breath:=roundi(sin(t*2.1+k*1.6))
	var tint:Color=[Color("5d9dbd"),Color("dd907d"),Color("8d96c4"),Color("5bb5a7")][k]
	var length:=roundi(w*.35)
	var high:=roundi(w*.62)
	c.draw_set_transform(Vector2(x,y-high),0)
	_disc(c,-6,0,8,Color("7ac9c3"))
	_box(c,-8,-7,17,14,Color("8adbd0"))
	var rise:=-8+breath
	_box(c,-4,rise,length+1,14,INK)
	_box(c,-2,rise-2,13,17,INK)
	_box(c,3,rise+1,length-1,14,INK)
	_box(c,-3,rise+1,length-1,12,tint)
	_box(c,0,rise-1,10,12,tint.lightened(.20))
	_box(c,-1,rise,6,14,IVORY)
	_box(c,-1,rise+9,6,5,Color("c0d9d8"))
	_box(c,6,rise+9,length-5,5,tint.darkened(.16))
	_box(c,6,rise+1,length-10,2,tint.lightened(.49))
	for j in range(10,length-4,8):
		_box(c,j,rise+4,2,2,IVORY)
		_box(c,j+3,rise+10,2,2,tint.lightened(.37))
	_line(c,-11,4,-4,7,4,Color("8adbd0"))
	_disc(c,-2,6,2.7,WARM)
	c.draw_set_transform(Vector2(x-roundi(.20*w),y-high-1),-1.33,Vector2(.86,.86))
	_face(c,0,0,(k+2)%4,true,false)
	c.draw_set_transform(Vector2.ZERO)

static func _wait(c,foot:Vector2,t:float)->void:
	if foot.y<280 and foot.y>199 and absf(foot.x-96)<24:c=Cutaway.new(c)
	var phase:=fposmod(t,5.9)
	var cough:=(phase>=1.6 and phase<1.85) or (phase>=2.0 and phase<2.25)
	var bob:=2 if cough else 0
	c.draw_set_transform(Vector2(95,264),0)
	for j in [-7,1]:
		_ink(c,j,-12,7,13,Color("4a5a7b"))
		_ink(c,j-1,-3,9,5,Color("be7352"))
		_box(c,j,-1,6,1,IVORY)
	_ink(c,-9,-26+bob,19,16-bob,Color("dd7e44"))
	_box(c,-7,-23+bob,14,8,Color("f9b55d"))
	_box(c,0,-23+bob,1,10,Color("954332"))
	_line(c,-9,-22+bob,-9,-15,5,Color("ee9a51"))
	_disc(c,-6,-14,3,WARM)
	_face(c,0,-34+bob,1,cough or phase<.18,true)
	_line(c,10,-22+bob,10,-15,5,Color("e59a4e"))
	var hand_y:=-25 if cough else -14
	_line(c,10,-15,5,hand_y,4,Color("ffc366"))
	_disc(c,4,hand_y,3,WARM)
	if cough:
		for j in 3:_box(c,13+j*2,-24-j*3,3,1,IVORY)
	c.draw_set_transform(Vector2.ZERO)

static func _staff(c,foot:Vector2,x:int,y:int,nurse:bool,t:float)->void:
	if foot.y<y and foot.y>y-44 and absf(foot.x-x)<17:c=Cutaway.new(c)
	var phase:=fposmod(t,4.8)
	var bend:=int(phase>2.4 and phase<3.8)
	var coat:=MINT if nurse else IVORY
	c.draw_set_transform(Vector2(x,y),0)
	_box(c,-12,-3,24,5,Color("39344a40"))
	for j in [-7,1]:
		_ink(c,j,-13,7,12,Color("27405a"))
		_ink(c,j-2,-5,9,5,Color("ceede9"))
	_ink(c,-10,-30,20,19,coat)
	_box(c,-9,-14,18,2,coat.darkened(.19))
	_box(c,-5,-29,6,10,Color("46878e"))
	_box(c,-4,-21,2,8,coat.darkened(.29))
	_box(c,1,-23,6,5,Color("467077"))
	_box(c,2,-22,4,3,IVORY)
	_box(c,2,-24,2,2,Color("dc805e"))
	_line(c,9,-27,10,-16,5,coat)
	_disc(c,9,-15,3,WARM)
	_line(c,-9,-26,-15,-20,5,coat)
	if nurse:
		_ink(c,-18,-25,14,17,Color("7d4d35"))
		_box(c,-16,-23,10,13,IVORY)
		_box(c,-14,-26,6,3,METAL)
		for j in 3:_box(c,-15,-20+j*3,6+int(j==1)*2,1,Color("56909c"))
		_line(c,9,-16,-4,-18+bend*3,4,coat)
		_disc(c,-5,-18+bend*3,2.7,WARM)
		_box(c,-11,-20+bend*3,6,2,INK)
	else:
		# A finger sensor leads to the reader in the doctor's raised hand.
		c.draw_polyline(PackedVector2Array([Vector2(-52,-55),Vector2(-51,-48),Vector2(-47,-43),Vector2(-36,-42),Vector2(-30,-39),Vector2(-27,-32-bend*2)]),INK,1.5)
		_ink(c,-55,-56,7,4,METAL)
		_box(c,-52,-55,2,2,Color("f2685f"))
		_line(c,-15,-20,-23,-26-bend*2,5,coat)
		_disc(c,-24,-27-bend*2,3,WARM)
		c.draw_polyline(PackedVector2Array([Vector2(3,-33),Vector2(3,-27),Vector2(-5,-19),Vector2(-10,-20),Vector2(-11,-27),Vector2(-8,-33)]),INK,2)
		_disc(c,-4,-19,2,METAL)
		var v:=-38-bend*2
		_ink(c,-32,v,12,11,Color("295263"))
		c.draw_polyline(PackedVector2Array([Vector2(-31,v+5),Vector2(-28,v+5),Vector2(-27,v+2),Vector2(-25,v+8),Vector2(-24,v+5),Vector2(-21,v+5)]),Color("8efbbe"),1)
	_face(c,-2-bend,-39+bend,1 if nurse else 3,phase<.17,true,-1)
	if nurse:
		_ink(c,-11-bend,-52+bend,17,8,IVORY)
		_box(c,-4-bend,-51+bend,3,6,MINT)
		_box(c,-6-bend,-49+bend,7,2,MINT)
	else:
		for j in [-11,-2]:
			c.draw_rect(Rect2(j-bend,-41+bend,7,6),INK,false,1)
		_box(c,-5-bend,-39+bend,3,1,INK)
	c.draw_set_transform(Vector2.ZERO)

static func draw(c,upstairs:bool,foot:Vector2)->void:
	var t:=float(c.get_meta("room_time",0.0))
	if upstairs:
		_rest(c,foot,56,276,83,t,2)
		_rest(c,foot,145,276,83,t,3)
		_staff(c,foot,185,269,true,t+1.3)
	else:
		_wait(c,foot,t)
		_rest(c,foot,493,160,90,t,0)
		_rest(c,foot,550,279,111,t,1)
		_staff(c,foot,543,165,false,t)
