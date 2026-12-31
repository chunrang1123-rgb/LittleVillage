extends Control
## Local doubles of the village gym. The player runs to the shuttle/ball
## automatically. Stroke timing and the lane aimed at decide each exchange.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const Leisure=preload("res://scripts/leisure.gd")
const COST:=Leisure.COST
const BONUS:=Leisure.BONUS
const PING:=6
const SHUTTLE:=7
const TARGET:=3
const EXIT:=Rect2(538,6,89,24)
const PLAY:=Rect2(439,321,183,30)
const RETRY:=Rect2(311,321,114,30)
const DARK:=Color("1d2e3b")
const RED:=Color("c84b43")
const INK:=Color("322f39")
const GOLD:=Color("ffdc7f")
const PALE:=Color("fff6dc")
const MINT:=Color("81edbc")
const SKIN:=Color("ffd19c")
const NEAR:=0
const FAR:=1
const LANES:=[0.17,-0.71,0.62,-0.28,0.81,-0.68,0.13,0.55,-0.83]
var site:=-1
var mode:="ready"
var score:=[0,0]
var rally:=0
var longest:=0
var recovery:=0
var points:=0
var receiving:=NEAR
var progress:=0.0
var _farm
var _day:=0
var _started:=0
var _away:=false
var _listen:=false
var _clock:=0.0
var _round:=0
var _aim:=0
var _held:={}
var _duration:=1.0
var _origin:=0.0
var _goal:=0.0
var _drift:=0.0
var _drop:=false
var _fast:=false
var _runner:=[0.0,0.0]
var _stride:=[0.0,0.0]
var _swing:=[0.0,0.0]
var _side:=[1.0,-1.0]
var _freeze:=0.0
var _tap_wait:=0.0
var _recent:=0.0
var _bounce:=false
var _effect:=Vector2.ZERO
var _msg:=""
var _voices:={}
var _sound:=AudioStreamPlayer.new()
var _font:=SystemFont.new()

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_sound)
	_sound.volume_db=-9

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		_held.clear()
		_aim=0
		if is_instance_valid(_sound): _sound.stop()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN: _away=false

func _time_left()->bool:
	return _farm._active_offset()+COST<_farm.ACTIVE_MINUTES

func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i not in [PING,SHUTTLE]: return
	site=i
	_farm=farm
	_listen=sound_on
	_round=0
	_reset()
	show()

func close_view()->void:
	if not visible: return
	hide()
	_sound.stop()
	_held.clear()
	_farm=null
	closed.emit()

func _reset()->void:
	_day=_farm.day
	_started=_farm.minute_of_day
	mode="ready" if _time_left() else "late"
	score=[0,0]
	_held.clear()
	_aim=0
	_clock=0
	points=0
	longest=0
	recovery=0
	_clear_rally()
	queue_redraw()

func _clear_rally()->void:
	rally=0
	_runner=[0.0,0.0]
	_stride=[0.0,0.0]
	_swing=[0.0,0.0]
	_side=[1.0,-1.0]
	_freeze=0
	_tap_wait=0
	_recent=0
	_msg=""
	receiving=NEAR
	_origin=0
	_goal=0
	progress=0
	_drop=false
	_fast=false

func _finish()->void:
	if mode!="play": return
	if _farm.day!=_day or _farm.minute_of_day!=_started or not _time_left():
		mode="late"
		return
	mode="done"
	_farm.tick(COST/_farm.GAME_MINUTES_PER_SECOND)
	if _farm.travel.leisure_day!=_farm.day:
		var before:int=_farm.vitals.stamina
		_farm.vitals.recover(BONUS,0,0)
		recovery=_farm.vitals.stamina-before
		_farm.travel.leisure_day=_farm.day

