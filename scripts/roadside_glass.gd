extends RefCounted
## Frontages for the selected open-air field and successive protected crops.
const Ink=preload("res://scripts/minhwa_art.gd")
const FRAME:=Color("#426064")
const EDGE:=Color("#29494e")
const LIGHT:=Color("#ddeee3")

static func _beam(c,a:Vector2,b:Vector2,tone:=LIGHT)->void:
	c.draw_line(a,b,EDGE,3)
	c.draw_line(a,b,tone,1.55)

static func _pane(c,a:Vector2,b:Vector2,d:Vector2,e:Vector2,tone:Color)->void:
	c.draw_colored_polygon(PackedVector2Array([a,b,d,e]),tone)

static func _raised(c,r:Rect2,crop:int,snow:bool)->void:
	c._ellipse_shadow(Vector2(r.get_center().x,r.end.y),r.size.x+19,15)
	c._box(r,"#946043" if not snow else "#bfd1ce","#523b32")
	var n:=maxi(1,int(r.size.y/18))
	for i in n:
		var y:=r.position.y+8+(i+.48)*r.size.y/n
		var row:=Rect2(r.position.x+4,y-8,r.size.x-8,7)
		c._r(row,"#644231" if not snow else "#e9f8fa")
		c._r(Rect2(row.position,Vector2(row.size.x,2)),"#323b3a")
		if crop<0:continue
		for x in range(int(r.position.x)+9,int(r.end.x)-5,14):
			Ink.sprite(c,"crops",crop,Rect2(x-8,y-19,16,17),Color.WHITE,true,x%3==0)

static func _arch(start:Vector2,rise:float,u:float)->Vector2:
	return start+Vector2(0, -rise*sqrt(maxf(0,1-pow(1-2*u,2))))+Vector2(rise*2.25*u,0)

static func vinyl(c,r:Rect2,crop:int,s:int)->void:
	# Long houses run perpendicular to the headland, with narrow gutter gaps.
	# The viewer sees the entrance, a translucent roof and the repeating ribs.
	var count:=maxi(1,int(r.size.x/70))
	var width:=floorf(r.size.x/count)
	c.draw_rect(r,Color("dbe1de") if s==3 else Color("97865a"))
	for k in count:
		_bay(c,Rect2(r.position+Vector2(k*width+4,0),Vector2(width-8,r.size.y)),crop,s)
	hose(c,r.position+Vector2(1,r.size.y+4),false)

static func _bay(c,r:Rect2,crop:int,s:int)->void:
	var h:=minf(r.size.y*.40,r.size.x/2.25)
	var front:=Vector2(r.get_center().x-h*1.125,r.end.y-7)
	var depth:=Vector2(0,9+h-r.size.y)
	var hoops:=maxi(4,roundi(-depth.y/7))
	var snow:bool=s==3 and c._farm.weather_name()=="Snow"
	var edge:=Vector2(h*2.25,0)
	c._ellipse_shadow(front+edge*.5+Vector2(0,7),edge.x+6,7)
	_pane(c,front,front+depth,front+depth+edge,front+edge,Color("#72513d"))
	for j in 4:
		var start:=front+edge*(.14+j*.22)
		c.draw_line(start,start+depth,Color("#41322d"),8)
		if crop>=0:
			for i in 3:
				var sprout:=start+depth*(i/3.0)
				Ink.sprite(c,"crops",crop,Rect2(sprout-Vector2(6,11),Vector2(13,14)))
	var face:=PackedVector2Array()
	for j in 17:face.append(_arch(front,h,j/16.0))
	for j in range(1,17):
		var a:=face[j-1]
		var b:=face[j]
		var cover:=Color("#dbf1ed").lerp(Color("#75a5aa"),absf(j-7.0)/9.0)
		if snow and j<13:cover=Color("#f0f7f6")
		_pane(c,a,b,b+depth,a+depth,Color(cover,.93))
	for k in range(hoops,-1,-1):
		var shift:=depth*float(k)/hoops
		c.draw_polyline(Transform2D(0.0,shift)*face,Color("#47797bab"),2.4)
		c.draw_polyline(Transform2D(0.0,shift)*face,Color("#f3fff6df"),1.0)
	for j in [0,4,8,12,16]:
		c.draw_line(face[j],face[j]+depth,Color("#386165") if j%16==0 else Color("#f4fdf0b0"),1.4)
	var end:=face[-1]
	c.draw_colored_polygon(face,Color("#addbd6c9"))
	c.draw_polyline(face,EDGE,3)
	c.draw_polyline(face,LIGHT,1.3)
	c._r(Rect2(front.x,front.y,end.x-front.x,7),"#344953")
	var door:=front+Vector2(roundf(h*1.13),6)
	c._box(Rect2(door.x-12,door.y-h,23,h),"#27484b","#e4f2eb")
	c._r(Rect2(door.x-11,door.y-4,21,4),"#9b8064")
	c._box(Rect2(door.x+3,door.y-h,12,h),"#a9cfca","#456562")
	c._r(Rect2(door.x+4,door.y-h+3,9,3),"#e6e5d9")
	c._r(Rect2(door.x+4,door.y-12,2,3),"#6f674c")
	for j in [-1,1]:
		_beam(c,door+Vector2(j*20,-h*.81),door+Vector2(j*20,-2))
	if crop>=0:Ink.sprite(c,"crops",crop,Rect2(door.x-13,door.y-20,16,18))

