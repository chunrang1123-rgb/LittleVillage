extends "res://scripts/leisure.gd"
## Casual games for the indoor gym and billiards club. Timing, energy rewards,
## replay and focus handling all follow the same contract as the culture street.
const BOWL:=8
const CAROM:=9
func open_view(farm,i:int,sound_on:=true)->void:
	if farm==null or i not in [BOWL,CAROM]: return
	_farm=farm
	site=i
	_listen=sound_on
	_round=0
	_reset()
	show()

# The bowling lane projects the simulation in depth. The carom cloth uses a
# direct plan view, so the player's mouse direction matches the cue precisely.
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
		_add(Vector2(165,182))
		_add(Vector2(315,182+flip*12))
		_add(Vector2(390,182-flip*48))
	power=_meter()

func _meter()->float:
	return 0.5+0.5*sin(elapsed*3.8)

func _main()->void:
	if mode!="play":
		super._main()
		return
	if rolling: return
	rolling=true
	_gutter=false
	_accum=0
	_flight=0
	_contacts.clear()
	_motion.clear()
	_message=""
	var direction:=Vector2.UP if site==BOWL else Vector2.RIGHT
	var speed:=lerpf(275,585,power) if site==BOWL else lerpf(245,680,power)
	velocity[0]=direction.rotated(heading)*speed
	_play(0,true)
	queue_redraw()

func _aim(p:Vector2)->void:
	if site==CAROM:
		if p.distance_to(bodies[0])>1: heading=(p-bodies[0]).angle()
	else:
		var depth:=clampf((p.y-80)*2.5,0,LINE-5)
		var target:=(p.x-320.0)/_scale_at(depth)
		heading=clampf(atan2(target-lane_x,LINE-depth),-0.24,0.24)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventKey and mode=="play":
		get_viewport().set_input_as_handled()
		if not event.pressed or _away: return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if k==KEY_ESCAPE: close_view()
		elif not rolling:
			if k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE] and not event.echo:
				_main()
			elif k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
				var step:=(-1.0 if k in [KEY_A,KEY_LEFT] else 1.0)
				if site==BOWL: heading=clampf(heading+step*0.015,-0.24,0.24)
				else: heading=wrapf(heading+step*PI/45.0,-PI,PI)
			elif k in [KEY_W,KEY_S,KEY_UP,KEY_DOWN]:
				var step:=(-1.0 if k in [KEY_W,KEY_UP] else 1.0)
				if site==BOWL:
					lane_x=clampf(lane_x+step*6,-48,48)
					bodies[0].x=lane_x
				else: heading=wrapf(heading+step*PI/360.0,-PI,PI)
			queue_redraw()
	elif event is InputEventMouse and mode=="play":
		get_viewport().set_input_as_handled()
		if _away: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		var click:bool=event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.double_click
		if click and EXIT.has_point(p): close_view()
		elif click and PLAY.has_point(p): _main()
		elif not rolling and (CLOTH.grow(12) if site==CAROM else Rect2(149,63,342,205)).has_point(p):
			_aim(p)
			if click: _main()
			queue_redraw()
	else:
		super._input(event)

func _process(delta:float)->void:
	if not visible or _away or mode!="play": return
	var dt:=minf(delta,0.12)
	elapsed+=dt
	_burst=maxf(_burst-dt,0)
	_flash=maxf(_flash-dt,0)
	if rolling:
		_accum+=dt
		while rolling and _accum>=STEP:
			_accum-=STEP
			_step()
	else: power=_meter()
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
			if i==0 and absf(p.x)>HALF and p.y>120:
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
	power=_meter()
	_play(5 if points>0 else 0)

func _scale_at(depth:float)->float:
	return 0.97+depth*0.0024

func _project(p:Vector2)->Vector2:
	return Vector2(320+p.x*_scale_at(p.y),80+0.4*p.y)

