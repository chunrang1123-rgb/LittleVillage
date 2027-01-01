extends RefCounted
const Tuning=preload("res://scripts/gear_tuning.gd")
const NAMES := ["환도","장창","각궁","쇠망치"]
const STRIKES := ["가로 베기","찌르기","시위 당기기","내려찍기"]
const SKILLS := ["달빛 가르기","용오름","별똥살","땅울림"]
const REACH := [54.0,78.0,120.0,48.0]
const TILES := [1,2,3,1]
const BONUS := [0,1,0,3]
const DELAY := [0.42,0.50,0.52,0.63]
const COLORS:=[Color("#98f7ef"),Color("#ffc467"),Color("#acf299"),Color("#ff9554")]
const STEEL:=Color("#e2f7f1")
const INK:=Color("#2d2228")
const GOLD:=Color("#ffdc83")

# Weapon geometry stays in the same coordinate space as actors, even while panning.
static func _shaft(c,a:Vector2,b:Vector2,color:Color,w:float)->void:
	c.draw_line(a,b,INK,w+1.7)
	c.draw_line(a,b,color,w)

static func _design(c,k:int,p:Vector2,d:Vector2,s:float,drawback:float=0.0,tier:int=0)->void:
	var n:=d.orthogonal()*s
	var v:=d*s
	var metal:Color=Tuning.TONES[tier] if tier else STEEL
	match k:
		0:
			_shaft(c,p-v*6,p+v*4,Color("#9c4539"),3*s)
			_shaft(c,p+v*4-n*4,p+v*4+n*4,GOLD,2*s)
			var tip:=p+v*29+n*3
			var spine:=PackedVector2Array([p+v*5,p+v*17,p+v*24+n,tip])
			c.draw_polyline(spine,INK,4.4*s)
			c.draw_polyline(spine,Color("#9cb5c7"),2.9*s)
			c.draw_polyline(spine,metal,1.25*s)
		1:
			_shaft(c,p-v*17,p+v*30,Color("#b77c4a"),2.5*s)
			var head:=p+v*33
			c.draw_colored_polygon(PackedVector2Array([head-v*5,head-n*3,head+v*10,head+n*3]),INK)
			c.draw_colored_polygon(PackedVector2Array([head-v*4,head-n*2,head+v*8,head+n*2]),metal)
			c.draw_line(head-v*4,head+v*7,Color("#92b8cb"),s)
			for i in [-1,1]: c.draw_line(head-v*5,head-v*14+n*(4*i),Color("#e04735"),2*s)
			c.draw_circle(head-v*5,2.4*s,GOLD)
		2:
			var curve:=PackedVector2Array()
			for i in 17:
				var t:=(i-8)/8.0
				curve.append(p+n*(t*15)+v*(1.0-10.0*t*t+4.5*pow(t,6)-drawback*3.0*t*t))
			c.draw_polyline(curve,INK,4*s)
			c.draw_polyline(curve,Color("#db9252"),2*s)
			c.draw_polyline(PackedVector2Array([curve[0],p-v*(6+10*drawback),curve[-1]]),metal,maxf(0.8,s))
			c.draw_line(p-n*3,p+n*3,GOLD,2*s)
		3:
			var h:=p+v*22
			_shaft(c,p-v*5,h,Color("#a9774f"),3*s)
			for layer in [0,1]:
				var w:int=6-layer
				var a:int=9-layer
				c.draw_colored_polygon(PackedVector2Array([h+n*a+v*w,h-n*a+v*w,h-n*a-v*w,h+n*a-v*w]),INK if layer==0 else Color("#728397"))
			c.draw_line(h+v*4-n*7,h+v*4+n*7,metal,2*s)
			c.draw_circle(h,3*s,GOLD)
	if tier>0:
		var tip:Vector2=p+v*([25,34,0,21][k])
		if k==2:tip-=n*11+v*3
		c.draw_circle(tip,2.7*s,INK)
		c.draw_circle(tip,1.9*s,metal)
		c.draw_circle(tip-.6*n,.9*s,Tuning.LIGHT)
		if tier==3:
			c.draw_line(tip-n*4,tip+n*4,Tuning.LIGHT,1.0)
			c.draw_line(tip-v*4,tip+v*4,Tuning.LIGHT,1.0)
	c.draw_circle(p,2.4*s,Color("#e9b47b"))

static func draw_idle(c,weapon:int,hand:Vector2,facing:Vector2,scale:float=1.0,tier:int=0)->void:
	var side:float=-1 if facing.x<0 else 1
	var d:=Vector2(side,-0.88 if weapon!=2 else -0.22).normalized()
	_design(c,weapon,hand+Vector2(5*side,0)*scale,d,scale,0,tier)