static func hose(c,p:Vector2,powered:bool)->void:
	for i in 3:
		c.draw_arc(p+Vector2(i*2,0),6,0,TAU,16,Color("#224b4c"),3.4)
		c.draw_arc(p+Vector2(i*2,0),6,0,TAU,16,Color("#56ae89"),1.6)
	c._r(Rect2(p.x-1,p.y-18,3,18),"#725741")
	c._r(Rect2(p.x-4,p.y-17,9,3),"#e5b658")
	c._r(Rect2(p.x-3,p.y-20,7,2),"#ce5141" if not powered else "#44ea9a")

static func _fan(c,p:Vector2,powered:bool)->void:
	c.draw_circle(p,7,EDGE)
	c.draw_circle(p,6,Color("#a7b8ab"))
	for j in 4:
		var a:float=j*PI/2.0+(c._clock*2.0 if powered else PI/4.0)
		c.draw_line(p,p+Vector2.from_angle(a)*5,Color("#456368"),2)
	c.draw_circle(p,1.6,LIGHT)

static func _control(c,p:Vector2,auto:bool)->void:
	c._box(Rect2(p.x-8,p.y-21,16,21),"#b2ced4","#3e5156")
	c._box(Rect2(p.x-6,p.y-19,12,10),"#123746","#769398")
	if auto:
		for j in 5:
			var high:=3.0+roundf(2.0*sin(c._clock*2.0+j*1.2))
			c._r(Rect2(p.x-5+j*2,p.y-11-high,1,high),"#95feaf")
	c.draw_circle(p+Vector2(-3,-5),1.5,Color("#65ff7f") if auto else Color("#eab447"))
	c.draw_circle(p+Vector2(3,-5),1.5,Color("#e37d50"))

static func _drone(c,p:Vector2)->void:
	var at:=p+Vector2(45*sin(c._clock*.8),3*sin(c._clock*2.0))
	c._ellipse_shadow(at+Vector2(0,40),19,5)
	c._r(Rect2(at.x-10,at.y-1,21,2),"#32424c")
	c._box(Rect2(at.x-6,at.y-4,12,8),"#dee7e3","#264453")
	for side in [-1,1]:
		var dx:float=at.x+side*10
		var span:=4+2*sin(c._clock*26)
		c._r(Rect2(dx-2,at.y-4,4,6),"#33536c")
		c._r(Rect2(dx-span,at.y-5,2*span,1),"#b6dbdd")
		c._r(Rect2(dx-1,at.y,2,2),"#fd6c46" if side<0 else "#a8fd6b")
	c.draw_circle(at,2.6,EDGE)
	c.draw_circle(at,1.5,Color("#65eff3"))
	if fmod(c._clock,7.0)>4:
		for j in 8:
			var dy:=fposmod(j*5+c._clock*22,32.0)
			c._r(Rect2(at.x+sin(j*3.7)*dy*.32,at.y+5+dy,1,2),"#9ee8eec1")

