extends RefCounted
## Three local games sharing one wintry riverside. Time and input are supplied
## by the host; drawing never changes a run. World distance is in metres.
const LIMIT := 12.0
const GOAL := 60.0
const RING := Vector2(292,196)
const RADIUS := Vector2(102,81)
const HIT_ARC := .65
const GATES := 8
const INK := Color("24394f")
const CREAM := Color("fff6dd")
const GOLD := Color("ffd665")
const RED := Color("cf493e")
const MINT := Color("3eafae")
const SHADE := Color("517ba3")
const SNOW := Color("f5fbff")
const WOOD := Color("874a39")
const FACE := Color("f7be88")

var kind:=0
var elapsed:=0.0
var done:=false
var score:=0
var held:={}
var flash:=0.0
var positive:=false
var speed:=0.0
var distance:=0.0
var pole:=0
var last_action:=-1.0
var angle:=0.0
var spin:=0.0
var hits:=0
var combo:=0
var gates:=0
var skater:=Vector2.ZERO
var aim:=-1.0
var trail:=PackedVector2Array()
var path:=PackedVector2Array()

func start(i:int)->void:
	kind=clampi(i,0,2)
	elapsed=0
	done=false
	score=0
	held.clear()
	flash=0
	positive=false
	speed=0
	distance=0
	pole=0
	last_action=-1
	angle=-PI
	spin=3.5
	hits=0
	combo=0
	gates=0
	skater=point(0)
	aim=-1
	trail=PackedVector2Array([skater])
	path.clear()
	if kind==2:
		for j in 145:path.append(point(j/144.0))

func hint()->String:
	return ["← → 번갈아 눌러 얼음을 밀어요  ·  좌우 화면 클릭","금빛 점이 오른쪽 부채꼴에 들 때 Space 또는 클릭","↑ ↓ 길게 눌러 눈꽃을 이어요  ·  갈 곳을 클릭해도 돼요"][kind]

func _push(side:int)->void:
	if elapsed-last_action<.19:return
	if side==pole:
		flash=.2
		positive=false
		return
	pole=side
	last_action=elapsed
	speed=minf(7.5,speed+2.45)
	positive=true
	flash=.32

func _whip()->void:
	if elapsed-last_action<.55:return
	last_action=elapsed
	positive=absf(angle)<=HIT_ARC
	flash=.36
	if positive:
		hits+=1
		combo+=1
		score=mini(100,score+min(18,13+combo))
		spin=minf(5.5,spin+.83)
	else:
		combo=0
		spin=maxf(2.9,spin-.48)

func key(k:int,down:bool)->void:
	if done:return
	if not down:
		held.erase(k)
		return
	if held.has(k):return
	held[k]=true
	match kind:
		0:
			if k in [KEY_LEFT,KEY_A]:_push(-1)
			elif k in [KEY_RIGHT,KEY_D]:_push(1)
		1:
			if k==KEY_SPACE:_whip()
		2:
			if k in [KEY_UP,KEY_DOWN,KEY_W,KEY_S]:aim=-1

func pointer(p:Vector2,down:bool)->void:
	if done or not down or p.x<0 or p.x>=640 or p.y<32 or p.y>=312:return
	match kind:
		0:_push(-1 if p.x<320 else 1)
		1:_whip()
		2:aim=clampf(p.y,147,278)

static func point(t:float)->Vector2:
	return Vector2(38+560*t,214-52*sin(t*TAU*2))

static func gate(i:int)->Vector2:
	return point((i+.7)/GATES)

func _skate(dt:float)->void:
	var destination:=point(elapsed/LIMIT)
	var direction:=int(held.has(KEY_DOWN) or held.has(KEY_S))-int(held.has(KEY_UP) or held.has(KEY_W))
	skater.x=destination.x
	if aim>=0:skater.y=move_toward(skater.y,aim,93*dt)
	else:skater.y=clampf(skater.y+direction*93*dt,147,278)
	if skater.distance_to(trail[-1])>=1.4:trail.append(skater)
	if gates<GATES and skater.x>=gate(gates).x:
		var gap:=absf(skater.y-gate(gates).y)
		positive=gap<=18
		flash=.54
		gates+=1
		if positive:
			hits+=1
			combo+=1
			score=mini(100,score+min(13,9+combo)+(1 if gap<=8 else 0))
		else:combo=0