static func draw_attack(c,weapon:int,origin:Vector2,impact:Vector2,phase:float,skill:bool,scale:float=1.0,tier:int=0)->void:
	var u:=clampf(phase,0,1)
	var d:=origin.direction_to(impact)
	if d.is_zero_approx(): d=Vector2.RIGHT
	var n:=d.orthogonal()
	var side:=1.0 if d.x>=0 else -1.0
	var len:=origin.distance_to(impact)
	var col:Color=COLORS[weapon]
	if tier>0:col=col.lerp(Tuning.TONES[tier],.50)
	var beat:=sin(PI*u)
	var p:=origin+d*scale*(6.0+beat*6.0)
	var s:=scale
	var flash:=Color(col,clampf(1.3-u,0,1))
	match weapon:
		0:
			var a:=d.angle()+side*lerpf(-1.28,1.19,smoothstep(0,0.87,u))
			for j in (3 if skill else 1):
				var r:=lerpf(20*s,maxf(19*s,len-5*s),minf(1,u*2.6))+j*s*5
				var start:=a-side*(0.1+1.3*beat)
				# At duel scale compress the distant slash into the combat lane.
				var arc:=PackedVector2Array()
				for i in 25:
					var point:=Vector2.from_angle(lerpf(start,a,i/24.0))*r
					if scale>1.2: point.y*=0.32
					arc.append(origin+point)
				c.draw_polyline(arc,Color(col,beat*0.23),7*s)
				c.draw_polyline(arc,Color(col.lightened(0.34),beat),2*s)
			_design(c,weapon,p,Vector2.from_angle(a),s,0,tier)
		1:
			var thrust:=smoothstep(0.08,0.45,u)*(1.0-smoothstep(0.48,1.0,u))
			p+=d*clampf(len-45*s,6*s,9*s)*thrust
			for i in [-1,1]:
				var st:Vector2=origin+n*i*7*s
				var to:Vector2=origin.lerp(impact,minf(u*2,1))+n*i*3*s
				c.draw_line(st,to,Color(col,beat),1.4*s)
			if skill:
				for j in 2:
					var arc:=PackedVector2Array()
					for i in 18:
						var t:=float(i)/17.0
						arc.append(origin.lerp(impact,t*minf(1,u*3))+n*sin(PI*j+t*11-u*8)*10*beat*s)
					c.draw_polyline(arc,flash,2.3*s)
			_design(c,weapon,p,d,s,0,tier)
		2:
			_design(c,weapon,p,d,s,1.0-smoothstep(0.12,0.38,u),tier)
			for j in ([-1,0,1] if skill else [0]):
				var t:=smoothstep(0.18,0.69,u)
				var q:=p.lerp(impact,t)+n*float(j)*sin(t*PI)*16*s
				var tail:=q-d*19*s
				c.draw_line(tail-d*10*s,q,Color(col,0.48*beat),4*s)
				_shaft(c,tail,q,GOLD,1.3*s)
				c.draw_colored_polygon(PackedVector2Array([q+d*4*s,q-d*3*s+n*3*s,q-d*3*s-n*3*s]),STEEL)
				c.draw_line(tail-n*2*s,tail+n*2*s,col,2*s)
		3:
			var fall:=smoothstep(0.14,0.54,u)
			var a:=d.angle()+side*lerpf(-1.85,0.25,fall)
			_design(c,weapon,p+d*clampf(len-34*s,0,6*s)*fall*beat,Vector2.from_angle(a),s,0,tier)
			if u>0.38:
				for ring in (3 if skill else 1):
					var arc:=PackedVector2Array()
					for i in 29:
						var r:=s*((u-0.38)*54+ring*6)
						arc.append(impact+Vector2.from_angle(i*TAU/28)*Vector2(r,r*0.52))
					c.draw_polyline(arc,Color(col,1.0-u),3*s)
	var t:=clampf((u-(0.52 if weapon==2 else 0.31))*2,0,1)
	if t<=0: return
	if tier>0:
		var glint:Color=Tuning.TONES[tier]
		for i in tier:
			var drift:=Vector2.from_angle(float(i)*TAU/tier+u)*s*(4+15*t)
			var point:=impact+drift
			var span:=s*(4.0-3.0*t)
			c.draw_line(point-Vector2.UP*span,point+Vector2.UP*span,Color(glint,1-t),1.6*s)
			c.draw_line(point-Vector2.LEFT*span,point+Vector2.LEFT*span,Color(Tuning.LIGHT,1-t),s)
	for j in (13 if skill else 7):
		var dir:=Vector2.from_angle(j*2.4)
		var at:=impact+dir*(4+t*(12+posmod(j*11,15)))*s
		if weapon==3: at.y+=s*t*t*11
		c.draw_line(at,at+dir*s*(1.0-t)*(7 if skill else 4),Color(col if j%2 else STEEL,1.0-t),2*s)
