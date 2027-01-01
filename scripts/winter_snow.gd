extends RefCounted
## Local downhill events. The village launcher owns admissions and prizes.
## A fixed time step keeps gate, jump and stopping distances stable on slow PCs.
const GATES := [-113,105,-148,87,-92,152,-83,121,-132,90]
const STARS := [-1,1,0,-1,1,-1,0,1,0,-1]
const MAT := 1490.0
const MARK := 1382.0
const MOUTH := 188.0
const GROUND := 246.0
const BLUE := Color("2569ac")
const RED := Color("ce4641")
const FIRE := Color("fa772e")
const GOLD := Color("ffcd47")
const INK := Color("20354e")
const WHITE := Color("fffdf0")
const LIGHT := Color("ecf8ff")
const SNOW := Color("dbecf8")
const SHADE := Color("afc8e3")
const SEA := Color("1b4655")
const PINE := Color("275069")
const TEAL := Color("1e937e")
const SKIN := Color("fab06c")
const STEP := 1.0/120.0
var kind:=0
var done:=true
var score:=0
var flash:=0
var gain:=0
var time:=0.0
var _bank:=0.0
var idx:=0
var left:=false
var right:=false
var space:=false
var x:=0.0
var speed:=0.0
var lane:=0
var distance:=0.0
var pressed_at:=-1.0
var airtime:=0.0
var jump_time:=0.0
var pitch:=0.0
var _launch:=0.0
var _tumble:=0.0
var _toast:=""
var _notice:=0.0
var _stopped:=false
var _finish_wait:=0.0
var _mouse:=0
var _tracks:=PackedVector2Array()
var _next_track:=0.0
var c

func start(which:int)->void:
	kind=clampi(which,0,2)
	done=false
	score=0
	flash=0
	gain=0
	time=0
	_bank=0
	idx=0
	left=false
	right=false
	space=false
	x=0
	speed=145.0 if kind==2 else 0.0
	lane=0
	distance=0
	pressed_at=-1
	airtime=0
	jump_time=0
	pitch=0
	_launch=0
	_tumble=0
	_toast=""
	_notice=0
	_stopped=false
	_finish_wait=0
	_mouse=0
	_tracks.clear()
	_next_track=0

func hint()->String:
	match kind:
		0:return "← → 길게 눌러 깃발 사이를 통과하세요. 손을 떼면 곧게 가요."
		1:return "Space 꾹, 주황 발판에서 떼기  ·  공중 ← → 한 바퀴 후 수평 착지"
		_:return "← → 한 칸씩 별 줍기  ·  노란 선에 닿으면 Space 꾹 눌러 멈추기"

func _result(points:int,label:String)->void:
	flash+=1
	gain=points
	score=clampi(score+points,0,100)
	_toast=label+("  +%d"%points if points else "")
	_notice=.8

func key(k:int,down:bool)->void:
	if done or _stopped:return
	match k:
		KEY_LEFT:
			if kind==2 and down and not left:lane=maxi(-1,lane-1)
			left=down
		KEY_RIGHT:
			if kind==2 and down and not right:lane=mini(1,lane+1)
			right=down
		KEY_SPACE:
			if space==down:return
			space=down
			if kind!=1 or airtime>0 or idx>=4:return
			if down:
				pressed_at=time
			elif pressed_at>=0:
				var power:=charge()
				pressed_at=-1
				if absf(ramp_gap())<=.23 and power>=.25:
					_launch=_ramp_height(ramp_gap())
					jump_time=0
					airtime=1.04+.34*power
					pitch=0
				elif ramp_gap()>.23:
					_toast="발판 위에서 놓아요"
					_notice=.45

func pointer(p:Vector2,down:bool)->void:
	if _mouse:
		key(_mouse,false)
		_mouse=0
	if done or not down or not p.is_finite():return
	if kind==1 and airtime<=0:
		_mouse=KEY_SPACE
	elif kind==2 and absf(p.x-320)<65:
		_mouse=KEY_SPACE
	else:
		_mouse=KEY_LEFT if p.x<320 else KEY_RIGHT
	key(_mouse,true)