func tick(dt:float)->void:
	if done or dt<=0 or not is_finite(dt):return
	# Bound the integration step so a late frame cannot skip a flower.
	var left:=minf(dt,LIMIT-elapsed)
	while left>.0000001:
		var t:=minf(left,1.0/60)
		left-=t
		elapsed+=t
		flash=maxf(0,flash-t)
		match kind:
			0:
				var prior:=speed
				speed*=exp(-.89*t)
				distance+=(prior-speed)/.89
				score=clampi(floori(100*distance/GOAL),0,100)
			1:
				angle=wrapf(angle+spin*t,-PI,PI)
				spin=maxf(2.9,spin-.32*t)
			2:_skate(t)
	if elapsed>=LIMIT-.00001:
		elapsed=LIMIT
		done=true
		held.clear()

# A row-at-a-time ellipse keeps the toy and the tiny skates crisp at 2×.
func _oval(c,x:float,y:float,w:float,h:float,col:Color)->void:
	var half:=ceili(h)
	for z in range(-half,half+1,2):
		var r:=roundi(w*sqrt(maxf(0,1-pow(z/float(half+1),2))))
		c.b(x-r,y+z,r*2,2,col)

func _line(c,a:Vector2,b:Vector2,col:Color,w:=2.0)->void:
	c.draw_line(a.round(),b.round(),col,w,false)

func _flake(c,p:Vector2,r:float,col:Color)->void:
	for j in 6:
		var u:=Vector2.from_angle(PI*j/3+PI*.5)
		_line(c,p,p+u*r,col,2)
		if r>=8:
			for d in [-1,1]:
				_line(c,p+u*r*.46,p+u*r*.46+u.rotated(d*.85)*r*.4,col,2)

func _pine(c,x:int,y:int,h:int)->void:
	c.b(x-2,y-h,4,h,Color("66434a"))
	for j in range(2,-1,-1):
		for k in 5:
			var r:=(1.0+j*.17)*(k+1)*h/24.0
			var z:=y-h+h*(.205*j+k*.082)
			c.b(x-r,z,2*r,h*.09,Color("345565") if k==4 else Color("396976"))
			if k<3:c.b(x-r,z,2*r,h*.085,Color("dae8fa"))
			c.b(x-r,z,r*.8,2,SNOW)

func _hut(c,x:int,y:int)->void:
	c.b(x-27,y-19,54,20,WOOD)
	for j in 4:
		c.b(x-24+j*13,y-16,10,14,Color("ffc06d"))
		c.b(x-20+j*13,y-16,2,14,Color("b65a43"))
		c.b(x-24+j*13,y-11,10,2,Color("bc7354"))
	c.b(x-28,y-3,56,4,Color("976556"))
	c.b(x+11,y-34,7,16,Color("986069"))
	for k in 8:
		var t:=fposmod(k*.12+elapsed*.38,1.0)
		_oval(c,x+15+t*16,y-34-t*18,3+t*4,2+t,Color(SNOW,(1-t)*.55))
	for j in 6:
		var w:=20+j*3
		c.b(x-w,y-32+j*2,w*2,3,SNOW if j<4 else Color("5f6c89"))
	for j in 17:
		var off:=-int(pow((j-8)/8.0,6)*6)
		c.b(x-34+4*j,y-23+off,5,5,INK)
		c.b(x-34+4*j,y-25+off,4,3,SNOW)

