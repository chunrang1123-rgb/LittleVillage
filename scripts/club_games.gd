extends "res://scripts/leisure.gd"
## Casual games for the indoor gym and billiards club. Timing, energy rewards,
## replay and focus handling all follow the same contract as the culture street.
const BOWL:=8
const CAROM:=9
var league:=preload("res://scripts/sports_hall.gd").new()

func _finish()->void:
	if mode!="play":return
	super._finish()
	if mode=="done":league.finish(points>=league.target)

func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i not in [BOWL,CAROM]: return
	_farm=farm
	site=i
	_listen=sound_on
	_round=0
	_reset()
	show()

# The bowling lane projects the simulation in depth. The carom cloth uses a
# choice of a plan view or an angled table, both using the same physics.
const CAM:=Rect2(11,4,121,26)
var angled:=false

func table_camera()->Transform2D:
	if site!=CAROM or not angled:return Transform2D.IDENTITY
	var center:=CLOTH.get_center()
	var projection:=Transform2D(Vector2(0.89,0.145),Vector2(-0.40,0.635),Vector2.ZERO)
	projection.origin=center-projection*center
	return projection

const STEP:=1.0/120.0
const CLOTH:=Rect2(61,91,518,185)
const BALL:=9.0
const LINE:=440.0
const HALF:=66.0
const LAPS:=3
const SHOTS:=5
var bodies:Array[Vector2]=[]
var velocity:Array[Vector2]=[]
var rolling:=false
var heading:=0.0
var lane_x:=0.0
var power:=0.0
var scorecard:Array[int]=[]
var _standing:Dictionary={}
var _contacts:Dictionary={}
var _turn:=0
var _flight:=0.0
var _accum:=0.0
var _gutter:=false
var _burst:=0.0
var _where:=Vector2.ZERO
var _motion:Array[Vector2]=[]
var _clack:=0.0
var _message:=""

func _reset()->void:
	super._reset()
	league.setup(_farm,site)
	angled=site==CAROM and league.level>=2
	_cancel_drag()
	_celebrate=0
	_impact=0
	_turn=0
	lane_x=0
	scorecard.clear()
	_message=""
	_rack()

func _add(p:Vector2)->void:
	bodies.append(p)
	velocity.append(Vector2.ZERO)

func _rack()->void:
	bodies.clear()
	velocity.clear()
	_standing.clear()
	_contacts.clear()
	_motion.clear()
	heading=0
	rolling=false
	_burst=0
	_clack=0
	_flight=0
	_accum=0
	_gutter=false
	if site==BOWL:
		# Later frames start on the outside marks. Line up a fresh delivery.
		lane_x=float([0,-39,45][progress])*(1.0 if _round%2==0 else -1.0)
		_add(Vector2(lane_x,LINE))
		for rank in 4:
			for j in 4-rank:
				_add(Vector2((j-(3-rank)*0.5)*23,57+rank*21))
				_standing[bodies.size()-1]=true
	else:
		var flip:=1 if (_day+_round+points)%2 else -1
		# Later drills turn the two-target shot around the midpoint.
		var angle:float=[0.0,-0.11,0.15,-0.19,0.21][mini(progress,4)] if league.level>=2 else 0.0
		var axis:=Vector2(302,182)
		for original in [Vector2(165,182),Vector2(315,182+flip*12),Vector2(390,182-flip*48)]:
			_add(axis+(original-axis).rotated(angle))
	power=0.62
	spin=0

# Bowling projects a forward sweep onto the deck. A bowed stroke sends the
# ball wide before the hook. In billiards, fixing an aim and drawing the cue
# are independent. Neither shot depends on an oscillating timer.
const PIN_Y:=120.0
const APPROACH:=LINE-PIN_Y
const HOOK:=27.0
const SWIPE_MIN:=32.0
const PULL_MAX:=118.0
var dragging:=false
var spin:=0.0
var _curve_live:=false
var _hold_aim:=false
var _prev_aim:=0.0
var _prev_power:=0.0
var _prev_spin:=0.0
var _origin:=Vector2.ZERO
var _hand:=Vector2.ZERO
var _pressure:=0.0
var _started_at:=0.0
var _trace:=PackedVector2Array()
var _celebrate:=0.0
var _impact:=0.0

func _notification(what:int)->void:
	super._notification(what)
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel_drag()

func close_view()->void:
	_cancel_drag()
	super.close_view()

func _cancel_drag()->void:
	if dragging:
		heading=_prev_aim
		power=_prev_power
		spin=_prev_spin
	dragging=false
	_pressure=0.0
	_trace.clear()