func gate_time(i:int)->float:return 1.50+i*1.17
func ramp_gap()->float:return 1.85+3.25*idx-time
func charge()->float:return 0.0 if pressed_at<0 else clampf((time-pressed_at)/.56,0,1)
func star_at(i:int)->float:return 145.0+128.0*i
func _ramp_height(gap:float)->float:
	if gap<-.23:return 0.0
	return 30.0*(1.0-smoothstep(.16,.66,gap)) if gap>=.16 else 30.0

func tick(dt:float)->void:
	if done or not is_finite(dt) or dt<=0:return
	_bank=minf(20.0,_bank+dt)
	while _bank+1.0e-9>=STEP and not done:
		_bank-=STEP
		_step()

func _step()->void:
	time+=STEP
	_notice=maxf(0,_notice-STEP)
	_tumble=maxf(0,_tumble-STEP)
	if _stopped:
		_finish_wait+=STEP
		if _finish_wait>=.76:done=true
		return
	var input:=int(right)-int(left)
	match kind:
		0:
			speed+=(input*401.0-speed)*.077
			x=clampf(x+speed*STEP,-213,213)
			if time>=_next_track:
				_next_track+=1.0/60
				_tracks.append(Vector2(x,time))
				if _tracks.size()>22:_tracks.remove_at(0)
			if idx<GATES.size() and time>=gate_time(idx):
				var dx:=absf(x-GATES[idx])
				if dx<=33:_result(10,"가운데 통과")
				elif dx<=53:_result(7,"통과")
				else:_result(0,"깃문 밖")
				idx+=1
			if idx==GATES.size():_stopped=true
		1:
			if airtime>0:
				pitch+=input*STEP*5.86
				jump_time+=STEP
				if jump_time>=airtime:
					var tilt:=absf(wrapf(pitch,-PI,PI))
					if tilt<.6 and absf(pitch)>PI:_result(25,"한 바퀴 착지")
					elif tilt<.6:_result(15,"수평 착지")
					elif tilt<1.3:_result(8,"아슬아슬")
					else:
						_result(3,"눈밭에 풍덩")
						_tumble=.55
					pitch=0
					airtime=0
					idx+=1
			elif idx<4 and ramp_gap()<-.23:
				_result(0,"점프대 통과")
				pressed_at=-1
				_tumble=.38
				idx+=1
			if idx==4:_stopped=true
		2:
			x=move_toward(x,lane*110.0,STEP*460)
			speed=move_toward(speed,0.0 if space else 145.0,STEP*(98.0 if space else 114.0))
			if distance<1320:speed=maxf(60,speed)
			distance+=speed*STEP
			if idx<STARS.size() and distance>=star_at(idx):
				if absf(x-STARS[idx]*110)<31:_result(7,"눈별")
				else:_result(0,"놓쳤어요")
				idx+=1
			if speed<=0 or distance>=1590 or time>=17.6:
				var err:=absf(distance-MAT)
				if speed>0:_result(0,"정지 실패")
				elif err<=20:_result(30,"한가운데 정지")
				elif err<=49:_result(18,"표적 안에 정지")
				else:_result(0,"표적 밖")
				_stopped=true

# Pixel scenery. All movement and snow use the event clock; rendering never
# consumes the farm's random stream. Draw the athlete last at the gate line.
func paint(canvas)->void:
	c=canvas
	match kind:
		0:_ski()
		1:_board()
		2:_sled()
	for j in 72:
		var y:=fposmod(j*71+time*(40+j%5*11),277.0)
		var sx:=fposmod(j*97+time*(14-j%3*11)+sin(time+j)*5,638)
		c.b(sx,y+33,1+j%2,2,Color("ffffffb0"))
	var number:=mini(idx+1,4 if kind==1 else 10)
	var stage:String=["깃문  %02d / 10","도약  %d / 4","눈별  %02d / 10"][kind]%number
	if kind==2 and idx==10:stage="정지 구간"
	c.b(10,40,104,21,SEA)
	c.b(10,60,104,2,GOLD)
	c.txt(stage,11,55,102,12,WHITE,true)
	var status:="완주"
	if kind==0 and idx<10:
		status="왼쪽  ←" if x>GATES[idx]+33 else ("오른쪽  →" if x<GATES[idx]-33 else "직진")
	elif kind==1 and idx<4:
		status="공중" if airtime>0 else ("점프!" if absf(ramp_gap())<=.23 else "도약 준비")
	elif kind==2:
		status="멈춤" if _stopped else ("지금 제동" if distance>=MARK-20 else "%d번 길"%(lane+2))
	c.b(543,40,87,22,SEA)
	c.txt(status,543,56,87,13,GOLD,true)
	if _notice>0:
		c.b(251,42,138,21,INK)
		c.txt(_toast,251,57,138,13,GOLD if gain else WHITE,true)
	c=null