static func glass(c,r:Rect2,crop:int,tier:int)->void:
	var warm:=tier>=4
	var smart:=tier>=5
	var night:bool=c._farm.minute_of_day<440 or c._farm.minute_of_day>=1060
	var wall:=Color("#6abeccb0") if not night or not warm else Color("#ffc070ad")
	var roof:=Color("#abdfdfbd") if not smart else Color("#7ac2d5b6")
	var bays:=3 if tier>=6 else 2
	var w:=r.size.x/bays
	var high:=27.0 if tier==3 else 32.0
	var shift:=Vector2(15,-25)
	var peak:=16.0
	var x0:=r.position.x
	var y:=r.end.y-4
	_raised(c,Rect2(x0,r.position.y+14,r.size.x,r.size.y-16),crop,false)
	for j in range(bays-1,-1,-1):
		var a:=Vector2(x0+w*j,y-high)
		var b:=a+Vector2(w*.5,-peak)
		var d:=a+Vector2(w,0)
		var left:=a+Vector2(0,high)
		var right:=d+Vector2(0,high)
		_pane(c,a,d,right,left,wall)
		c.draw_colored_polygon(PackedVector2Array([a,b,d]),wall)
		_pane(c,a,b,b+shift,a+shift,roof.lightened(.18))
		_pane(c,b,d,d+shift,b+shift,roof)
		_pane(c,d,d+shift,right+shift,right,Color("#4d8e9eac"))
		var count:=4 if bays==2 else 3
		for k in count+1:
			var u:=float(k)/count
			var p:=a.lerp(d,u)
			_beam(c,p,p+Vector2(0,high))
			if k>0:_beam(c,p+Vector2(0,high*.51),p+Vector2(-w/count,high*.51))
		for k in 4:
			var delta:=shift*k/3.0
			_beam(c,a+delta,b+delta)
			_beam(c,b+delta,d+delta)
		for p in [a,b,d,right]:_beam(c,p,p+shift)
		_beam(c,a,d)
		_beam(c,left,right)
		_beam(c,right+shift,d+shift)
		if smart:
			for k in 3:
				var u:=b.lerp(d,.15+k*.26)
				var v:=b.lerp(d,.38+k*.26)
				_pane(c,u+shift*.11,v+shift*.11,v+shift*.88,u+shift*.88,Color("#2a587df0"))
				c.draw_line(u+shift*.5,v+shift*.5,Color("#80b6d5"),.9)
		if night and warm:
			c.draw_line(a+Vector2(3,3),d-Vector2(3,-3),Color("#ffeb89"),3)
		if j==0:
			var center:=left.lerp(right,.48)
			c._box(Rect2(center.x-11,y-24,22,25),"#367482","#d0e4dc")
			c._r(Rect2(center.x-8,y-22,16,13),"#ffcd81" if night and warm else "#a1d1d3")
			c._r(Rect2(center.x-1,y-23,2,24),"#46585d")
			_steps(c,center)
		else:_fan(c,b+Vector2(0,10),warm)
	if warm:
		c._box(Rect2(x0-3,y-25,13,24),"#a4acaa","#404449")
		c._r(Rect2(x0-1,y-19,9,4),"#c35431")
		c._r(Rect2(x0-2,y-34,4,11),"#49555a")
		for i in 4:
			var lift:=fposmod(c._clock*7+i*5,20)
			c.draw_circle(Vector2(x0+sin(i+lift*.18)*3,y-35-lift),1+lift*.2,Color(1,1,1,clampf(.38-lift*.016,0,1)))
	if smart:
		_control(c,Vector2(r.end.x-12,y+4),c._farm.enterprise.auto)
		if tier>=6:_drone(c,Vector2(r.get_center().x+12,y-53))
	else:hose(c,Vector2(r.end.x-8,y),false)

static func _steps(c,p:Vector2)->void:
	c._r(Rect2(p.x-13,p.y+1,26,5),"#7a7973")
	c._r(Rect2(p.x-13,p.y+1,26,2),"#ebe6d5")

static func nameplate(c,r:Rect2,e)->void:
	# Small physical sign by the gate. The interaction prompt handles the key.
	var x:=r.position.x-22
	var y:=r.end.y+5
	c._r(Rect2(x+22,y-21,5,21),"#573b2e")
	c._r(Rect2(x+23,y-21,2,21),"#c19057")
	c._box(Rect2(x,y-26,49,16),"#294c43","#e6ca92")
	c._t("분양" if e.tier==0 else "내 농장",Vector2(x,y-14),49,10,Color("#fff3cf"),HORIZONTAL_ALIGNMENT_CENTER)