func _main()->void:
	if mode!="play":
		super._main()
		return
	if rolling or dragging:return
	rolling=true
	_curve_live=site==BOWL
	_gutter=false
	_accum=0
	_flight=0
	_contacts.clear()
	_motion.clear()
	_message=""
	_flash=0
	_celebrate=0
	_impact=0.14
	var direction:=Vector2.UP if site==BOWL else Vector2.RIGHT
	var speed:=lerpf(252,602,power) if site==BOWL else lerpf(98,680,power)
	velocity[0]=direction.rotated(heading)*speed
	_play(0,true)
	queue_redraw()

func _lane_point(s:float)->Vector2:
	return Vector2(lane_x+APPROACH*tan(heading)*s+4.0*s*(1.0-s)*HOOK*spin,LINE-APPROACH*s)

func _start_drag(p:Vector2)->void:
	if dragging or rolling:return
	if site==BOWL:
		if p.distance_to(_project(bodies[0]))>37:
			_feedback("파란 공을 잡고 핀까지 위로 밀어 주세요.",false)
			_message=_note
			return
	elif not CLOTH.grow(13).has_point(p):return
	_prev_aim=heading
	_prev_power=power
	_prev_spin=spin
	_origin=p
	_hand=p
	_started_at=elapsed
	_trace=PackedVector2Array([p])
	_hold_aim=p.distance_to(bodies[0])>22.0
	if site==CAROM and _hold_aim:heading=(p-bodies[0]).angle()
	dragging=true
	_pressure=0
	power=0
	spin=0
	_flash=0

func _drag(p:Vector2)->void:
	_hand=p
	var diff:=p-_origin
	if site==CAROM:
		if _hold_aim:
			# Moving perpendicular to a locked cue cannot add power.
			_pressure=maxf(0.0,-diff.dot(Vector2.from_angle(heading)))
		else:
			_pressure=diff.length()
			if _pressure>1:heading=(-diff).angle()
		power=clampf(_pressure/PULL_MAX,0,1)
		return
	_pressure=maxf(0.0,-diff.y)
	if _pressure<=0.0:
		power=0
		return
	if p.distance_to(_trace[-1])>=2:
		_trace.append(p)
		if _trace.size()>160:_trace.remove_at(1)
	var at:=_project(bodies[0])+diff
	var depth:=clampf((at.y-80)*2.5,0,LINE-2)
	var x:=(at.x-320.0)/_scale_at(depth)
	heading=clampf(atan2(x-lane_x,LINE-depth),-0.30,0.30)
	var bend:=0.0
	for point in _trace:
		var t:=(_origin.y-point.y)/_pressure
		if t<0.15 or t>0.85:continue
		var offset:=point.x-lerpf(_origin.x,p.x,t)
		if absf(offset)>absf(bend):bend=offset
	spin=signf(bend)*clampf((absf(bend)-3.0)/32.0,0.0,1.0)
	var speed:=_pressure/maxf(0.08,elapsed-_started_at)
	power=clampf(0.60*_pressure/136.0+0.40*speed/320.0,0.0,1.0)

func _release(p:Vector2)->void:
	if not dragging:return
	_drag(p)
	if _pressure<(SWIPE_MIN if site==BOWL else 8.0):
		_cancel_drag()
		_message="공을 위로 길게 밀어 보세요." if site==BOWL else "판 위에서 누른 채 큐를 뒤로 당겨 보세요."
		_flash=1.9
		return
	dragging=false
	_trace.clear()
	_main()