func _sun(x0:int,y:int,r:int,col:Color)->void:
	for n in range(-r,r+1,2):
		var w:=roundi(sqrt(r*r-n*n))
		c.b(x0-w,y+n,w*2+2,2,col)

func _pine(x0:float,y:float,h:float)->void:
	if x0 < -h or x0>640+h or h<6:return
	c.b(x0-h*.07,y-h*.5,h*.14,h*.5,Color("684451"))
	for n in 4:
		var w:=h*(.083+n*.054)
		var v:=y-h+n*h*.198
		c.b(x0-w*.52,v,w,h*.23,PINE)
		c.b(x0-w,v+h*.13,w*2,h*.15,PINE)
		c.b(x0-w*.77,v+h*.11,w*1.63,h*.12,Color("518298"))
		c.b(x0-w*.75,v+h*.07,w*1.2,h*.10,SHADE)
		c.b(x0-w*.48,v,w*.94,h*.11,LIGHT)
		c.b(x0-w*.77,v+h*.085,w*.88,h*.075,WHITE)

func _house(x0:float,y:float)->void:
	c.b(x0-25,y-25,50,26,INK)
	c.b(x0-23,y-22,46,21,Color("a7614c"))
	for j in 4:
		c.b(x0-23,y-20+j*5,46,1,Color("643d42"))
		c.b(x0-20+j*11,y-17,8,12,INK)
		c.b(x0-19+j*11,y-16,6,8,GOLD)
		c.b(x0-17+j*11,y-16,1,9,Color("956352"))
	c.b(x0+13,y-44,6,18,INK)
	for j in 5:
		var w:=5+j*6
		c.b(x0-w,y-41+j*4,2*w,8,INK)
		c.b(x0-w,y-42+j*4,2*w,5,LIGHT)
		c.b(x0,y-42+j*4,w,5,SHADE)
	for j in 3:
		c.b(x0+15+j*3+2*sin(time*2+j),y-49-j*6,6+j*3,5,Color("fffdfa8e"))

func _ridge(side:bool)->void:
	var top:=Color("575289") if side else Color("448fc9")
	var glow:=Color("ffc680") if side else Color("f1fbff")
	for j in 17:c.b(0,32+j*6,640,6,top.lerp(glow,j/16.0))
	_sun(466,77,24,Color("ffebc032"))
	_sun(466,77,15,Color("fff4c0"))
	for j in 5:
		var cx:=fposmod(j*171+time*(9 if side else 1),830)-87
		c.b(cx,66+j*7,73,3,Color("ffffff70"))
		c.b(cx+17,63+j*7,33,3,Color("ffffff76"))
	for layer in 2:
		for i in range(0,640,4):
			var p:=float(i+(int(time*4) if side else int(x*.03))*(layer+1))
			var t:=p*.033+layer*2.4
			var dy:=roundi((18*absf(sin(t*.63))+24*absf(sin(t*.24))+5*sin(t*2)+4*cos(t*4))*.5)*2
			var h:=65+dy+layer*27
			var hue:Color=[Color("889bc6"),Color("49688a")][layer] if side else [Color("89b3db"),Color("477f9e")][layer]
			if sin(t*1.28)>.1:hue=hue.lightened(.13)
			c.b(i,h,4,169-h,hue)
			c.b(i,h,4,maxi(2,22-dy/2+posmod(i,7)),Color("ffdbbf") if side and layer==0 else Color("dcedf9"))
	for i in 52:
		var tx:=fposmod(i*14-(time*16 if side else x*.06),728)-40
		var y:=150+8*sin(i*.41)
		c.b(tx-7,y,15,24,PINE)
		_pine(tx,y+4,11+i*3%16)
	# A chairlift travels above the far piste.
	for tower in [126,514]:
		var y:float=55.0+tower*.068
		c.b(tower-3,y,7,155-y,INK)
		c.b(tower-3,y,3,155-y,Color("91abc4"))
		c.b(tower-10,y-1,21,4,INK)
	c.draw_line(Vector2(0,55),Vector2(640,99),INK,1.5)
	for i in 5:
		var gx:=fposmod(142*i+time*19,710)-37
		var gy:=55+gx*.068
		c.b(gx-1,gy,3,11,INK)
		c.b(gx-10,gy+8,21,13,INK)
		c.b(gx-8,gy+10,17,5,Color("a1d8e5"))
		c.b(gx-1,gy+10,2,6,INK)
		c.b(gx-8,gy+15,17,5,RED if i%2 else GOLD)
		c.b(gx-11,gy+7,23,2,WHITE)