func _lamps(c)->void:
	var last:=Vector2(0,46)
	for i in 41:
		var p:=Vector2(i*16,44+20*absf(sin(i*PI/20)))
		_line(c,last,p,INK,1)
		last=p
		if i%2==1:
			_line(c,p,p+Vector2(0,5),INK,1)
			var glow:=Color("ed5a35") if i%4==1 else Color("e99836")
			_oval(c,p.x,p.y+8,9,9,Color(glow,.22))
			_oval(c,p.x,p.y+8,5,6,glow)
			c.b(p.x-2,p.y+4,3,8,CREAM)
			c.b(p.x-3,p.y+14,6,2,INK)

func _scene(c)->void:
	var top:Color=[Color("8bc0e1"),Color("e69c9d"),Color("20385e")][kind]
	var sky:Color=[Color("ffdeb4"),Color("ffdc8e"),Color("52749c")][kind]
	for i in 9:
		c.b(0,32+i*10,640,10,top.lerp(sky,i/8.0))
	if kind==2:
		for i in 14:
			c.b(130+i*26,34+(23*i)%36,2,2,Color(CREAM,.65+sin(elapsed*3+i)*.34))
		_oval(c,366,54,14,14,CREAM)
		_oval(c,361,50,13,13,top.lerp(sky,.18))
	else:_oval(c,448 if kind==0 else 235,70,21,20,Color("fff0be"))
	var scroll:=distance if kind==0 else 0.0
	for layer in 2:
		for i in 160:
			var x:=i*4+scroll*(1+layer)
			var y:=roundi(78+layer*13+8*sin(x*.037)+10*cos(x*.018+layer*1.8)+3*cos(x*.113))
			c.b(4*i,y,4,130-y,Color("8babc8") if layer==0 else Color("6089a2"))
			c.b(4*i,y,4,3,Color("d4e6ef") if layer==0 else Color("b2cadb"))
	for i in 25:
		var x:=roundi(fposmod(i*28+52-scroll*2.7+kind*51,700)-30)
		_pine(c,x,111+i%5,17+i*37%22)
	if kind==1:
		c.b(0,67,640,43,Color("ed858653"))
		for i in 2:
			_hut(c,70+i*500,111)
			_pine(c,137+i*373,113,55)
	else:
		if kind==2:c.b(0,65,640,49,Color("182d60a5"))
		for i in 3:
			_hut(c,roundi(fposmod(170+i*246-scroll*2.7+kind*38,738)-49),111)
	c.b(0,110,640,18,SNOW)
	if kind==2:_lamps(c)
	if kind==0:
		for i in 9:
			var x:=fposmod(i*73+3*sin(i)-scroll*4,657)-8
			var y:=104+sin(6*elapsed+i)*2
			var coat:Color=[RED,MINT,INK,GOLD][i%4]
			c.b(x-4,y+1,8,11,coat)
			c.b(x-3,y-4,6,6,FACE)
			c.b(x-4,y-6,8,4,coat.darkened(.32))
			for d in [-1,1]:
				var glove:=Vector2(x+7*d,y+4*sin(elapsed*7+i))
				_line(c,Vector2(x,y+4),glove,coat,3)
				c.b(glove.x-1,glove.y-1,3,3,INK)
	c.b(0,121,640,6,Color("afcce0"))
	for i in 19:
		c.b(0,126+i*10,640,10,Color("99cedd").lerp(Color("c8e7ee"),.45+.39*sin(i*.56)))
	if kind==2:
		c.b(0,126,640,184,Color("3049878c"))
		for i in range(1,40,2):
			var y:=139+sin(elapsed*3+i)*3
			for j in 4:c.b(i*16-7+j*2,y+j*7,19-j*4,3,Color(GOLD,.24-j*.05))
	elif kind==1:c.b(0,126,640,184,Color("ffd3a851"))
	for i in 46:
		var x:=fposmod(i*71-scroll*21,704)-37
		var y:=128+(i*47)%168
		c.b(x,y,9+(i*9)%41,2,Color("ffffff60") if i%2 else Color("588daa32"))
		if i%5==0:
			c.b(x+7,y-3,5,1,SNOW)
			c.b(x+9,y-6,1,7,SNOW)
	for j in 2:
		var y:=118 if j==0 else 303
		var runner:=scroll*(4 if j==0 else 28)
		for i in 22:
			var x:=fposmod(i*33-runner,726)-43
			c.b(x,y-11,4,17,Color("8a5c50"))
			c.b(x-1,y-13,6,4,SNOW)
			c.b(x,y-6,33,3,Color("ab745c"))
			c.b(x,y-7,33,1,CREAM)
			if i%3==1:
				c.b(x+1,y-29,2,21,INK)
				for k in 4:c.b(x+2+k*3,y-28+k,3,9-2*k,[RED,GOLD,MINT][i%4%3])
	c.b(0,307,640,5,SNOW)
	for i in 48:
		var a:=fposmod(i*37+elapsed*(13+i%9)-scroll*5,640)
		var b:=34+fposmod(i*19+elapsed*(17+i%13),267)
		c.b(a,b,2+i%2,2+i%2,Color(SNOW,.84))

