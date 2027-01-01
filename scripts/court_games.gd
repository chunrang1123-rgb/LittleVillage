extends Control
## Ping-pong is continuous paddle tracking. Badminton combines footwork
## with a queued tactical shot. Neither requires a timed button press.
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
const LANES:=[0.38,-0.71,0.62,-0.35,0.81,-0.68,0.31,0.55,-0.83]
const BAT_REACH:=0.17
const SHUTTLE_REACH:=0.23
const NONE:=0
const CLEAR:=1
const DROP:=2
const CLEAR_BOX:=Rect2(310,319,150,34)
const DROP_BOX:=Rect2(468,319,156,34)
var league:=preload("res://scripts/sports_hall.gd").new()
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
var _shot:=NONE
var _tilt:=0.0
var _walk_to:Variant=null
var _depth:=0.45
var _depth_origin:=0.45
var _depth_goal:=0.45
var _miss:=""
var _drop:=false
var _fast:=false
var _runner:=[0.0,0.0]
var _stride:=[0.0,0.0]
var _swing:=[0.0,0.0]
var _side:=[1.0,-1.0]
var _freeze:=0.0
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
		_walk_to=null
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
	league.setup(_farm,site)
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
	_held.clear()
	_aim=0
	_shot=NONE
	_tilt=0
	_walk_to=null
	_depth=0.45
	_depth_origin=0.45
	_depth_goal=0.45
	_miss=""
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
	league.finish(points==TARGET)
	_farm.tick(COST/_farm.GAME_MINUTES_PER_SECOND)
	if _farm.travel.leisure_day!=_farm.day:
		var before:int=_farm.vitals.stamina
		_farm.vitals.recover(BONUS,0,0)
		recovery=_farm.vitals.stamina-before
		if recovery>0:_farm.travel.leisure_day=_farm.day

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

func _angle()->float:
	# Both the face angle and which edge of the blade touches the ball
	# determine the return. A square hit carries a little incoming momentum.
	var offset:=clampf((_goal-float(_runner[NEAR]))/BAT_REACH,-1,1)
	return clampf(0.82*_tilt+0.48*offset+0.12*(_goal-_origin),-0.92,0.92)

func _strike(who:int,perfect:bool)->void:
	var serve:=rally==0
	var angle:=_angle()
	_effect=_ball(progress) if not serve else _contact(NEAR,0.0)
	_recent=0.3
	_freeze=0.053 if perfect else 0.034
	_swing[who]=0.28
	_tone(1 if site==PING else 2)
	rally+=1
	longest=maxi(longest,rally)
	receiving=1-who
	_origin=_goal
	_bounce=false
	_fast=perfect and not serve and site==PING
	var series:int=_day+score[0]+score[1]*3+int(rally/2)+_round
	if who==NEAR:
		_drop=site==SHUTTLE and not serve and _shot==DROP
		_shot=NONE
		_msg="서브!" if serve else "드롭!" if _drop else "클리어!" if site==SHUTTLE else "강타!" if perfect else "반격!"
		if serve:
			_goal=0.27 if series%2 else -0.27
			_duration=0.85 if site==PING else 1.0
			_depth_goal=0.42
		elif site==PING:
			_goal=angle
			_duration=0.63 if _fast else 0.81
		else:
			# Clears send the opponent backwards, drops to the forecourt.
			# Alternating the two stretches the opponent along the court.
			_goal=clampf(-0.64*_origin,-0.6,0.6)
			_depth_goal=1.0 if _drop else 0.0
			_duration=0.83 if _drop else 1.30
	else:
		_drop=false
		_depth_origin=_depth
		_goal=LANES[series%LANES.size()]
		_msg="돌아와요!"
		_duration=maxf(0.80 if site==PING else 1.19,(1.17 if site==PING else 1.65)-0.04*rally)
		_fast=site==SHUTTLE and rally>=4 and series%3==0
		if _fast:_duration*=0.91
		# Beginners have more time to read the landing marker.
		if league.active:_duration*=[1.19,1.05,1.0,0.94,0.88][league.level]
	_side[FAR]=1.0 if _goal>=_runner[FAR] else -1.0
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
	queue_redraw()

func _move_near(x:float)->void:
	var old:float=_runner[NEAR]
	_runner[NEAR]=clampf(x,-1,1)
	_stride[NEAR]+=absf(old-_runner[NEAR])*12