func _draw()->void:
	if not visible or _farm==null or bodies.is_empty(): return
	var bowling:=site==BOWL
	var tone:=Color("594177") if bowling else Color("205961")
	draw_rect(Rect2(0,0,640,360),Color("131c2c"))
	draw_rect(Rect2(0,0,640,34),tone)
	draw_rect(Rect2(0,33,640,2),GOLD)
	_text("솔내 실내체육관" if bowling else "한판 당구장",16,23,118,15,GOLD,HORIZONTAL_ALIGNMENT_LEFT)
	_text("볼링  ·  3프레임 핀 많이 쓰러뜨리기" if bowling else "당구  ·  흰 공으로 두 공 맞히기",136,23,379,16,Color.WHITE)
	_button(EXIT,"Esc  나가기",tone.darkened(0.3),CREAM)
	if bowling: _lane()
	else: _table()
	if _burst>0:
		var center:=_project(_where) if bowling else _where
		for i in 7:
			var v:=Vector2.from_angle(i*TAU/7)
			draw_line(center+v*8,center+v*(8+_burst*65),GOLD,2)
	if mode=="ready" or mode=="late":
		_box(Rect2(20,257,600,46),Color("152335f7"))
		var hint:="각도를 정하고 힘이 찼을 때 던지세요. 한 프레임에 최대 두 번 던져요." if bowling else "한 번에 흰 공으로 빨간 공과 노란 공을 모두 맞혀 보세요. 기회는 다섯 번!"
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
		var hint:="← → 각도   ↑ ↓ 출발점   ·   레인 클릭으로 던지기" if bowling else "← → 각도   ↑ ↓ 미세 조절   ·   당구대 클릭으로 치기"
		if _flash>0: hint=_message
		_text(hint,17,340,397,14,GOLD if _flash>0 else CREAM,HORIZONTAL_ALIGNMENT_LEFT)
		_button(PLAY,"굴러가는 중" if rolling else ("Space  던지기" if bowling else "Space  치기"),tone if rolling else GOLD,CREAM if rolling else INK)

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
	var mark:=r.position.x+0.74*r.size.x
	draw_rect(Rect2(mark,r.position.y-2,2,r.size.y+4),CREAM)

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
	if not rolling and mode!="done":
		for k in 20:
			var point:=bodies[0]+Vector2.UP.rotated(heading)*(25+k*15)
			draw_circle(_project(point),1.9,Color("182f57") if absf(point.x)<HALF else PINK)
	if rolling:
		for k in _motion.size():
			draw_circle(_project(_motion[k]),4+k*0.3,Color(0.95,0.83,1,k*0.028))
	for i in range(1,bodies.size()):
		var p:=bodies[i]
		if p.y>8 and absf(p.x)<=84: _pin(_project(p),_standing.has(i),i)
	if bodies[0].y>8:
		var p:=_project(bodies[0])
		var r:=10.8*_scale_at(bodies[0].y)
		_orb(p,r,Color("4153ce"))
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
	if not rolling and mode!="done":
		var n:=Vector2.from_angle(heading)
		var white:=bodies[0]
		var rack:=CLOTH.grow(-BALL)
		for i in range(1,46):
			var a:=white+n*(12+i*7)
			if not rack.has_point(a): break
			if a.distance_to(bodies[1])<BALL*2 or a.distance_to(bodies[2])<BALL*2:
				draw_circle(a,BALL,Color("ffffffcc"),false,1.5)
				break
			draw_circle(a,1.5,Color("ecfcd5b2"))
		var tip:=white-n*(14+power*5)
		var end:=tip
		for j in 27:
			var test:=tip-n*j*4
			if not CLOTH.grow(14).has_point(test): break
			end=test
		draw_line(end,tip,Color("452719"),6)
		draw_line(end,tip,Color("f4cf87"),4)
		draw_line(end,end.lerp(tip,0.4),Color("bb593d"),5)
		draw_line(tip-n*5,tip,Color("d3edfd"),4)
	if rolling:
		for k in _motion.size():
			draw_circle(_motion[k],4,Color(1,1,1,k*0.028))
	for i in 3:
		if _contacts.has(i): draw_circle(bodies[i],13,GOLD,false,1.7)
		_orb(bodies[i],BALL,Color(["fff4e2","de3c31","ffbd2f"][i]))