func _cap(x0:float,y:float,side:=false)->void:
	c.b(x0-8,y-10,17,19,INK)
	c.b(x0-11,y-7,23,14,INK)
	c.b(x0-9,y-7,19,14,Color("bc4331"))
	c.b(x0-7,y-10,15,11,FIRE)
	c.b(x0-5,y-13,10,4,INK)
	c.b(x0-3,y-16,6,6,GOLD)
	c.b(x0-9,y-5,17,3,GOLD)
	c.b(x0-7,y-9,4,3,Color("ffbc71"))
	c.b(x0-11,y-1,23,5,INK)
	if side:
		c.b(x0+2,y,11,8,SKIN)
		c.b(x0,y-2,13,7,INK)
		c.b(x0+3,y-1,9,4,Color("42cbea"))
		c.b(x0+6,y-1,2,3,WHITE)
	else:
		c.b(x0-3,y,7,3,Color("95cce3"))
		c.b(x0-7,y+5,15,3,Color("4e3443"))
	c.b(x0-10,y+8,21,4,Color("9e3542"))
	c.b(x0-9,y+8,17,2,Color("ff6455"))

func _gate(j:int,depth:float)->void:
	var y:=139+119*depth
	var mid:float=320+GATES[j]*depth
	var tint:=BLUE if j%2 else RED
	if j==idx:
		c.b(mid-51*depth,y-3,102*depth,6,Color("ffd46cbe"))
		c.b(mid-4*depth,y-6,8*depth,7,GOLD)
	for a in [-1,1]:
		var edge:float=mid+a*54*depth
		c.b(edge-6*depth,y,16*depth,3*depth+1,SHADE)
		c.b(edge-2*depth,y-45*depth,4*depth,45*depth,INK)
		c.b(edge-depth,y-44*depth,2*depth,42*depth,tint)
		c.b(edge-(23*depth if a<0 else 0.0),y-46*depth,24*depth,14*depth,tint)
		c.b(edge-(22*depth if a<0 else 0.0),y-44*depth,22*depth,3*depth,WHITE)