func _tone(index:int)->void:
	if not _listen or DisplayServer.get_name()=="headless": return
	if not _voices.has(index):
		var wav:=AudioStreamWAV.new()
		wav.mix_rate=22050
		wav.format=AudioStreamWAV.FORMAT_16_BITS
		var count:int=[1300,2000,2800,5300][index]
		var buf:=PackedByteArray()
		buf.resize(2*count)
		for i in count:
			var t:=i/22050.0
			var hz:float=[820.0,560.0,310.0,676.0][index]
			var u:=t*TAU*hz
			var amp:=sin(u)+0.37*sin(2.03*u)+0.1*sin(3.58*u)
			if index==2: amp+=sin(u*8.7)*sin(u*1.22)*0.65
			if index==3: amp=sin(u)+0.63*sin(u*1.5)+0.5*sin(u*1.25)
			buf.encode_s16(i*2,int(amp*11000*(1.0-float(i)/count)*exp(-t*(10.0 if index==3 else 39.0))))
		wav.data=buf
		_voices[index]=wav
	_sound.stream=_voices[index]
	_sound.pitch_scale=1.0+0.02*(rally%4)
	_sound.play()

func _point(winner:int)->void:
	if mode!="play": return
	score[winner]+=1
	points=score[NEAR]
	_msg="내 득점!" if winner==NEAR else "상대 득점"
	_recent=0
	_tone(3 if winner==NEAR else 1)
	if score[winner]>=TARGET: _finish()
	else: mode="point"
	queue_redraw()

func _strike(who:int,perfect:bool)->void:
	var serve:=rally==0
	_effect=_ball(progress) if not serve else _contact(NEAR,0.0)
	_recent=0.32
	_freeze=0.052 if perfect else 0.034
	_swing[who]=0.28
	_tone(1 if site==PING else 2)
	rally+=1
	longest=maxi(longest,rally)
	receiving=1-who
	_origin=_goal
	_bounce=false
	_drop=false
	_fast=perfect and not serve
	var series:int=_day+score[0]+score[1]*3+int(rally/2)+_round
	if who==NEAR:
		var direction:=float(_aim) if _aim!=0 else (-1.0 if _runner[FAR]>0 else 1.0)
		_goal=direction*(0.81 if _aim!=0 else 0.38)
		if serve: _goal*=0.76
		_drop=site==SHUTTLE and not serve and (_held.get(KEY_W,false) or _held.get(KEY_UP,false))
		_msg="서브!" if serve else "드롭!" if _drop else "스매시!" if perfect else "잘 넘겼어요"
		_duration=(0.84 if site==PING else 1.05)*(0.69 if _fast else 1.0)
		if _drop: _duration=0.78
	else:
		_goal=LANES[series%LANES.size()]
		_msg="돌아와요!"
		_duration=maxf(0.76 if site==PING else 0.96,(1.09 if site==PING else 1.37)-0.034*rally)
		_fast=site==SHUTTLE and rally>=4 and series%3==0
		if _fast: _duration*=0.84
	_side[receiving]=1.0 if _goal>=_runner[receiving] else -1.0
	progress=0

func _main()->void:
	if mode in ["late","done"]:
		close_view()
	elif mode in ["ready","point"]:
		if _farm.day!=_day or _farm.minute_of_day!=_started or not _time_left():
			mode="late"
		else:
			_clear_rally()
			mode="play"
			_strike(NEAR,false)
	elif mode=="play" and receiving==NEAR and _tap_wait<=0.0 and _freeze<=0:
		if progress>=0.76 and progress<=1.10:
			_strike(NEAR,absf(progress-0.945)<0.072)
		else:
			_swing[NEAR]=0.22
			_msg="조금 더 기다려요"
			_recent=0.22
			_tap_wait=0.18
	queue_redraw()