func _reach()->float:
	return (BAT_REACH if site==PING else SHUTTLE_REACH)*(1.2 if league.gear else 1.0)

func _ready_to_hit()->bool:
	return absf(_goal-_runner[NEAR])<=_reach()

func _advance(dt:float)->void:
	_clock+=dt
	_recent=maxf(0,_recent-dt)
	for i in 2:_swing[i]=maxf(0,_swing[i]-dt)
	if mode!="play":return
	# No automatic movement towards the incoming ball. The player's bat
	# follows the mouse. Badminton movement always has a foot speed limit.
	if _aim!=0:
		_move_near(float(_runner[NEAR])+_aim*dt*(2.08 if site==PING else 1.92))
	elif _walk_to!=null:
		_move_near(move_toward(_runner[NEAR],float(_walk_to),1.92*dt))
	if _freeze>0:
		_freeze=maxf(0,_freeze-dt)
		return
	progress=minf(1,progress+dt/_duration)
	if receiving==FAR:
		if progress>0.14:
			var prior:float=_runner[FAR]
			var pace:float=[0.86,0.93,1.0,1.09,1.18][league.level] if league.active else 1.0
			var speed:=maxf(0.6,1.58-0.07*rally)*pace
			_runner[FAR]=move_toward(prior,_goal,dt*speed)
			_stride[FAR]+=absf(prior-_runner[FAR])*12.0
			if site==SHUTTLE:
				var previous:=_depth
				_depth=move_toward(_depth,_depth_goal,dt*maxf(0.51,0.80-0.017*rally)*pace)
				_stride[FAR]+=absf(previous-_depth)*8
	else:
		_runner[FAR]=move_toward(_runner[FAR],0.0,dt*0.32)
		_depth=move_toward(_depth,0.45,dt*0.106)
	if site==PING and not _bounce and progress>=0.68:
		_bounce=true
		_tone(0)
	if progress<1:return
	if receiving==NEAR:
		if not _ready_to_hit():
			_miss="공이 라켓 옆으로 빠졌어요" if site==PING else "셔틀콕까지 한 발 더!"
			_point(FAR)
		elif site==SHUTTLE and _shot==NONE:
			_miss="Z나 X로 샷을 골라 주세요"
			_point(FAR)
		else:
			_strike(NEAR,site==PING and absf(_goal-_runner[NEAR])<BAT_REACH*0.56)
	elif absf(_runner[FAR]-_goal) < 0.175 and (site==PING or absf(_depth-_depth_goal)<0.20):
		_strike(FAR,false)
	else:
		_point(NEAR)

func _process(delta:float)->void:
	if not visible or _away or delta<=0.0 or not is_finite(delta): return
	var left:=minf(delta,0.16)
	while left>0.00001:
		var dt:=minf(1.0/90.0,left)
		_advance(dt)
		left-=dt
	queue_redraw()

func _choose_shot(which:int)->void:
	if _shot!=which:_tone(0)
	_shot=which
	queue_redraw()