func _face(c,p:Vector2,hat:Color,look:=1)->void:
	_oval(c,p.x,p.y,14,14,INK)
	_oval(c,p.x+2*look,p.y+1,12,11,FACE)
	c.b(p.x+4*look-1,p.y-2,3,4,INK)
	c.b(p.x+10*look-1,p.y-2,2,3,INK)
	c.b(p.x+look-1,p.y+4,5,2,Color("e9806c"))
	c.b(p.x+6*look-1,p.y+5,3,1,WOOD)
	c.b(p.x-6-6*look,p.y-7,9,13,Color("573332"))
	_oval(c,p.x-2*look,p.y-10,15,10,hat.darkened(.26))
	c.b(p.x-16,p.y-10,32,6,hat)
	c.b(p.x-15,p.y-9,28,2,hat.lightened(.25))
	_oval(c,p.x-7*look,p.y-22,6,5,CREAM)

func _scarf(c,p:Vector2,col:Color)->void:
	var last:=p
	for i in 10:
		var end:=p+Vector2(-i*5,sin(i*.65+elapsed*9)*3-.45*i)
		_line(c,last,end,col,6)
		last=end
	c.b(p.x-13,p.y-2,25,6,col.lightened(.2))

func _sled(c)->void:
	var x:=114+distance/GOAL*360
	for j in 7:
		var mark:=114+(j*10-distance)*21+distance/GOAL*360
		if mark>28 and mark<618:
			_line(c,Vector2(mark+9,157),Vector2(mark-9,267),Color(SNOW,.6),3)
			c.txt(str(j*10)+" m",mark-20,282,42,11,INK,true)
	var feet:=Vector2(x,237)
	var wave:=sin(minf(.39,elapsed-last_action)/.39*PI)
	var body:=feet+Vector2(-9+8*wave,-24+3*wave)
	_oval(c,x,240,54,7,Color("588fa65a"))
	for side in [-1,1]:
		var forward:float=side*pole*wave
		var hand:=body+Vector2(19-forward*18,-6+side*5)
		var pick:=Vector2(hand.x-forward*32+8,233+side*7-10*(1-maxf(0,forward)))
		_line(c,hand,pick,WOOD,4)
		_line(c,pick,pick+Vector2(-1,4),INK,3)
		if side<0:
			for j in 2:
				var y:=227+6*j
				c.b(x-40,y,81,5,WOOD)
				c.b(x-40,y,81,2,Color("f3a461"))
				c.b(x-37,y+5,74,2,INK)
				_line(c,Vector2(x+40,y+3),Vector2(x+45,y-3),WOOD,4)
			_line(c,body+Vector2(0,9),body+Vector2(20,2),INK,13)
			_line(c,body+Vector2(20,2),feet+Vector2(28,-16),INK,11)
			c.b(x+25,218,17,8,Color("683e35"))
			_oval(c,body.x,body.y-4,16,17,Color("264761"))
			_oval(c,body.x,body.y-6,14,15,Color("358398"))
			_face(c,body+Vector2(4,-32),RED)
			_scarf(c,body+Vector2(2,-18),Color("e84c38"))
		_line(c,body+Vector2(-6,-10),hand,Color("1b606f"),9)
		_oval(c,hand.x,hand.y,5,5,Color("f9bd42"))
	for j in 15:
		var t:=fposmod(elapsed*2+j*.23,1)
		if speed>1:
			c.b(x-31-t*speed*13,238-sin(t*PI)*speed*(1+j%3),4,2,Color(SNOW,1-t))
	for direction in [-1,1]:
		var sx:=49 if direction<0 else 591
		var expected:bool=direction!=pole
		_oval(c,sx,218,25,25,INK if expected else Color("739bb5"))
		_oval(c,sx,217,22,22,GOLD if expected else Color("d8ecfb"))
		_line(c,Vector2(sx-11,217),Vector2(sx+11,217),INK,4)
		for d in [-1,1]:_line(c,Vector2(sx+direction*11,217),Vector2(sx+direction,217+d*10),INK,4)
	c.txt("%.1f m  /  60 m"%distance,13,56,145,14,CREAM,true)