func _advance(dt:float)->void:
	_clock+=dt
	_recent=maxf(0,_recent-dt)
	_tap_wait=maxf(0,_tap_wait-dt)
	for i in 2: _swing[i]=maxf(0,_swing[i]-dt)
	if mode!="play": return
	if _freeze>0:
		_freeze=maxf(0,_freeze-dt)
		return
	progress+=dt/_duration
	var player:bool=receiving==NEAR
	# The opponent reads the hit after a short delay and gradually tires.
	var delay:=0.02 if player else 0.17
	var speed:=2.85 if player else maxf(0.46,1.40-0.082*rally)
	if not player and _drop: speed*=0.66
	if progress>delay:
		var prior:float=_runner[receiving]
		_runner[receiving]=move_toward(prior,_goal,dt*speed)
		_stride[receiving]+=absf(prior-_runner[receiving])*12.0
	var other:=1-receiving
	_runner[other]=move_toward(_runner[other],0.0,dt*0.38)
	if site==PING and not _bounce and progress>=0.68:
		_bounce=true
		_tone(0)
	if player and progress>1.10:
		_point(FAR)
	elif not player and progress>=1.0:
		if absf(_runner[FAR]-_goal)<0.175: _strike(FAR,false)
		else: _point(NEAR)

func _process(delta:float)->void:
	if not visible or _away or delta<=0.0 or not is_finite(delta): return
	var left:=minf(delta,0.16)
	while left>0.00001:
		var dt:=minf(1.0/90.0,left)
		_advance(dt)
		left-=dt
	queue_redraw()

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.echo or _away: return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_A,KEY_D,KEY_W]:
			_held[k]=event.pressed
			_aim=int(_held.get(KEY_RIGHT,false) or _held.get(KEY_D,false))-int(_held.get(KEY_LEFT,false) or _held.get(KEY_A,false))
		if not event.pressed: return
		if k==KEY_ESCAPE: close_view()
		elif k==KEY_R and mode=="done":
			_round+=1
			_reset()
		elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: _main()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		if _away: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if event is InputEventMouseMotion and p.y>40 and p.y<310: _aim=clampi(roundi((p.x-320)/120.0),-1,1)
		if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT or event.double_click: return
		if EXIT.has_point(p): close_view()
		elif mode=="done" and RETRY.has_point(p):
			_round+=1
			_reset()
		elif PLAY.has_point(p) or (p.y>42 and p.y<310 and mode in ["ready","point","play"]): _main()

func _contact(side:int,x:float)->Vector2:
	var near:=side==NEAR
	var width:=151.0 if near else 110.0
	var y:=223.0 if near else 132.0
	if site==SHUTTLE:
		y=207.0 if near else 91.0
		if _drop and not near: y+=22
	return Vector2(320+width*x,y)

func _ball(t:float)->Vector2:
	var a:=_contact(1-receiving,_origin)
	var b:=_contact(receiving,_goal)
	var p:=a.lerp(b,t)
	if site==PING:
		# A serve touches each half. The return bounces on the receiving half.
		var from_y:=a.y
		var to_y:=b.y
		var bounce_y:=lerpf(243.0,154.0,0.68) if receiving==FAR else lerpf(154.0,243.0,0.68)
		if t<0.68:
			if rally==1:
				if t<0.18: p.y=lerpf(from_y,227,t/0.18)-6*sin(PI*t/0.18)
				else: p.y=lerpf(227,bounce_y,(t-0.18)/0.5)-44*sin(PI*(t-0.18)/0.5)
			else: p.y=lerpf(from_y,bounce_y,t/0.68)-37*sin(PI*t/0.68)
		else: p.y=lerpf(bounce_y,to_y,(t-0.68)/0.32)-12*sin(PI*(t-0.68)/0.32)
	else:
		var height:=19.0 if _fast else 38.0 if _drop else 82.0
		p.y-=height*4*t*(1.0-t)
	return p