func _ski()->void:
	_ridge(false)
	c.b(0,139,640,175,SNOW)
	for y in range(139,313,4):
		var w:=int(66+(y-139)*1.65)
		c.b(320-w,y,2*w,4,LIGHT)
		c.b(320-w,y,6,4,SHADE)
		c.b(314+w,y,6,4,SHADE)
	for j in 45:
		var d:=fposmod(j*.187+time*.41,1.0)
		var sx:=320+((j*149)%513-256)*d
		c.b(sx,142+d*d*170,d*9+1,2,Color("c1deed"))
	for s in [-1,1]:
		var bx:float=320+s*67
		c.draw_line(Vector2(bx,139),Vector2(bx+s*285,311),RED,2)
		for j in range(9,-1,-1):
			var d:=1.0/(.68+fposmod(j*.46-time,4.60))
			var y:=137+123*d
			var fx:float=bx+s*(203*d)
			_pine(fx+s*(15+j%3*12),y,8+91*d)
			c.b(fx-2*d,y-27*d,4*d,29*d,RED)
			c.b(fx-2*d,y-28*d,4*d,8*d,WHITE)
	for i in range(GATES.size()-1,maxi(-1,idx-2),-1):
		var gap:=gate_time(i)-time
		if gap<-.28 or gap>4.2:continue
		_gate(i,1.0/(1+gap*.97))
	for track in _tracks:
		var d:=time-track.y
		for pole in [-1,1]:c.b(320+track.x+pole*8,258+d*169,4,5,SHADE)
	var px:=320+x
	var lean:=speed/401.0
	var py:=258.0
	for a in [-1,1]:
		var toe:float=px+a*8
		c.draw_line(Vector2(toe-lean*10,py+12),Vector2(toe+lean*9,py-12),INK,6)
		c.draw_line(Vector2(toe-lean*10,py+11),Vector2(toe+lean*9,py-11),FIRE,3)
		c.draw_line(Vector2(toe,py),Vector2(px+lean*4,py-14),INK,7)
		c.draw_line(Vector2(toe,py-4),Vector2(px+lean*4,py-14),BLUE,4)
		c.b(toe-4,py-4,8,5,INK)
		c.b(toe-3,py-3,6,2,GOLD)
		var hand:float=px+a*17+lean*5
		c.draw_line(Vector2(hand,py-22),Vector2(toe+a*19-lean*12,py+7),INK,2)
		c.draw_line(Vector2(hand,py-21),Vector2(px+lean*6,py-27),INK,8)
		c.draw_line(Vector2(hand,py-21),Vector2(px+lean*6,py-27),TEAL,5)
		c.b(hand-3,py-24,6,6,INK)
		for j in 7:
			var p:=fposmod(time*3+j*.143,1.0)
			c.b(toe-2+a*p*20-lean*p*28,py+17*p,4,3,WHITE)
	c.b(px-10+lean*5,py-32,21,21,INK)
	c.b(px-8+lean*5,py-31,17,17,TEAL)
	c.b(px-8+lean*5,py-28,17,6,GOLD)
	c.b(px-5+lean*5,py-20,11,3,Color("005461"))
	_cap(px+lean*9,py-41)
	if idx<GATES.size():
		var gx:float=320+GATES[idx]
		for j in 4:c.b(gx-10+j*2,280+j*2,21-j*4,2,INK)
		c.b(gx-6,280,13,3,FIRE)