func _keys(k:int,e:InputEventKey)->void:
	if k==KEY_ESCAPE:
		if dragging:_cancel_drag()
		else:close_view()
		return
	if rolling or dragging:return
	if k==KEY_V and site==CAROM and not e.echo:
		angled=not angled
		return
	if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not e.echo:
		_main()
		return
	if k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
		var side:float=-1 if k in [KEY_A,KEY_LEFT] else 1
		if site==BOWL:heading=clampf(heading+side*0.015,-0.30,0.30)
		else:heading=wrapf(heading+deg_to_rad(side*(0.25 if e.shift_pressed else 1.0)),-PI,PI)
	if k in [KEY_UP,KEY_DOWN]:
		var step:float=1.0 if k==KEY_UP else -1.0
		power=clampf(power+step*0.05,0.0,1.0)
	if site==BOWL:
		if k in [KEY_Q,KEY_E]:spin=clampf(spin+(-0.10 if k==KEY_Q else 0.10),-1.0,1.0)
		if k in [KEY_Z,KEY_X]:
			lane_x=clampf(lane_x+(-6.0 if k==KEY_Z else 6.0),-48,48)
			bodies[0].x=lane_x

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _away:return
	if mode=="ready" and league.handle(self,event):return
	if mode!="play":
		super._input(event)
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not _away and event.pressed:_keys(event.physical_keycode if event.physical_keycode else event.keycode,event)
		queue_redraw()
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		if _away:return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		if not p.is_finite():return
		var on_table:=table_camera().affine_inverse()*p
		if event is InputEventMouseButton:
			if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:_cancel_drag()
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if not event.pressed:_release(on_table)
				elif not event.double_click:
					if EXIT.has_point(p):close_view()
					elif PLAY.has_point(p):_main()
					elif site==CAROM and CAM.has_point(p) and not dragging and not rolling:angled=not angled
					else:_start_drag(on_table)
			elif not dragging and not rolling and event.pressed:
				if event.button_index==MOUSE_BUTTON_WHEEL_UP:power=clampf(power+0.05,0.0,1.0)
				if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:power=clampf(power-0.05,0.0,1.0)
		elif event is InputEventMouseMotion and not rolling:
			if dragging:_drag(on_table)
			elif site==CAROM and CLOTH.has_point(on_table) and on_table.distance_to(bodies[0])>22:heading=(on_table-bodies[0]).angle()
		queue_redraw()

func _process(delta:float)->void:
	if not visible or _away or mode not in ["play","done"]:return
	var dt:=minf(delta,0.12)
	_celebrate=maxf(_celebrate-dt,0)
	if mode=="done":
		if _flash>0:
			_flash=maxf(_flash-dt,0)
			queue_redraw()
		return
	elapsed+=dt
	_burst=maxf(_burst-dt,0)
	_impact=maxf(_impact-dt,0)
	_flash=maxf(_flash-dt,0)
	if rolling:
		_accum+=dt
		while rolling and _accum>=STEP:
			_accum-=STEP
			_step()
	queue_redraw()

func _step()->void:
	_flight+=STEP
	_clack=maxf(0.0,_clack-STEP)
	var bowling:=site==BOWL
	var active:=false
	for i in bodies.size():
		var v:=velocity[i]
		if v==Vector2.ZERO: continue
		var p:=bodies[i]+v*STEP
		if bowling:
			if i==0 and _curve_live:
				var s:float=(LINE-p.y)/APPROACH
				p.x=_lane_point(s).x
				v.x=-v.y*(tan(heading)+4.0*(1.0-2.0*s)*HOOK*spin/APPROACH)
			if i==0 and (_gutter or (absf(p.x)>HALF and p.y>120)):
				_curve_live=false
				_gutter=true
				p.x=signf(p.x)*(HALF+8)
				v.x=0
			if p.y<8 or absf(p.x)>120: v=Vector2.ZERO
			else: v=v.move_toward(Vector2.ZERO,(53.0 if i==0 else 345.0)*STEP)
		else:
			var contact:=p.clamp(CLOTH.position+Vector2.ONE*BALL,CLOTH.end-Vector2.ONE*BALL)
			if p.x!=contact.x: v.x=-v.x*0.90
			if p.y!=contact.y: v.y=-v.y*0.90
			p=contact
			v=v.move_toward(Vector2.ZERO,144.0*STEP)
		velocity[i]=v
		bodies[i]=p
		active=active or v!=Vector2.ZERO
	for i in bodies.size():
		if bowling and ((i==0 and _gutter) or bodies[i].y<8): continue
		for j in range(i+1,bodies.size()):
			if bowling and bodies[j].y<8: continue
			var distance:=bodies[i].distance_squared_to(bodies[j])
			var span:=(20.0 if i==0 else 16.0) if bowling else 2.0*BALL
			if distance>=span*span: continue
			var normal:=bodies[i].direction_to(bodies[j])
			if normal==Vector2.ZERO: normal=Vector2.RIGHT
			var speed:=(velocity[i]-velocity[j]).dot(normal)
			var ratio:=0.22 if bowling and i==0 else 0.5
			var overlap:=span-sqrt(distance)
			bodies[i]-=normal*overlap*ratio
			bodies[j]+=normal*overlap*(1.0-ratio)
			if speed<=0: continue
			var impulse:=normal*speed*(1.65 if bowling else 1.96)
			velocity[i]-=impulse*ratio
			velocity[j]+=impulse*(1.0-ratio)
			if bowling and i==0:_curve_live=false
			if bowling and speed>23:
				_standing.erase(i)
				_standing.erase(j)
			elif not bowling and i==0:
				_contacts[j]=true
			if speed>25:
				_burst=0.17
				_where=(bodies[i]+bodies[j])*0.5
				if _clack<=0.0:
					_clack=0.09
					_play(1 if bowling else 2,true)
	if _motion.is_empty() or bodies[0].distance_to(_motion[-1])>3:
		_motion.append(bodies[0])
		if _motion.size()>10: _motion.pop_front()
	if not active or _flight>5: _settle()