func _rim(a:float)->Vector2:return RING+RADIUS*Vector2.from_angle(a)

func _top(c)->void:
	_oval(c,RING.x,265,73,10,Color("477e9e55"))
	var wobble:=Vector2(4*sin(angle),2*cos(angle))
	var at:=RING+wobble
	var rope:=maxf(0,1-(elapsed-last_action)/.38)
	var handle:=Vector2(484-43*rope,246-74*rope)
	_line(c,handle,handle+Vector2(68,35),INK,11)
	_line(c,handle,handle+Vector2(68,35),Color("c48248"),7)
	for k in 3:
		var prev:=handle
		for i in 24:
			var f:=i/23.0
			var q:=handle+Vector2((-67-122*rope)*f,(-64+7*k)*sin(f*PI)+(46*rope-29)*f)
			_line(c,prev,q,Color("794c3f"),2)
			prev=q
	for j in 60:
		var u:=TAU*j/60
		_line(c,_rim(u),_rim(u+.075),Color("5a8c9d"),2)
	for j in 24:
		var u:=-HIT_ARC+2*HIT_ARC*j/24
		_line(c,_rim(u),_rim(u+2*HIT_ARC/24),Color("b75f3e"),16)
		_line(c,_rim(u),_rim(u+2*HIT_ARC/24),GOLD,10)
	_oval(c,at.x,at.y+62,5,6,INK)
	for i in 29:
		var r:=54-maxi(0,i-9)*2.58
		var y:=at.y+5+i*2
		c.b(at.x-r,y,r*2,3,Color("603c35"))
		c.b(at.x-r+2,y,r*2-9,2,Color("ad623c"))
		c.b(at.x-r+6,y,r*1.1,2,Color("da8950"))
		if i in [3,4,5,9,10,16,17,21]:
			c.b(at.x-r+2,y,maxf(1,2*r-4),2,RED if i<7 else INK)
			c.b(at.x-r+4,y,r*.5,1,GOLD)
	_oval(c,at.x,at.y,55,18,INK)
	_oval(c,at.x,at.y-2,53,16,Color("efbc70"))
	_oval(c,at.x,at.y-3,42,14,Color("934d3b"))
	for j in 26:
		var u:=TAU*j/26+angle*2
		var offset:=Vector2.from_angle(u)
		_line(c,at+Vector2(43,14)*offset-Vector2(0,3),at+Vector2(51,16)*offset-Vector2(0,3),GOLD if j%2 else RED,3)
	for j in 48:
		var u:=angle*2+TAU*j/48
		_line(c,at-Vector2(0,3),at+Vector2(37,12)*Vector2.from_angle(u)-Vector2(0,3),RED if j<24 else Color("2d6499"),5)
	for d in [-1,1]:
		var mid:Vector2=at+Vector2(18,6)*Vector2.from_angle(angle*2)*d
		_oval(c,mid.x,mid.y-3,19,6,RED if d==1 else Color("2d6499"))
	var cursor:=_rim(angle)
	for j in 8:
		var p:=_rim(angle-j*.047)
		_oval(c,p.x,p.y,7-j*.7,7-j*.7,Color(CREAM,.72))
	_oval(c,cursor.x,cursor.y,9,9,INK)
	_oval(c,cursor.x,cursor.y,6,6,GOLD)
	_oval(c,cursor.x-1,cursor.y-1,3,3,CREAM)
	if flash>0:
		var r:=1-flash/.36
		for j in 12:
			var u:=Vector2.from_angle(j*TAU/12)
			var p:=_rim(0)
			_line(c,p+u*(12+18*r),p+u*(19+24*r),GOLD if positive else RED,3)
	c.txt("팽이채  %d회   ·   연속 %d"%[hits,combo],10,56,154,13,CREAM,true)
	c.b(49,185,106,32,INK)
	c.txt("잘 돌았어요!" if flash>0 and positive else "조금 더 천천히" if flash>0 else "Space   채치기",49,206,106,13,GOLD if absf(angle)<HIT_ARC else CREAM,true)