func _board()->void:
	_ridge(true)
	c.b(0,163,640,150,SNOW)
	for i in 11:
		var sx:=fposmod(i*81-time*39,891)-91
		if i%3==1:_house(sx,182)
		else:_pine(sx,185,28+i%4*14)
	c.b(0,181,640,9,SHADE)
	c.b(0,190,640,123,LIGHT)
	for i in 10:
		var sx:=fposmod(i*78-time*94,780)-80
		c.b(sx,203,11,6,SHADE)
		c.b(sx+2,178,6,29,PINE)
		c.b(sx+2,178,6,9,FIRE)
		c.b(sx,187,78,3,Color("ce6364"))
		if i%3==0:_pine(sx,201,86)
	for i in 38:
		var sx:=fposmod(i*83-time*180,780)-65
		c.b(sx,220+(i*43)%83,12+i%19,3,SHADE)
	c.b(0,248,640,3,WHITE)
	var y:=GROUND
	for j in 4:
		var gap:=1.85+3.25*j-time
		var lip:=MOUTH+gap*180
		if lip < -67 or lip > 786:continue
		for n in range(-116,42,4):
			var h:=_ramp_height(-n/180.0)
			c.b(lip+n,GROUND-h,4,h+3,Color("8ba6cd"))
			c.b(lip+n,GROUND-h,4,5,FIRE if n>=-41 else BLUE)
			if n>=-40 and n%16==0:c.b(lip+n,GROUND-h+6,6,h-6,SNOW)
		c.b(lip-40,GROUND+3,82,3,INK)
		if gap>=-.23 and gap<.66 and airtime<=0:y-=_ramp_height(gap)
		if gap>-.9 and gap<2.15:
			c.b(lip-39,GROUND+9,81,17,RED if gap<.23 else INK)
			c.txt("%d  점프"%(j+1),lip-39,GROUND+22,81,11,WHITE,true)
	var tilt:=0.0
	var q:=charge()
	if airtime>0:
		var progress:=jump_time/airtime
		y=GROUND-_launch*(1-progress)-4*progress*(1-progress)*(airtime*64)
		tilt=pitch
	elif _tumble>0:
		tilt=1.25*minf(_tumble*4,1)
		q=1
	elif y<GROUND-1 and y>GROUND-29:tilt=-.41
	var bob:=roundi(q*9)
	c.b(MOUTH-26,GROUND,56,5,Color("6190b975"))
	c.draw_set_transform(Vector2(MOUTH,y-23).round(),tilt)
	for a in [-1,1]:
		c.b(-31 if a==-1 else 25,16,7,6,INK)
		c.b(-30 if a==-1 else 25,16,5,3,GOLD)
	c.b(-28,19,57,6,INK)
	c.b(-26,20,53,3,FIRE)
	c.b(-14,20,19,2,GOLD)
	for a in [-1,1]:
		var foot:float=a*12
		var knee:=Vector2(6+a*6,5+bob*.55)
		c.draw_line(Vector2(foot,18),knee,INK,7)
		c.draw_line(knee,Vector2(-3,-1+bob),INK,7)
		c.b(foot-4,15,10,4,INK)
		c.b(foot-3,15,7,2,GOLD)
		var arm:=Vector2(a*22,-10+bob)
		c.draw_line(Vector2(-3,-10+bob),arm,INK,8)
		c.draw_line(Vector2(-3,-10+bob),arm,BLUE,5)
		c.b(arm.x-4,arm.y-3,8,7,INK)
	c.b(-13,-18+bob,21,21,INK)
	c.b(-11,-17+bob,17,17,BLUE)
	c.b(-10,-13+bob,16,5,GOLD)
	c.b(-18,-18+bob,16,4,RED)
	c.b(-24,-20+bob,8,4,RED)
	_cap(0,-27+bob,true)
	c.draw_set_transform(Vector2.ZERO)
	if airtime>0:
		var good:=absf(wrapf(pitch,-PI,PI))<.6
		c.b(160,273,57,21,TEAL if good else RED)
		c.txt("%d°"%roundi(absf(pitch)*180/PI),160,288,57,13,WHITE,true)
		c.b(229,274,123,20,INK)
		c.txt("수평 · 손 떼기" if good else "←  공중 회전  →",229,289,123,12,GOLD,true)
	else:
		c.b(106,274,164,22,INK)
		c.b(109,277,158*q,16,GOLD if q>=.9 else TEAL)
		var ready:=absf(ramp_gap())<=.23
		var tip:="지금 떼기!" if ready else ("도약 준비" if space else "Space 길게")
		c.txt(tip,106,290,164,13,INK if q>=.9 else WHITE,true)
		for i in 12:
			var t:=fposmod(time*3+i*.18,1.0)
			c.b(MOUTH-26-34*t,y-14*sin(PI*t),4,3,WHITE)

func _star(sx:float,y:float)->void:
	var widths:=[2,3,4,5,15,13,10,8,9,10,11,11,11]
	for layer in 2:
		var r:=2 if layer==0 else 0
		for j in widths.size():
			var w:int=widths[j]
			var gap:=maxi(0,(j-9)*3-r)
			for side in [-1,1]:
				c.b(sx+(-w-r if side==-1 else gap),y-13+j*2-r,w+r-gap,2+r*2,Color("935322") if layer==0 else GOLD)
	c.b(sx-3,y-7,3,5,WHITE)
	c.b(sx-9,y-5,8,3,WHITE)
	c.b(sx-4,y+5,9,2,FIRE)