func _settle()->void:
	rolling=false
	_motion.clear()
	velocity.fill(Vector2.ZERO)
	_flash=1.5
	_burst=0.0
	if site==BOWL:
		var count:=bodies.size()-1-_standing.size()
		points+=count
		var clear:=_standing.is_empty()
		_message="스트라이크!" if clear and _turn==0 else "스페어!" if clear else "홈에 빠졌어요" if _gutter else "%d핀 성공"%count if count>0 else "핀을 비껴갔어요"
		if clear and _turn==0:_celebrate=1.35
		if clear or _turn==1:
			scorecard.append(10-_standing.size())
			progress+=1
			_turn=0
			lane_x=0.0
			if progress>=LAPS:
				_finish()
				return
			_rack()
		else:
			_turn=1
			# Carry just the standing deck into the second delivery.
			var standing:Array[Vector2]=[]
			for k in _standing: standing.append(bodies[k])
			bodies.clear()
			velocity.clear()
			_standing.clear()
			_add(Vector2(lane_x,LINE))
			for p in standing:
				_add(p)
				_standing[bodies.size()-1]=true
	else:
		var ok:=_contacts.size()==2
		progress+=1
		if ok: points+=1
		scorecard.append(1 if ok else 0)
		_message="두 공을 모두 맞혔어요!" if ok else "한 공만 맞았어요" if not _contacts.is_empty() else "빗나갔어요"
		if progress>=SHOTS:
			_finish()
			return
		if ok: _rack()
		else:
			heading=bodies[0].direction_to(bodies[1]).angle()
			_contacts.clear()
	power=0.62
	spin=0.0
	_play(5 if points>0 else 0)

func _scale_at(depth:float)->float:
	return 0.97+depth*0.0024

func _project(p:Vector2)->Vector2:
	return Vector2(320+p.x*_scale_at(p.y),80+0.4*p.y)

func _draw()->void:
	if not visible or _farm==null:return
	_paint_match()
	if mode in ["ready","done"]:league.draw(self,mode=="done")