func _figure(c)->void:
	c.draw_polyline(path,Color("92b9cc"),5)
	for i in range(0,path.size()-1,2):_line(c,path[i],path[i+1],SNOW,2)
	if trail.size()>1:
		c.draw_polyline(trail,Color("417fa7"),3)
		c.draw_polyline(trail,SNOW,1)
	for j in GATES:
		var p:=gate(j)
		if j<gates:continue
		var now:=j==gates
		_oval(c,p.x,p.y,15,15,INK if now else Color("4e849d"))
		_flake(c,p,12,GOLD if now else SNOW)
	_oval(c,skater.x,skater.y+3,19,4,Color("5e8da875"))
	var phase:=sin(elapsed*8)
	var spin_pose:=flash>0 and positive
	var leglift:float=15 if spin_pose else 5+6*phase
	var hip:=skater+Vector2(-1,-22+phase)
	for d in [-1,1]:
		var boot:=skater+Vector2(3,-4) if d==1 else skater+Vector2(-18-5*phase,-5-leglift)
		_line(c,hip,boot,INK,6)
		_line(c,boot+Vector2(-4,3),boot+Vector2(8,3),Color("497d91"),2)
		c.b(boot.x-4,boot.y-3,11,6,SNOW)
	var chest:=hip+Vector2(1,-10)
	for d in [-1,1]:
		var end:=chest+Vector2(d*(20 if not spin_pose else 17*cos(flash*9)),-17 if spin_pose else 6*d*phase)
		_line(c,chest,end,RED,6)
		_oval(c,end.x,end.y,4,4,INK)
	_oval(c,chest.x,chest.y+4,8,10,Color("954165"))
	for j in 4:
		c.b(hip.x-j*2-6,hip.y+j*2-3,12+j*4,3,Color("dc4350") if j<3 else GOLD)
	_face(c,chest+Vector2(3,-17),MINT,-1 if spin_pose and flash>.12 and flash<.38 else 1)
	_scarf(c,chest+Vector2(0,-5),Color("245684"))
	if flash>0:
		var last:=gate(gates-1)
		var r:=1-flash/.54
		for i in 6:
			var q:=last+Vector2.from_angle(i*TAU/6+r)*r*32
			_flake(c,q,5,Color(GOLD if positive else SHADE,1-r))
		if positive:
			c.txt("%d 연속"%combo,skater.x-32,skater.y-82,67,14,INK,true)
	c.txt("눈꽃  %d / %d   ·   연속 %d"%[hits,GATES,combo],8,56,159,13,CREAM,true)

func paint(c)->void:
	_scene(c)
	c.b(7,37,160,27,INK)
	c.b(473,37,160,27,INK)
	c.txt("남은 시간    %.1f초"%(LIMIT-elapsed),473,56,160,14,CREAM,true)
	c.b(475,63,156*(1-elapsed/LIMIT),3,GOLD)
	match kind:
		0:_sled(c)
		1:_top(c)
		2:_figure(c)