func _input(event:InputEvent)->void:
	if not is_visible_in_tree():return
	if mode=="ready" and not _away and league.handle(self,event):return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.echo or _away:return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D] and mode=="play":
			_held[k]=event.pressed
			_aim=int(_held.get(KEY_RIGHT,false) or _held.get(KEY_D,false))-int(_held.get(KEY_LEFT,false) or _held.get(KEY_A,false))
			_walk_to=null
		if not event.pressed:return
		if k==KEY_ESCAPE:close_view()
		elif k==KEY_R and mode=="done":
			_round+=1
			_reset()
		elif mode=="play":
			if site==PING:
				if k in [KEY_UP,KEY_W]:_tilt=-1.0
				elif k in [KEY_DOWN,KEY_S]:_tilt=1.0
				elif k==KEY_SPACE:_tilt=0
			elif k==KEY_Z:_choose_shot(CLEAR)
			elif k==KEY_X:_choose_shot(DROP)
		elif k in [KEY_E,KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_main()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		if _away:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.double_click
		if click and EXIT.has_point(p):
			close_view()
			return
		if mode=="play":
			if site==PING and p.y>=35 and p.y<=311 and (click or event is InputEventMouseMotion):
				_move_near((p.x-320)/151.0)
				_tilt=clampf((p.y-220)/50.0,-1,1)
				_held.clear()
				_aim=0
				queue_redraw()
			elif click and site==SHUTTLE:
				if CLEAR_BOX.has_point(p):_choose_shot(CLEAR)
				elif DROP_BOX.has_point(p):_choose_shot(DROP)
				elif p.y>=35 and p.y<=311:
					_walk_to=clampf((p.x-320)/151.0,-1,1)
					_held.clear()
					_aim=0
		elif mode=="done" and click and RETRY.has_point(p):
			_round+=1
			_reset()
		elif click and (PLAY.has_point(p) or (p.y>42 and p.y<310 and mode in ["ready","point"])):_main()

func _contact(side:int,x:float)->Vector2:
	var near:=side==NEAR
	var width:=151.0 if near else 110.0
	var y:=230.0 if near else 129.0
	if site==SHUTTLE:
		y=211.0 if near else 79.0+(_depth_goal if receiving==FAR else _depth_origin)*49.0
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
		var height:=29.0 if _fast else 52.0 if _drop else 85.0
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
	var y:=276.0 if me and table else 150.0 if table else 287.0 if me else 126.0+_depth*49
	var sx:float=_side[i]
	if me:sx=1.0
	var s:=1.13 if me else 0.88
	var x:float=320.0+_runner[i]*(151 if me else 110)-sx*17
	var swing:=float(_swing[i])/0.28
	var lift:=sin(swing*PI)*(1.8 if table else 10.0)
	var stride:=sin(float(_stride[i])) if mode=="play" else 0.0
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
	if table:
		tilt=-1.50+0.42*(_tilt if me else 0.0)+0.8*swing
	else:
		tilt=-1.57+1.15*swing
		if me and _shot==CLEAR:tilt-=0.21
		if me and _shot==DROP:tilt+=0.4
	var tip:=hand+Vector2.from_angle(tilt)*(17 if table else 27)
	_limb(hand,tip,GOLD if me and league.gear else Color("c49169") if table else PALE,3 if me and league.gear else 2)
	if table:
		draw_circle(tip,8,INK)
		draw_circle(tip,6.5,GOLD if me and league.gear else RED if me else Color("244159"))
		var angle:=_tilt if me else 0.0
		draw_line(tip+Vector2(-5,-angle*4),tip+Vector2(5,angle*4),PALE,1.5)
	else:
		draw_circle(tip,10,Color("ffffff72"))
		draw_arc(tip,10,0,TAU,21,INK,3)
		draw_arc(tip,10,0,TAU,21,GOLD,3.2 if me and league.gear else 1.4)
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
	if _recent>0.0:
		var radius:float=7+(0.32-_recent)*68
		for i in 8:
			var ray:=Vector2.from_angle(i*TAU/8)
			draw_line(_effect+ray*radius,_effect+ray*(radius+7),Color(1,0.9,0.45,_recent/0.32),2)

func _guide()->void:
	var ping:=site==PING
	var mine:=receiving==NEAR
	var on_target:=_ready_to_hit()
	var focus:=MINT if on_target else GOLD
	var impact:=_contact(NEAR,_goal)
	var runner_x:=_contact(NEAR,_runner[NEAR]).x
	var landing_y:=237.0 if ping else 281.0
	if mine:
		var radius:=11.0+3*sin(_clock*7)
		var stop:=Vector2(impact.x,landing_y)
		if not ping:
			# Circle on the floor is where the shuttle will intersect the
			# player's reach, with a dotted line up to the strike height.
			for y in range(218,int(landing_y)-10,7): draw_rect(Rect2(impact.x-1,y,2,4),Color(focus,0.78))
			draw_arc(impact,8+2*cos(_clock*7),0,TAU,32,focus,1.4)
		draw_set_transform(stop,0,Vector2(1,0.43))
		draw_circle(Vector2.ZERO,radius+4,Color(focus,0.22))
		draw_arc(Vector2.ZERO,radius,0,TAU,32,focus,2.4)
		draw_set_transform(Vector2.ZERO)
		if not on_target:
			var arrow:=signf(impact.x-runner_x)
			var o:=Vector2(runner_x+arrow*27,landing_y)
			for j in 2:
				var tip:=o+Vector2((j*8+fposmod(10*_clock,6.0))*arrow,0)
				draw_line(tip-Vector2(5*arrow,5),tip,GOLD,2)
				draw_line(tip-Vector2(5*arrow,-5),tip,GOLD,2)
	if ping:
		var reach:=_reach()*151
		var col:=focus if mine else PALE
		_box(Rect2(runner_x-reach,247,reach*2,5),INK,2)
		_box(Rect2(runner_x-reach+1,248,reach*2-2,3),col,2)
		if mine and on_target:
			var dest:=_floor_point(_angle(),0.15,true)
			draw_arc(dest,9,0,TAU,28,GOLD,2)
			draw_circle(dest,3,GOLD)
	elif _walk_to!=null:
		draw_circle(Vector2(320+151*float(_walk_to),291),3.6,PALE)

func _instructions()->void:
	if site==PING:
		_line("마우스 좌우로 받기   ·   위로 기울이면 왼쪽, 아래로 기울이면 오른쪽",Vector2(13,333),452,14,PALE,HORIZONTAL_ALIGNMENT_LEFT)
		_line("키보드   ← → 이동     ↑ ↓ 각도     Space 정면",Vector2(13,352),452,12,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		var side:="왼쪽" if _tilt< -0.25 else "오른쪽" if _tilt>0.25 else "정면"
		_box(Rect2(475,320,150,32),Color("314b5f"))
		var target:=Vector2(500,336)
		draw_line(target+Vector2(-11,-11*_tilt),target+Vector2(11,11*_tilt),MINT,4)
		draw_circle(target,2.2,PALE)
		_line("각도   "+side,Vector2(519,341),96,13,MINT)
	else:
		_line("← → 또는 코트 클릭으로 이동",Vector2(11,333),302,14,PALE,HORIZONTAL_ALIGNMENT_LEFT)
		_line("동그라미까지 가서 샷을 미리 골라요",Vector2(11,352),305,13,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
		for choice in [CLEAR,DROP]:
			var box:=CLEAR_BOX if choice==CLEAR else DROP_BOX
			_box(box,MINT if _shot==choice else Color("435c69"))
			_line("Z   멀리 클리어" if choice==CLEAR else "X   짧게 드롭",box.position+Vector2(0,22),int(box.size.x),14,DARK if _shot==choice else PALE)

func _draw()->void:
	if not visible or _farm==null: return
	_hall()
	_player(FAR)
	if site==PING: _table()
	_net()
	if mode=="play":_guide()
	_player(NEAR)
	if mode=="play": _object()
	draw_rect(Rect2(0,0,640,35),DARK)
	_line("솔내 체육관   ·   "+("탁구" if site==PING else "배드민턴"),Vector2(13,24),184,15,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	_line("나  %d  :  %d  "%score+(league.rival if league.active else "이웃"),Vector2(194,24),219,14 if league.active else 19,GOLD)
	_line("랠리  %d"%rally,Vector2(420,23),92,14,MINT)
	_box(EXIT,Color("385361"))
	_line("Esc   나가기",Vector2(538,23),89,12)
	var button:="Enter   서브"
	var help:="먼저 3점을 내면 승리    ·    한 경기 20분    ·    첫 여가 기력 +6"
	if mode=="play":
		var txt:=_msg
		var tone:=GOLD
		if receiving==NEAR:
			if not _ready_to_hit():txt="표시한 곳으로 이동"
			elif site==PING:
				txt="라켓 위치 좋아요!"
				tone=MINT
			elif _shot==NONE:txt="Z 또는 X 선택"
			else:
				tone=MINT
				txt="클리어 준비" if _shot==CLEAR else "드롭 준비"
		_box(Rect2(225,43,190,33),DARK)
		_line(txt,Vector2(227,65),186,15,tone)
	elif mode=="ready":
		_box(Rect2(68,280,504,30),DARK)
		var intro:="마우스로 공을 따라가세요. 라켓에 닿으면 자동으로 튕겨요." if site==PING else "← → 로 이동하고 Z로 멀리 보내거나 X로 짧게 넘기세요."
		_line(intro,Vector2(70,300),500,14,GOLD)
	elif mode=="point":
		_box(Rect2(129,281,382,29),DARK)
		_line(_msg+"   ·   "+("다음 서브를 넣으세요" if _miss=="" else _miss),Vector2(131,301),378,14,GOLD)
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
	if mode=="play":
		_instructions()
		return
	_line(help,Vector2(17,341),280 if mode=="done" else 409,13,PALE,HORIZONTAL_ALIGNMENT_LEFT)
	if mode=="done":
		_box(RETRY,Color("356661"))
		_line("R   다시 하기",Vector2(311,341),114,13)
	_box(PLAY,GOLD)
	_line(button,Vector2(439,342),183,15,DARK)
	if mode in ["ready","done"]:league.draw(self,mode=="done")