func _paint_match()->void:
	if not visible or _farm==null or bodies.is_empty(): return
	var bowling:=site==BOWL
	var tone:=Color("594177") if bowling else Color("205961")
	draw_rect(Rect2(0,0,640,360),Color("131c2c"))
	draw_rect(Rect2(0,0,640,34),tone)
	draw_rect(Rect2(0,33,640,2),GOLD)
	if site==CAROM and mode=="play":
		_button(CAM,"V   위에서 보기" if angled else "V   사선 보기",Color("335069"),CREAM)
	else:_text("솔내 실내체육관" if bowling else "한판 당구장",16,23,118,15,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	var heading_text:="볼링  ·  3프레임 핀 많이 쓰러뜨리기" if bowling else "당구  ·  흰 공으로 두 공 맞히기"
	if mode=="play" and league.active:heading_text=league.badge+"   ·   "+league.rival+"   /   "+league.goal()
	_text(heading_text,136,23,379,15,Color.WHITE)
	_button(EXIT,"Esc  나가기",tone.darkened(0.3),CREAM)
	if bowling:
		_lane()
		if _celebrate>0:_strike_effect()
	else: _table()
	if _impact>0.0:
		var center:=_project(Vector2(lane_x,LINE)) if bowling else table_camera()*bodies[0]
		draw_arc(center,12+22*(1-_impact/0.14),-PI,PI,30,Color(MINT,_impact/0.14),1.8)
	if _burst>0:
		var center:=_project(_where) if bowling else table_camera()*_where
		for i in 7:
			var v:=Vector2.from_angle(i*TAU/7)
			draw_line(center+v*8,center+v*(8+_burst*65),GOLD,2)
	if mode=="ready" or mode=="late":
		_box(Rect2(20,257,600,46),Color("152335f7"))
		var hint:="파란 공을 잡아 핀 쪽으로 밀고 놓으세요. 휘어 밀면 공도 휘어요." if bowling else "흰 공을 뒤로 당겼다 놓으세요. 빨간 공과 노란 공을 모두 맞히면 성공!"
		_text(hint if mode=="ready" else "두 시 전에 마치기 어려워요. 내일 다시 만나요.",26,285,588,14,CREAM)
		var fresh:bool=_farm.travel.leisure_day!=_farm.day
		_text("마치면 20분 경과   ·   "+("오늘 첫 여가  기력 +6" if fresh else "오늘은 이미 기력을 채웠어요") if mode=="ready" else "취침 시간에 가까워졌어요.",15,340,400,13,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(PLAY,"Enter  시작" if mode=="ready" else "Enter  돌아가기",GOLD,INK)
	elif mode=="done":
		var result:="세 프레임 합계    %d / 30 핀"%points if bowling else "다섯 번 중    %d번 성공"%points
		_box(Rect2(20,257,600,46),Color("152335f7"))
		_text(result+"      ·      "+_message,26,285,588,16,GOLD)
		_text("20분 경과    ·    기력 +%d"%recovery,15,340,245,14,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(Rect2(272,319,135,32),"R  한 번 더",tone.lightened(0.1),CREAM)
		_button(PLAY,"Enter  돌아가기",GOLD,INK)
	else:
		var hint:="공을 위로 밀기   ·   ← → 조준   ↑ ↓ 힘   Q E 훅   Z X 위치" if bowling else "조준 후 누르고 당기기   ·   ← → 각도   Shift 정밀   ↑ ↓ 힘"
		if dragging:
			hint="길고 빠르게 밀면 더 세게 굴러요.   ·   우클릭 취소" if bowling else ("각도 고정   ·   뒤로 당겨 힘 조절   ·   우클릭 취소" if _hold_aim else "당기는 반대 방향으로 나가요.   ·   우클릭 취소")
		elif rolling:
			hint=("레인 바깥으로 빠졌어요." if _gutter else "넘어진 핀  %d개"%(10-_standing.size())) if bowling else ("두 공 모두 적중!" if _contacts.size()==2 else "맞힌 공   %d / 2"%_contacts.size())
		if _flash>0: hint=_message
		_text(hint,17,340,397,14,GOLD if _flash>0 else CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(PLAY,"굴러가는 중" if rolling else "놓아 던지기" if dragging and bowling else "놓아서 치기" if dragging else ("Space  던지기" if bowling else "Space  치기"),tone if rolling else GOLD,CREAM if rolling else INK)

func _quad(a:Vector2,b:Vector2,c:Vector2,d:Vector2,col:Color)->void:
	draw_colored_polygon(PackedVector2Array([a,b,c,d]),col)

func _orb(p:Vector2,r:float,col:Color)->void:
	draw_circle(p+Vector2(2,3),r,Color("101c2959"))
	draw_circle(p,r+0.7,col.darkened(0.6))
	draw_circle(p,r,col.darkened(0.32))
	draw_circle(p-Vector2(0.09,0.13)*r,r*0.84,col)
	draw_circle(p-Vector2(0.19,0.22)*r,r*0.54,col.lightened(0.14))
	draw_circle(p-Vector2(0.32,0.42)*r,r*0.19,Color("ffffffdf"))

func _meter_bar(r:Rect2)->void:
	_box(r,Color("131c2c"))
	_box(Rect2(r.position,Vector2(maxf(power*r.size.x,2),r.size.y)),MINT if power<0.72 else GOLD)
	for i in range(1,5):
		var mark:=r.position.x+i*0.2*r.size.x
		draw_rect(Rect2(mark,r.position.y,1,r.size.y),Color("19293476"))

func _deck(x:float,y:float,w:float,h:float,col:Color)->void:
	_quad(_project(Vector2(x,y)),_project(Vector2(x+w,y)),_project(Vector2(x+w,y+h)),_project(Vector2(x,y+h)),col)

func _pin(p:Vector2,standing:bool,n:int)->void:
	var v:=Vector2.UP if standing else Vector2.from_angle(n*1.16+0.7)
	var a:=p+v*5
	var b:=p+v*20
	draw_line(p+Vector2(4,2),p+Vector2(8,2)-v*6,Color("6e38215f"),6)
	draw_line(a,b,Color("855049"),8)
	draw_circle(a,6,Color("855049"))
	draw_circle(b,5,Color("855049"))
	draw_line(a,b,CREAM,6)
	draw_circle(a,5,Color("ecdfd5"))
	draw_circle(b,4,Color.WHITE)
	draw_line(a-v*2,a+v*3,Color.WHITE,6)
	draw_line(a+v*6,a+v*8,Color("dd3a3c"),7)
	draw_line(a+v*9,a+v*10,Color("dd3a3c"),7)
	draw_circle(a-Vector2(2,1),2,Color.WHITE)

func _lane()->void:
	_box(Rect2(10,40,620,266),Color("251d40"),8)
	for i in 12:
		draw_rect(Rect2(12,48+i*10,616,6),Color("342555" if i%2==0 else "432961"))
	for side in [-1,1]:
		for j in 3:
			var x:int=320+side*(90+j*29)
			var a:=Vector2(x,81)
			var b:=Vector2(320+side*(196+j*49),305)
			draw_line(a,b,Color("513575"),22)
			draw_line(a,b,Color("d868b7" if j==0 else "7371b1"),2)
		var offset:int=134 if side<0 else 367
		for j in 6:
			draw_line(Vector2(offset+j*24,49),Vector2(offset+j*24+11,59),Color("b085df"),3)
			draw_line(Vector2(offset+j*24+11,59),Vector2(offset+j*24+22,49),Color("83e6f5"),3)
	_box(Rect2(230,64,180,36),Color("19172c"),6)
	draw_rect(Rect2(228,64,184,3),Color("f876bc"))
	_deck(-84,0,168,560,Color("1a1a36"))
	for x in [-83,68]:
		_deck(x,0,15,560,Color("534364"))
		_deck(x+4,0,7,560,Color("272341"))
		_deck(x-1,0,2,560,Color("7bddec"))
	for k in 12:
		var x:=-66.0+k*11
		_deck(x,0,11,560,Color(["d49354","e6a35d","eebb73","de985e"][k%4]))
		for j in 5:
			var y:=(j*108)+(k*11+k*k*7)%75
			_deck(x,y,11,2,Color("af6c3a"))
			_deck(x+1,y+3,2,30+posmod(17*k+j*7,39),Color("fff7cf3a"))
	_deck(-66,450,132,5,Color("653746"))
	for k in range(-3,4):
		var p:=_project(Vector2(14*k,255+22*abs(k)))
		draw_colored_polygon(PackedVector2Array([p+Vector2(-4,4),p+Vector2(4,4),p-Vector2(0,5)]),Color("794539"))
		draw_circle(_project(Vector2(14*k,391)),2.4,Color("915339"))
	if not rolling and mode!="done":_guideline()
	if rolling:
		for k in _motion.size():
			draw_circle(_project(_motion[k]),4+k*0.3,Color(0.95,0.83,1,k*0.028))
	for i in range(1,bodies.size()):
		var p:=bodies[i]
		if p.y>8 and absf(p.x)<=84: _pin(_project(p),_standing.has(i),i)
	if bodies[0].y>8:
		var p:=_project(bodies[0])
		var r:=10.8*_scale_at(bodies[0].y)
		_orb(p,r,Color("f7bc39") if league.gear else Color("4153ce"))
		draw_arc(p,r*0.69,0.2,1.9,20,Color("6fd6ef"),2)
		for q in [Vector2(0.1,-0.22),Vector2(0.4,-0.19),Vector2(0.22,0.16)]:
			draw_circle(p+q.rotated(bodies[0].y*0.06)*r,maxf(1.2,r*0.11),Color("282057"))
	_box(Rect2(22,72,100,165),Color("1c1939f4"))
	_text("프레임",22,96,100,13,CREAM)
	for i in LAPS:
		var active:=progress==i
		_box(Rect2(30,109+i*29,84,25),Color("624591") if active else Color("352a5a"))
		_text(str(i+1),32,126+i*29,24,14,GOLD if active else CREAM)
		_text("%d핀"%scorecard[i] if i<scorecard.size() else str(_turn+1)+"구" if active else "·",53,126+i*29,60,13,MINT if active else CREAM)
	_text("총 %d핀"%points,22,219,100,16,GOLD)
	_box(Rect2(518,72,100,165),Color("1c1939f4"))
	_text("남은 핀",518,96,100,13,CREAM)
	_text("%d"%_standing.size(),518,132,100,27,MINT)
	_text("던지는 힘",518,173,100,13,CREAM)
	_meter_bar(Rect2(528,183,80,9))
	_text("%d%%"%roundi(power*100),518,217,100,16,GOLD)

func _table()->void:
	_box(Rect2(22,39,596,32),Color("243544"))
	_text("남은 기회   %d"%maxi(0,SHOTS-progress),32,60,100,13,CREAM)
	for i in SHOTS:
		var p:=Vector2(150+i*19,55)
		draw_circle(p,6,Color("475964") if i>=scorecard.size() else MINT if scorecard[i] else PINK)
		if i==progress: draw_circle(p,7,GOLD,false,2)
	_text("성공   %d / 5"%points,255,60,104,14,GOLD)
	_text("힘   %d%%"%roundi(power*100),375,60,85,13,CREAM)
	_meter_bar(Rect2(465,51,137,9))
	var camera:=table_camera()
	if angled:
		for depth in [12,8,4]:
			var rails:=camera
			rails.origin.y+=depth
			draw_set_transform_matrix(rails)
			_box(CLOTH.grow(18),Color("271727") if depth==12 else Color("76432a") if depth==8 else Color("985937"),11)
		draw_set_transform_matrix(camera)
	_box(CLOTH.grow(18),Color("462c24"),12)
	_box(CLOTH.grow(15),Color("b67945"),11)
	_box(CLOTH.grow(11),Color("633d31"),9)
	_box(CLOTH.grow(6),Color("164338"))
	_box(CLOTH.grow(3),Color("245e4d"))
	draw_rect(CLOTH,Color("278165"))
	for k in 8:
		draw_rect(Rect2(62+k*65,91,31,184),Color("56be890b"))
	for i in 9:
		var x:=CLOTH.position.x+i*CLOTH.size.x/8
		for y in [81,286]: draw_circle(Vector2(x,y),1.7,CREAM)
	for i in range(1,4):
		for x in [51,589]: draw_circle(Vector2(x,91+i*46),1.7,CREAM)
	for x in [165,320,475]:
		draw_circle(Vector2(x,182),2.5,Color("bcdec5a0"))
	if not rolling and mode!="done":_line_of_play()
	if rolling:
		for k in _motion.size():
			draw_circle(_motion[k],4,Color(1,1,1,k*0.028))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in 3:
		var ball_pos:=camera*bodies[i]
		if _contacts.has(i):draw_circle(ball_pos,13,GOLD,false,1.7)
		_orb(ball_pos,BALL*0.9 if angled else BALL,Color(["fff4e2","de3c31","ffbd2f"][i]))

func _guideline()->void:
	# Same coordinates as the moving ball. The animated ticks flow towards
	# the pins rather than describing a second, independent aiming system.
	var points_:=PackedVector2Array()
	for i in 33:
		var s:=0.08+0.92*i/32.0
		var point:=_lane_point(s)
		points_.append(_project(point))
		if absf(point.x)>HALF:break
	if league.gear:
		var mark:=_project(Vector2(0,PIN_Y))
		draw_arc(mark,12,0,TAU,28,GOLD,2.5)
		_text("가운데까지  %.1f°"%rad_to_deg(atan2(-lane_x,APPROACH)-heading),210,87,220,13,GOLD)
	if points_.size()>1:
		draw_polyline(points_,Color("20345e97"),4,true)
		for i in range(0,points_.size(),2):
			draw_circle(points_[i],1.65,MINT if dragging else Color("ffe9aa"))
		var last:=points_[-1]
		draw_circle(last,7,MINT if points_.size()==33 else PINK,false,1.8)
		draw_circle(last,3,Color("20283c"))
		if not dragging:
			var phase:=fposmod(elapsed*0.66,1)
			var center:=points_[roundi(phase*(points_.size()-1))]
			draw_circle(center,4,Color("664fa0"))
			draw_circle(center,2,Color.WHITE)
	var ball:=_project(bodies[0])
	draw_arc(ball,25+sin(elapsed*4),-0.23,PI+0.23,24,MINT if dragging else GOLD,2.2,true)
	if mode!="play":return
	if dragging:
		if _trace.size()>1:draw_polyline(_trace,Color("fff6c287"),3,true)
		draw_circle(_hand,12,Color("1533579a"))
		draw_circle(_hand,10,GOLD,false,1.8)
		draw_circle(_hand,3,Color.WHITE)
		var turn:="직선" if absf(spin)<0.1 else ("왼쪽 훅" if spin>0 else "오른쪽 훅")
		_box(Rect2(525,247,86,26),Color("281944f0"))
		_text(turn,527,265,82,13,MINT)
	elif not rolling and _flash<=0.0:
		_box(Rect2(229,282,182,20),Color("241a42f2"))
		_text("공을 잡고 핀까지 밀기 ↑",231,297,178,12,GOLD)

func _strike_effect()->void:
	var t:=clampf(1.0-_celebrate/1.35,0.0,1.0)
	var alpha:=clampf((1.0-t)*5,0,1)
	var y:=152.0-13.0*sin(t*PI)
	_box(Rect2(207,y-29,226,50),Color("241637",alpha*0.93),11)
	for side in [-1,1]:
		for i in 14:
			var x:float=320.0+side*(75+sin(t*1.9)*(26+(i*47)%126))
			var height:=y-23-(30+i%5*8)*sin(PI*(t+0.05))+t*t*(55+i%4*7)
			var tint:Color=[MINT,GOLD,PINK,Color.WHITE][i%4]
			draw_line(Vector2(x,height),Vector2(x+5.0*cos(t*8+i),height+4.0*sin(t*8+i)),Color(tint,alpha),2)
	_text("스트라이크!",218,roundi(y+5),204,26,Color(GOLD,alpha))

func _rail_ray(start:Vector2,dir:Vector2)->Vector2:
	var limits:=CLOTH.grow(-BALL)
	var distance:=999.0
	if absf(dir.x)>0.0001:distance=minf(distance,((limits.end.x if dir.x>0 else limits.position.x)-start.x)/dir.x)
	if absf(dir.y)>0.0001:distance=minf(distance,((limits.end.y if dir.y>0 else limits.position.y)-start.y)/dir.y)
	return start+dir*maxf(0.0,distance)

func _dots(a:Vector2,b:Vector2,tint:Color)->void:
	var distance:=a.distance_to(b)
	if distance<=3:return
	var n:=maxi(1,ceili(distance/7.0))
	for i in range(1,n):draw_circle(a.lerp(b,float(i)/n),1.35,tint)

func _line_of_play()->void:
	# Cast a ball-radius-aware ray against both targets, then optionally
	# reflect once at the rail. Show just the first collision tangent.
	var origin:=bodies[0]
	var n:=Vector2.from_angle(heading)
	var aim:=n
	for bounce in 2:
		var stop:=_rail_ray(origin,aim)
		var distance:=origin.distance_to(stop)
		var hit:=-1
		for j in [1,2]:
			var delta:=bodies[j]-origin
			var along:=delta.dot(aim)
			var side_sq:=delta.length_squared()-along*along
			if along<=0 or side_sq>4*BALL*BALL:continue
			var contact:=maxf(0.0,along-sqrt(4*BALL*BALL-side_sq))
			if contact<distance:
				hit=j
				distance=contact
		var near:=origin+aim*distance
		_dots(origin,near,Color("fffae8cd") if bounce==0 else Color("9ceaf0cc"))
		if hit>=0:
			draw_circle(near,BALL,Color("d5fff442"))
			draw_circle(near,BALL,MINT,false,1.4)
			var normal:=near.direction_to(bodies[hit])
			var after:=aim-normal*aim.dot(normal)*0.98
			if after.length_squared()>0.01:
				var dest:=_rail_ray(near,after.normalized())
				_dots(near,near.move_toward(dest,205.0 if league.gear else 80.0),GOLD)
			draw_arc(bodies[hit],BALL+3,-PI,PI,22,Color("fff3a768"),1.4)
			break
		if bounce==1:break
		draw_circle(near,3.2,MINT)
		var r:=CLOTH.grow(-BALL)
		# Match the slightly inelastic cushions used in the simulation.
		if absf(near.x-r.position.x)<0.01 or absf(near.x-r.end.x)<0.01:aim.x*=-0.90
		if absf(near.y-r.position.y)<0.01 or absf(near.y-r.end.y)<0.01:aim.y*=-0.90
		aim=aim.normalized()
		origin=near
	var white:=bodies[0]
	var edge:=_rail_ray(white,-n)
	var pull:=power*50.0 if dragging else 0.0
	var tip:=white-n*(13+pull)
	var end:=tip-n*clampf(white.distance_to(edge)+20.0-pull,22,121)
	# The butt may leave the cloth when the ball is tight to a cushion.
	var buffer:=Rect2(19,73,602,226)
	if buffer.has_point(tip):
		while not buffer.has_point(end) and tip.distance_to(end)>1:end=end.move_toward(tip,2)
		draw_line(end+Vector2(0,3),tip+Vector2(0,3),Color("16253151"),6)
		draw_line(end,tip,Color("452719"),6)
		draw_line(end,tip,GOLD if league.gear else Color("f4cf87"),5 if league.gear else 4)
		draw_line(end,end.lerp(tip,0.4),Color("bb593d"),5)
		draw_line(tip-n*5,tip,Color("d3edfd"),4)
	if dragging:
		if _hold_aim:
			draw_circle(_origin,6,Color("f9eaa9b4"),false,1)
			draw_line(_origin,_hand,Color("f9eaa971"),2)
		draw_circle(_hand,8,Color("f6d586"),false,1.7)
		draw_circle(_hand,2,Color.WHITE)
		draw_arc(white,15,-PI/2,-PI/2+TAU*maxf(0.02,power),32,GOLD,2.0,true)