func _sled()->void:
	c.b(0,32,640,280,SHADE)
	for a in [-1,1]:
		var edge:float=320+a*178
		c.b(edge-10,32,20,280,PINE)
		c.b(edge-8,32,16,280,RED)
		for j in 11:
			var y:=fposmod(j*35+distance,385)-29
			c.b(edge-8,y,16,16,WHITE)
			c.b(edge-4,y+16,8,19,FIRE)
			if j%3==1:
				_pine(edge+82*a,y+32,93)
				if a<0:_pine(edge+38*a,y+44,54)
			elif j%3==0:
				_sun(int(edge+40*a),int(y),10,LIGHT)
				_sun(int(edge+40*a),int(y-12),8,WHITE)
				c.b(edge+40*a-9,y-21,18,4,RED)
				c.b(edge+40*a-6,y-27,12,6,INK)
				for n in [-4,3]:c.b(edge+40*a+n,y-15,2,2,INK)
				c.b(edge+40*a-6,y-6,13,3,RED)
				c.b(edge+40*a-1,y-11,6,2,FIRE)
	for i in 3:
		var sx:=320+(i-1)*110
		c.b(sx-55,32,110,280,LIGHT if i==1 else SNOW)
		c.b(sx-54,32,2,280,WHITE)
		for j in 15:
			var y:=fposmod(j*49+distance,301)+18
			c.b(sx-48,y,3,13,SHADE)
			c.b(sx-38+j*39%76,y-4,2+j%5,11+j%7,WHITE)
	var arrival:=244+distance-MAT
	if arrival>=-30:
		c.b(156,arrival-50,328,100,TEAL)
		c.b(156,arrival-21,328,42,Color("61c5a5"))
		for a in [-1,1]:
			for j in 41:c.b(156+j*8,arrival+44*a,8,6,INK if j%2 else WHITE)
		c.txt("여기에 정지",171,arrival+5,298,15,INK,true)
	var brake:=244+distance-MARK
	if brake>22 and brake<318:
		c.b(156,brake-4,328,8,GOLD)
		c.b(274,brake-10,92,20,Color("ffc637"))
		c.txt("제동 시작",274,brake+5,92,13,INK,true)
	for j in range(idx,10):
		var sy:=244+distance-star_at(j)
		if sy<14:break
		var sx:float=320+110*STARS[j]
		c.b(sx-12,sy+12,23,3,SHADE)
		if j==idx:
			for side in [-1,1]:
				for n in 4:c.b(sx+side*(21+n*2),sy-1-n,2,2+n*2,Color("387eab"))
		_star(sx,sy+2*sin(time*5+j))
	var px:=320+x
	for a in [-1,1]:
		c.b(px+14*a,245,4,65,SHADE)
		c.b(px+16*a-3,223,6,43,INK)
		c.b(px+16*a-2,224,4,39,RED)
		c.b(px+16*a-3,223,6,6,GOLD)
		c.b(px+16*a-3,259,6,5,GOLD)
	c.b(px-13,224,26,39,INK)
	for i in 6:c.b(px-12,225+i*6,24,5,Color("d77b33") if i%2 else GOLD)
	for a in [-1,1]:
		c.b(px+7*a-3,226,7,16,INK)
		c.b(px+7*a-3,226,7,5,FIRE)
		c.draw_line(Vector2(px+6*a,243),Vector2(px+19*a,233 if not space else 253),INK,7)
		c.draw_line(Vector2(px+6*a,243),Vector2(px+17*a,235 if not space else 251),FIRE,4)
	c.b(px-11,237,23,18,INK)
	c.b(px-10,238,21,15,BLUE)
	c.b(px-9,245,19,5,GOLD)
	_cap(px,231)
	for j in 16:
		var t:=fposmod(time*2+j*.269,1)
		c.b(px+(1 if j%2 else -1)*(16+(43 if space else 14)*t),256+38*t,5,5,WHITE)
	c.b(505,268,121,31,INK)
	c.txt("제동 중" if space else "Space  제동",505,281,121,11,WHITE,true)
	c.b(512,287,106,5,PINE)
	c.b(512,287,106*speed/145,5,GOLD)