func _line(text:String,p:Vector2,w:int,px:int,col:Color=PALE,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	while px>9 and _font.get_string_size(text,align,-1,px).x>w: px-=1
	draw_string(_font,p,text,align,w,px,col)

func _box(r:Rect2,color:Color,radius:=4)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.set_corner_radius_all(radius)
	draw_style_box(style,r)

func _floor_point(x:float,t:float,table:=false)->Vector2:
	var wide:=lerpf(114,166,t) if table else lerpf(149,240,t)
	return Vector2(320+x*wide,lerpf(154,243,t) if table else lerpf(125,290,t))

func _surface(t:bool,from:float,to:float,color:Color)->void:
	draw_colored_polygon(PackedVector2Array([_floor_point(-1,from,t),_floor_point(1,from,t),_floor_point(1,to,t),_floor_point(-1,to,t)]),color)

func _court()->void:
	var table:=site==PING
	_surface(false,0,1,Color("b46442") if table else Color("387f68"))
	for i in 2:
		draw_line(_floor_point(-1,i),_floor_point(1,i),PALE,2)
		draw_line(_floor_point(i*2-1,0),_floor_point(i*2-1,1),PALE,2)
	if not table:
		for u in [0.09,0.32,0.68,0.91]:
			draw_line(_floor_point(-1,u),_floor_point(1,u),PALE,1.6)
		for x in [-0.88,0.88]: draw_line(_floor_point(x,0),_floor_point(x,1),PALE,2)
		for y in [0.0,0.68]: draw_line(_floor_point(0,y),_floor_point(0,y+0.32),PALE,2)

func _table()->void:
	for x in [-1,1]:
		for u in [0,1]:
			var base:=_floor_point(x*0.93,u,true)
			draw_rect(Rect2(base,Vector2(6,25)),INK)
			draw_rect(Rect2(base+Vector2(1,4),Vector2(2,19)),Color("abbdc5"))
	draw_rect(Rect2(153,242,334,8),Color("16395c"))
	_surface(true,0,1,Color("256da0"))
	_surface(true,0.51,1,Color("307eb0"))
	for i in 2:
		draw_line(_floor_point(-1,i,true),_floor_point(1,i,true),PALE,2)
		draw_line(_floor_point(i*2-1,0,true),_floor_point(i*2-1,1,true),PALE,2)
	draw_line(_floor_point(0,0,true),_floor_point(0,1,true),PALE,1.5)

func _net()->void:
	var tt:=site==PING
	var x:=176 if tt else 121
	var y:=181 if tt else 144
	var height:=17 if tt else 50
	draw_rect(Rect2(x,y,640-2*x,height),Color("132b4195"))
	for j in range(x,640-x,6): draw_line(Vector2(j,y),Vector2(j,y+height),Color("ceedf674"),0.6)
	for j in range(y, y+height,6): draw_line(Vector2(x,j),Vector2(640-x,j),Color("ceedf674"),0.5)
	draw_line(Vector2(x,y),Vector2(640-x,y),PALE,3)
	for n in [x,640-x]:
		draw_rect(Rect2(n-3,y-4,6,(height+4) if tt else 72),INK)
		draw_rect(Rect2(n-1,y-3,2,(height+1) if tt else 69),GOLD)

func _hall()->void:
	draw_rect(Rect2(0,0,640,360),DARK)
	draw_rect(Rect2(0,35,640,85),Color("c7935a"))
	for x in range(0,640,10): draw_rect(Rect2(x,40,1,74),Color("a86c45"))
	for x in [22,132,426,536]:
		draw_rect(Rect2(x,45,83,56),Color("674733"))
		draw_rect(Rect2(x+3,48,77,48),Color("a2d6d9"))
		for n in 2:
			var shift:=n*18
			draw_colored_polygon(PackedVector2Array([Vector2(x+3,86+shift/2),Vector2(x+16+shift,66+shift/2),Vector2(x+41+shift,82+shift/2),Vector2(x+65,71+shift/2),Vector2(x+80,82+shift/2),Vector2(x+80,96),Vector2(x+3,96)]),Color("789588") if n==0 else Color("507368"))
		for k in [x+25,x+53]: draw_rect(Rect2(k,46,3,50),Color("80553b"))
		draw_rect(Rect2(x+2,63,79,2),Color("80553b"))
		draw_rect(Rect2(x-3,96,89,4),Color("ffd48c"))
	for x in [7,116,222,406,516,625]:
		draw_rect(Rect2(x,35,9,83),Color("7d4e36"))
		draw_rect(Rect2(x+2,35,3,83),Color("bb7951"))
	draw_rect(Rect2(0,106,640,13),Color("704334"))
	draw_rect(Rect2(0,111,640,2),Color("ecaa72"))
	draw_rect(Rect2(0,116,640,195),Color("ce9159"))
	for i in 14:
		var y:=116+i*10+i*i*0.31
		var tall:=10+i*0.62
		draw_rect(Rect2(0,y,640,tall-1),Color("eab576").lightened(0.022*(i%3)))
		for x in range(75*(i%2),640,150): draw_rect(Rect2(x,y,1,tall),Color("c0835c"))
	_box(Rect2(238,44,164,32),Color("87473c") if site==PING else Color("285653"))
	_line("솔내 생활체육회",Vector2(239,65),162,15,GOLD)
	_court()
	for side in 2:
		var x:=15 if side==0 else 529
		draw_rect(Rect2(x,144,97,14),Color("80533a"))
		draw_rect(Rect2(x-2,140,101,6),Color("b88049"))
		for j in 3:
			var h:=absf(sin(_clock*6+j))*3 if mode in ["point","done"] else 0.0
			Art.sprite(self,"neighbors",[1,9,8,4,13,5][side*3+j],Rect2(x-3+j*33,101-h,37,50))
		Art.sprite(self,"desks",1,Rect2(16 if side==0 else 586,155,38,50))
		Art.sprite(self,"interiors",10,Rect2(26 if side==0 else 571,231,43,44))

func _limb(a:Vector2,b:Vector2,color:Color,w:float)->void:
	draw_line(a,b,INK,w+2)
	draw_line(a,b,color,w)
	draw_circle(b,w*0.5,color)

func _player(i:int)->void:
	var me:=i==NEAR
	var table:=site==PING
	var y:=276.0 if me and table else 150.0 if table else 287.0 if me else 126.0
	var sx:float=_side[i]
	var s:=1.13 if me else 0.88
	var x:float=320.0+_runner[i]*(151 if me else 110)-sx*17
	var swing:=float(_swing[i])/0.28
	var lift:=sin(swing*PI)*(1.8 if table else 10.0)
	var stride:=sin(float(_stride[i])) if mode=="play" and receiving==i and absf(_runner[i]-_goal)>0.03 else 0.0
	var tone:=Color("2e8cbb") if me else RED
	var base:=Vector2(x,y)
	draw_set_transform(base,0,Vector2(sx*s,s))
	for k in 5: draw_rect(Rect2(-16+abs(k-2)*2,k-2,32-abs(k-2)*4,1),Color("2c272c39"))
	draw_set_transform(base-Vector2(0,lift),0,Vector2(sx*s,s))
	var shift:=roundf(1.3*absf(stride)+sin(_clock*3+i)*0.7)
	for k in [-1,1]:
		var knee:=Vector2(k*6+stride*k*4,-9-shift)
		var foot:=Vector2(k*7+k*stride*5,-2-maxf(0,stride*k)*4)
		_limb(Vector2(k*4,-16-shift),knee,Color("223e60"),6.4)
		_limb(knee,foot,PALE,4.8)
		draw_rect(Rect2(foot-Vector2(4,1),Vector2(10,4)),INK)
		draw_rect(Rect2(foot-Vector2(3,1),Vector2(8,2)),tone)
	_limb(Vector2(-6,-25-shift),Vector2(-12,-21-shift),tone,6)
	_limb(Vector2(-12,-21-shift),Vector2(-14,-19-shift-swing*5),SKIN,4)
	draw_set_transform(base-Vector2(0,lift+shift*s),0,Vector2(sx*s,s))
	draw_rect(Rect2(-10,-32,20,19),INK)
	draw_rect(Rect2(-9,-31,18,16),tone)
	draw_rect(Rect2(-9,-19,18,2),PALE)
	draw_rect(Rect2(-7,-30,3,10),tone.lightened(0.28))
	draw_circle(Vector2(0,-39),12,INK)
	draw_circle(Vector2(0,-39),10.7,SKIN)
	draw_circle(Vector2(-2,-43),10.4,Color("583a32"))
	draw_circle(Vector2(2,-42),9.1,Color("603c2e"))
	if me:
		draw_rect(Rect2(-9,-43,17,13),Color("533933"))
		draw_rect(Rect2(-10,-47,20,4),PALE)
		draw_rect(Rect2(-4,-27,7,2),PALE)
		draw_rect(Rect2(0,-26,2,5),PALE)
	else:
		draw_circle(Vector2(-10,-47),6,Color("513831"))
		draw_rect(Rect2(-9,-41,18,8),SKIN)
		for k in [-4,5]: draw_rect(Rect2(k,-40,2,4),INK)
		draw_rect(Rect2(-1,-33,4,1),Color("963e35"))
		draw_rect(Rect2(-11,-47,21,3),GOLD)
	var hand:=Vector2(14,-23+2*sin(3*_clock)-7*swing)
	_limb(Vector2(7,-27),Vector2(11,-23),tone,7)
	_limb(Vector2(11,-23),hand,SKIN,4)
	var tilt:=(-1.5 if not table else -1.1)+0.35*cos(_clock*2)+swing*1.65
	if not me: tilt+=0.55
	var tip:=hand+Vector2.from_angle(tilt)*(17 if table else 27)
	_limb(hand,tip,Color("c49169") if table else PALE,2)
	if table:
		draw_circle(tip,8,INK)
		draw_circle(tip,6.5,RED if me else Color("244159"))
		draw_line(tip+Vector2(-4,-3),tip+Vector2(-1,-5),PALE,1)
	else:
		draw_circle(tip,10,Color("ffffff72"))
		draw_arc(tip,10,0,TAU,21,INK,3)
		draw_arc(tip,10,0,TAU,21,GOLD,1.4)
		for k in [-5,0,5]:
			draw_line(tip+Vector2(-8,k),tip+Vector2(8,k),PALE,0.8)
			draw_line(tip+Vector2(k,-8),tip+Vector2(k,8),PALE,0.8)
	draw_set_transform(Vector2.ZERO)

func _object()->void:
	var p:=_ball(progress)
	var t:=progress if receiving==NEAR else 1.0-progress
	var y:=lerpf(154,243,t) if site==PING else lerpf(125,290,t)
	draw_rect(Rect2(p.x-6,y,12,3),Color("1c26315a"))
	for i in range(5,0,-1):
		var previous:=_ball(maxf(0,progress-i*0.024))
		draw_circle(previous,4.2-i*0.56,Color(1,0.92,0.57,(6-i)*0.14))
	if site==PING:
		draw_circle(p,6,INK)
		draw_circle(p,4.9,Color("ffcc45"))
		draw_circle(p-Vector2(1.2,1.2),2,Color.WHITE)
	else:
		var d:=_ball(progress+0.02).direction_to(p)
		var rim:=p+d*14
		var f:=d.orthogonal()*6
		draw_colored_polygon(PackedVector2Array([p,rim-f,rim+f]),PALE)
		for i in [-1,0,1]: draw_line(p,rim+f*i,Color("baa976"),1)
		draw_line(rim+f,rim-f,INK,1.5)
		draw_circle(p,4.5,INK)
		draw_circle(p,3.4,GOLD)
	if _recent>0.0 and _tap_wait<=0:
		var radius:float=7+(0.32-_recent)*68
		for i in 8:
			var ray:=Vector2.from_angle(i*TAU/8)
			draw_line(_effect+ray*radius,_effect+ray*(radius+7),Color(1,0.9,0.45,_recent/0.32),2)

func _draw()->void:
	if not visible or _farm==null: return
	_hall()
	_player(FAR)
	if site==PING: _table()
	_net()
	if mode=="play" and _aim!=0:
		var target:=_floor_point(_aim*0.81,0.15,site==PING)
		draw_arc(target,10,0,TAU,20,GOLD,2)
		draw_circle(target,3,GOLD)
	_player(NEAR)
	if mode=="play": _object()
	draw_rect(Rect2(0,0,640,35),DARK)
	_line("솔내 체육관   ·   "+("탁구" if site==PING else "배드민턴"),Vector2(13,24),184,15,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	_line("나   %d     :     %d   이웃"%score,Vector2(206,25),194,19,GOLD)
	_line("랠리  %d"%rally,Vector2(420,23),92,14,MINT)
	_box(EXIT,Color("385361"))
	_line("Esc   나가기",Vector2(538,23),89,12)
	var button:="Space   서브"
	var help:="먼저 3점을 내면 승리    ·    한 경기 20분    ·    첫 여가 기력 +6"
	if mode=="play":
		button="Space   받아치기"
		help="←  →  방향 조준   ·   초록 칸에서 Space" if site==PING else "←  →  조준   ·   초록 칸에서 Space   ·   ↑ 드롭"
		_box(Rect2(128,282,384,27),DARK)
		var early:=receiving==FAR
		if early:
			_line(_msg+"   ·   상대에게 가는 중",Vector2(132,301),376,13,GOLD)
		else:
			var now:=progress>=0.76
			var cue:="지금!" if now else "준비"
			if _tap_wait>0: cue="잠깐!"
			_line(cue,Vector2(130,301),57,14,MINT if now else GOLD)
			draw_rect(Rect2(190,292,309,8),Color("63787d"))
			draw_rect(Rect2(190+309*0.76/1.10,292,309*0.34/1.10,8),MINT)
			draw_rect(Rect2(190+309*0.873/1.10,292,309*0.144/1.10,8),GOLD)
			draw_rect(Rect2(188+309*progress/1.10,288,4,16),Color.WHITE)
	elif mode=="ready":
		_box(Rect2(104,281,432,29),DARK)
		_line("공이 돌아오면 초록 칸에서 Space    ·    금빛은 스매시!",Vector2(106,301),428,14,GOLD)
	elif mode=="point":
		_box(Rect2(183,281,274,28),DARK)
		_line(_msg+"    ·    다음 서브를 넣으세요",Vector2(187,301),266,14,GOLD)
	elif mode=="done":
		_box(Rect2(133,141,374,78),DARK)
		_line("승리!" if points==TARGET else "아쉬운 패배",Vector2(141,172),358,22,GOLD)
		_line("최장 랠리 %d회    ·    20분 경과    ·    기력 +%d"%[longest,recovery],Vector2(140,201),362,14,PALE)
		button="Enter   돌아가기"
		help="오늘 첫 여가 보상은 하루 한 번이에요."
	elif mode=="late":
		_box(Rect2(115,144,410,55),DARK)
		_line("오늘 경기는 여기까지예요. 다음에 또 만나요!",Vector2(120,177),400,15,GOLD)
		help="새벽 2시 전에 경기를 마칠 시간이 필요해요."
		button="Enter   돌아가기"
	draw_rect(Rect2(0,312,640,48),DARK)
	_line(help,Vector2(17,341),280 if mode=="done" else 409,13,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	if mode=="done":
		_box(RETRY,Color("356661"))
		_line("R   다시 하기",Vector2(311,341),114,13)
	_box(PLAY,GOLD)
	_line(button,Vector2(439,342),183,15,DARK)
