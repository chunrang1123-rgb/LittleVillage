extends RefCounted
## A sports park in the east quarter. Elapsed time, targets and the walking
## circuit belong to this visit. Completed ranked events update the sports log.
const Art=preload("res://scripts/minhwa_art.gd")
const Runners=preload("res://scripts/resident_art.gd")
const ENTRY:=Vector2(6382,994)
const PARK:=Rect2(5892,914,1040,490)
const COURT:=Rect2(6422,1068,244,168)
const BARS:=Vector2(6230,1144)
const STEPPER:=Vector2(6296,1144)
const RIM:=Vector2(6642,1101)
const RECOVERY:=7
const ROUNDS:=3
const INK:=Color("#244638")
const PALE:=Color("#ffedba")
const NAMES:={"basket":"자유투","bars":"철봉 오르기","step":"하늘 자전거","lap":"공원 한 바퀴"}
# Clockwise. A lap starts by the sign and ends at that same sign.
const TRACK:=[
	ENTRY,Vector2(6572,994),Vector2(6754,994),Vector2(6842,1070),
	Vector2(6842,1263),Vector2(6754,1342),Vector2(6503,1342),Vector2(6266,1342),
	Vector2(6049,1342),Vector2(5962,1263),Vector2(5962,1070),Vector2(6049,994),
	Vector2(6227,994),ENTRY]
# Atlas index, foot x/y, maximum width/height. Grounds stay open on all sides.
const PROPS:=[
	[6,5992,977,100,96],[6,6166,960,107,103],[6,6486,967,102,98],
	[6,6732,972,98,93],[6,6892,1113,100,96],[6,6682,1320,95,91],
	[6,6133,1299,102,98],[6,5954,1332,86,85],[6,6897,1242,75,84],
	[5,6327,968,43,38],[7,6361,969,49,48],[5,6417,968,43,38],
	[0,6065,1154,138,108],[1,6064,1226,68,50],[5,6022,1226,41,38],
	[5,6107,1226,41,38],[1,6272,1281,72,54],[1,6486,1289,72,54],
	[5,6432,1289,47,36],[5,6541,1289,47,36],[1,6745,1143,67,47],
	[5,6745,1085,47,39],[5,6745,1227,54,38],[6,6222,1077,80,81],
	[4,6230,1144,67,68],[2,6296,1144,59,61],[3,6446,1153,67,77],[3,6642,1153,67,77]
]
var league:=preload("res://scripts/sports_hall.gd").new()
var _saved_grip:=false
var playing:=false
var sport:=""
var laps:=-1
var score:=0
var tries:=0
var finished:=false
var result:=""
var _timer:=0.0
var _flight:=0.0
var _success:=false
var _status:=""
var _toast:=0.0
var _age:=0.0
var _previous:=Vector2.ZERO
var _record:=0.0
var _path:=Curve2D.new()
var _ribbon:=[30]

func _init()->void:
	for p in TRACK:
		_path.add_point(p)
		_ribbon.append(int(p.x))
		_ribbon.append(int(p.y))

static func blocked(p:Vector2)->bool:
	if not PARK.has_point(p): return false
	for prop in PROPS:
		var base:float=prop[3]*0.38
		if prop[0]==6: base=10.0
		if prop[0]==3: base=7.0
		if absf(p.x-prop[1])<base and p.y>=prop[2]-10 and p.y<prop[2]+3: return true
	return false

func reset()->void:
	cancel_input()
	playing=false
	sport=""
	score=0
	tries=0
	laps=-1
	finished=false
	_timer=0
	_toast=0
	_flight=0
	_age=0
	_record=0
	result=""
	_status=""

func _walking(c)->bool:
	return c.transport.kind=="walk" and not c._farm.rider.mounted

static func _site(p:Vector2)->String:
	if ENTRY.distance_to(p)<=42: return "lap"
	if COURT.has_point(p): return "basket"
	if BARS.distance_to(p)<=36: return "bars"
	if STEPPER.distance_to(p)<=36: return "step"
	return ""

func hint(c)->String:
	if c.id!="village" or not PARK.grow(15).has_point(c.avatar): return ""
	if playing:
		if finished: return "Enter  마치기   ·   Esc  돌아가기"
		return {"basket":"공을 잡고 오른쪽 위로 끌어 놓으세요.","bars":"왼손과 오른손을 번갈아 철봉을 당기세요.","step":"페달을 밟고 떼며 적정 속도를 유지하세요."}[sport]
	if _toast>0.0: return _status
	var where:=_site(c.avatar)
	if where!="" and not _walking(c): return "걸어서 운동할 수 있어요. 탈것에서 내려 주세요."
	if laps>=1:
		var delta:Vector2=TRACK[laps]-c.avatar
		var toward:String=("동쪽" if delta.x>0 else "서쪽") if absf(delta.x)>absf(delta.y) else ("남쪽" if delta.y>0 else "북쪽")
		return "솔내 둘레길   %d / %d   ·   다음 깃발은 %s이에요.   ·   입구에서 E로 중단"%[laps-1,TRACK.size()-1,toward]
	if where!="":
		var bonus:bool=c._farm.travel.sport_day!=c._farm.day
		return "E  "+NAMES[where]+("    ·    오늘 첫 성공 시 기력 +%d"%RECOVERY if bonus else "    ·    오늘은 연습으로 즐겨요.")
	return "솔내공원    ·    북쪽 안내판에서 한 바퀴 걷기    ·    철봉과 운동 기구    ·    농구장"

func _say(text:String)->void:
	_status=text
	_toast=3.1

func _reward(c)->String:
	var farm=c._farm
	if farm.travel.sport_day==farm.day: return "오늘의 운동 보상은 이미 받았어요."
	var prior:int=farm.vitals.stamina
	farm.vitals.recover(RECOVERY,0,0)
	var amount:int=farm.vitals.stamina-prior
	if amount>0:farm.travel.sport_day=farm.day
	return "기력 +%d"%amount if amount>0 else "기력이 가득해요."

func interact(c)->bool:
	if c.id!="village" or playing: return false
	var where:=_site(c.avatar)
	if where=="": return false
	if not _walking(c):
		_say("먼저 탈것에서 내려 주세요.")
		return true
	if laps>=1:
		if where=="lap":
			laps=-1
			_say("잠시 쉬어 가요. 입구에서 다시 출발할 수 있어요.")
		return true
	_toast=0.0
	if where=="lap":
		laps=1
		_previous=c.avatar
		_record=0
		return true
	playing=true
	sport=where
	league.setup(c._farm,11+["basket","bars","step"].find(sport))
	_saved_grip=false
	score=0
	tries=0
	_timer=0
	_flight=0
	result=""
	finished=false
	_success=false
	cancel_input()
	_new_shot()
	_lift=0
	_grips=0
	_slips=0
	_pulse=0
	_good=0
	_started=false
	_phase=0
	cadence=0
	return true

func _lap(c,delta:float)->void:
	if laps<1: return
	var p:Vector2=c.avatar
	_record+=delta
	# Sampling both movement and distance from the circuit keeps a bus trip
	# or a shortcut across the court from counting as a completed lap.
	if not _walking(c) or p.distance_to(_previous)>68 or p.distance_to(_path.get_closest_point(p))>63:
		laps=-1
		_say("둘레길을 벗어났어요. 안내판에서 다시 출발할 수 있어요.")
		return
	_previous=p
	if p.distance_to(TRACK[laps])>39: return
	laps+=1
	if laps>=TRACK.size():
		laps=-1
		_say("한 바퀴 완주!   %.1f초    ·    "%_record+_reward(c))

# Each sport has its own control vocabulary. The hoop is at the descending
# crossing of the ball's parabola. Preview and shot share the same geometry.
const START:=Vector2(166,194)
const RIMS:=[Vector2(454,146),Vector2(504,146),Vector2(418,146)]
const G:=560.0
const THROW:=1.32
const REACH:=16.0
const EFFORT:=5.0
const LIMIT:=9.5
const EXIT:=Rect2(542,12,82,28)
const NEXT:=Rect2(224,220,192,36)
const HANDS:=[Rect2(49,179,115,53),Rect2(476,179,115,53)]
const MINT:=Color("8bf7b7")
const NIGHT:=Color("1d323b")
const SUN:=Color("ffcb64")
const CHERRY:=Color("f48b77")
var aim:=Vector2.ZERO
var dragging:=false
var _driven:=false
var _release:=Vector2.ZERO
var _airtime:=0.0
var _held:={}
var _mouse:=false
var _hand:=-1
var _lift:=0.0
var _grips:=0
var _slips:=0
var _pulse:=0.0
var _good:=0.0
var _started:=false
var _phase:=0.0
var cadence:=0.0

func cancel_input()->void:
	dragging=false
	_held.clear()
	_mouse=false
	_hand=-1

func _rim()->Vector2:
	return RIMS[mini(tries,2)]

func _position(velocity:Vector2,t:float)->Vector2:
	return START+velocity*t+Vector2(0,0.5*G*t*t)

func _fall(v:Vector2,y:float)->float:
	var d:=v.y*v.y+2*G*(y-START.y)
	if d<0:return -1.0
	return (-v.y+sqrt(d))/G

func assist()->Vector2:
	# Nominal direction of a medium-arc shot. Different launch angles work.
	const T:=0.84
	return (_rim()-START-Vector2(0,0.5*G*T*T))/(3*T)

func _new_shot()->void:
	aim=assist()+Vector2(-21 if tries!=1 else 21,0)
	_driven=false
	dragging=false

func _error(velocity:Vector2)->float:
	var t:=_fall(velocity,_rim().y)
	if t<0:return -1000
	return _position(velocity,t).x-_rim().x

func _aim_at(pos:Vector2)->void:
	aim=(pos-START).clamp(Vector2(30,-123),Vector2(167,-47))
	_driven=true

func _reach()->float:
	return (REACH-(float(league.level)*1.2 if league.active else 0.0))*(1.25 if league.gear else 1.0)

func _shoot()->void:
	_release=aim*3
	var diff:=_error(_release)
	_success=absf(diff)<=_reach()
	_airtime=_fall(_release,_rim().y)
	_flight=THROW
	result="골인!" if _success else "조금 낮아요" if _airtime<0 else "조금 짧아요" if diff<0 else "조금 길어요"

func _next_hand()->int:
	return (_grips+tries)%2

func _pull(side:int)->void:
	if _flight>0 or finished:return
	_pulse=0.25
	_hand=side
	if side!=_next_hand():
		if league.gear and not _saved_grip:
			_saved_grip=true
			result="황금 장갑으로 버텼어요!"
			return
		_slips+=1
		result="반대 손을 써 보세요."
		# A misplaced grip lowers the player one notch. Keep the next
		# requested hand, so the same key can never climb by itself.
		if _grips>=2:_grips-=2
		return
	_grips+=1
	result=""
	if _grips>=4:
		_flight=0.55
		_success=true
		result="한 번 더!" if tries<2 else "좋아요!"

func _pedalling()->bool:
	return _mouse or not _held.is_empty()

func _pedal(dt:float)->void:
	# Integrate changes in speed instead of checking a single button edge.
	# Split long frames, including the frame which ends the last interval.
	var left:=minf(dt,maxf(0,LIMIT-_timer))
	while left>0.000001 and _good<EFFORT:
		var tick:=minf(left,1.0/120.0)
		_timer+=tick
		cadence=clampf(cadence+tick*(0.65 if _pedalling() else -0.43),0,1)
		_phase=fposmod(_phase+tick*cadence*11.0,TAU)
		if _steady():_good=minf(EFFORT,_good+tick)
		left-=tick
	score=mini(3,floori(3*_good/EFFORT))
	if _good>=EFFORT or _timer>=LIMIT-0.00001:
		tries=3
		_success=_good>=EFFORT
		if _success:score=3

func _steady()->bool:
	return cadence>=(0.32 if league.gear else 0.38) and cadence<=(0.77 if league.gear else 0.71)

func _leave()->void:
	playing=false
	_flight=0
	_toast=0
	cancel_input()

func _available()->bool:
	return tries==0 and _flight<=0 and not finished and not _started and not dragging and _grips==0 and _slips==0 and not _saved_grip

func input_event(c,event:InputEvent)->void:
	if not playing:return
	if _available() and league.handle(c,event):return
	if event is InputEventKey:
		if event.echo:return
		var k:int=event.physical_keycode if event.physical_keycode else event.keycode
		if not event.pressed:
			_held.erase(k)
			return
		if k==KEY_ESCAPE or (finished and k in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]):
			_leave()
			return
		if finished or _flight>0.0 or _held.has(k):return
		match sport:
			"basket":
				if dragging:return
				if k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
					_shoot()
				elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S]:
					var delta:=Vector2(int(k in [KEY_RIGHT,KEY_D])-int(k in [KEY_LEFT,KEY_A]),int(k in [KEY_DOWN,KEY_S])-int(k in [KEY_UP,KEY_W]))
					_aim_at(START+aim+delta*4)
			"bars":
				if k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
					_held[k]=true
					_pull(int(k in [KEY_RIGHT,KEY_D]))
			"step":
				if k in [KEY_UP,KEY_W,KEY_SPACE]:
					_held[k]=true
					_started=true
		return
	if not event is InputEventMouse:return
	var p:Vector2=c.get_global_transform_with_canvas().affine_inverse()*event.position if c is Control else event.position
	if event is InputEventMouseMotion:
		if dragging and p.distance_to(START)>10:_aim_at(p)
		return
	if not event is InputEventMouseButton:return
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		cancel_input()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:return
	if event.pressed and (EXIT.has_point(p) or (finished and NEXT.has_point(p))):
		_leave()
		return
	if finished or _flight>0.0:return
	if event.pressed:
		if sport=="basket" and p.distance_to(START)<=36:dragging=true
		elif sport=="bars":
			for side in 2:
				if HANDS[side].has_point(p):_pull(side)
		elif sport=="step" and Rect2(16,46,608,245).has_point(p):
			_mouse=true
			_started=true
	else:
		_mouse=false
		if dragging:
			dragging=false
			if p.distance_to(START)>22:
				_aim_at(p)
				_shoot()

func advance(c,delta:float)->void:
	if c.id!="village" or delta<=0 or not is_finite(delta):return
	_age+=delta
	_toast=maxf(0,_toast-delta)
	if not playing:
		_lap(c,delta)
		return
	if finished or league.menu:return
	_pulse=maxf(0,_pulse-delta)
	if sport=="step":
		if not _started:return
		_pedal(delta)
		if tries<ROUNDS:return
	else:
		if sport=="bars":
			var height:=float(_grips)/4.0
			if _flight>0.0 and _flight<0.35:height=0.0
			_lift=move_toward(_lift,height,delta*3.1)
		if _flight<=0:return
		_flight=maxf(0,_flight-delta)
		if _flight>0:return
		if _success:score+=1
		tries+=1
		_grips=0
		_lift=0
		cancel_input()
		if tries<ROUNDS:
			_new_shot()
			return
	finished=true
	cancel_input()
	var ok:=_success if sport=="step" else score>=2
	result="운동 성공!    "+_reward(c) if ok else "연습 끝!   다음에는 더 잘할 수 있어요."
	if league.active:
		var won:=score>=league.target
		if sport=="bars":won=_slips<=league.target
		if sport=="step":won=_success and _timer<=league.target/10.0+0.001
		league.finish(won)
		if not won and ok:result=result.replace("운동 성공!", "일일 운동 완료")

func _court(c)->void:
	c.draw_rect(COURT.grow(6),Color("#7b5441"))
	c.draw_rect(COURT.grow(4),Color("#d4a371"))
	c.draw_rect(COURT,Color("#468980"))
	c.draw_rect(COURT.grow(-6),Color("#be704d"))
	c.draw_rect(COURT.grow(-6),PALE,false,2)
	var center:=COURT.get_center()
	c.draw_line(center-Vector2(0,77),center+Vector2(0,77),PALE,2)
	c.draw_arc(center,24,0,TAU,32,PALE,2)
	for sign_ in [-1,1]:
		var line:=center+Vector2(sign_*61,0)
		c.draw_rect(Rect2(line-Vector2(0 if sign_>0 else 55,23),Vector2(55,46)),Color("#49827d"))
		c.draw_rect(Rect2(line-Vector2(0 if sign_>0 else 55,23),Vector2(55,46)),PALE,false,2)
		c.draw_arc(line,23,0,TAU,32,PALE,2)
		var arc:=center+Vector2(sign_*93,0)
		c.draw_arc(arc,67,PI*0.5*sign_,PI+PI*0.5*sign_,36,PALE,2)
		c.draw_line(arc+Vector2(0,67),arc+Vector2(sign_*23,67),PALE,2)
		c.draw_line(arc-Vector2(0,67),arc+Vector2(sign_*23,-67),PALE,2)
	for j in 8:
		var seam:=COURT.position+Vector2(14,8+20*j)
		c.draw_line(seam,seam+Vector2(COURT.size.x-28,0),Color("522e2220"),1)
	c.draw_circle(Vector2(6482,1157),7,Color("#efcf72b0"))

func _court_ball(c)->void:
	var ball:=Vector2(6482,1147)
	c._ellipse_shadow(ball+Vector2(0,9),11,5)
	c.draw_circle(ball,7,Color("#75382c"))
	c.draw_circle(ball,5.8,Color("#f29846"))
	c.draw_line(ball-Vector2(0,6),ball+Vector2(0,6),Color("#814234"),1)
	c.draw_line(ball-Vector2(6,0),ball+Vector2(6,0),Color("#814234"),1)

func _person(c,p:Vector2,face:Vector2,speed:float,frame:int,resting:=false)->void:
	var walking:=not resting
	var person:={"pos":p,"frame":frame,"id":"park"+str(frame),"facing":face,
		"phase":_age*(speed*0.16),"activity":"walk" if walking else "sit","walking":walking}
	var origin:Vector2=c.view.position-c.PLAY.position
	Runners.draw(c,person,_age,c._farm.weather_name(),c._farm.season_name(),false,origin)
	c.scene_transform(-origin)

func draw(c,view:Rect2)->void:
	if not PARK.grow(80).intersects(view): return
	var area:=view.grow(96)
	var winter:bool=c._farm.season_name()=="Winter"
	var shade:=Color("#ebd8ab") if not winter else Color("#c5c9c6")
	c.scenery._ribbon(c,_ribbon,33.0,1,Color("#977047"))
	c.scenery._ribbon(c,_ribbon,28.0,1,shade)
	c.scenery._ribbon(c,[14,6057,1186,6283,1187,6382,1176,6422,1175],16,1,shade)
	c.scenery._ribbon(c,[15,6382,994,6373,1074,6382,1176,6382,1339],18,1,shade)
	c.scenery._ribbon(c,[15,6842,1171,6759,1170,6662,1181],18,1,shade)
	if COURT.grow(60).intersects(view):
		_court(c)
	# Soft rubber flooring under the exercise equipment.
	for p in [BARS,STEPPER]:
		c.draw_rect(Rect2(p-Vector2(32,19),Vector2(64,40)),Color("#677e68"))
		c.draw_rect(Rect2(p-Vector2(31,18),Vector2(62,38)),Color("#92a989"))
	for row in PROPS:
		var p:=Vector2(row[1],row[2])
		if not area.has_point(p): continue
		var rect:=Rect2(p.x-row[3]*0.5,p.y-row[4],row[3],row[4])
		var tint:=Color.WHITE
		if row[0] in [5,6] and winter: tint=Color("#bfcbcb")
		elif row[0]==6 and c._farm.season_name()=="Autumn": tint=Color("#f9b25b")
		if rect.has_point(c.avatar) and c.avatar.y<p.y-8: tint.a=0.43
		c._ellipse_shadow(p,row[3]*0.72,8)
		Art.sprite(c,"park",row[0],rect,tint)
	if area.intersects(COURT): _court_ball(c)
	# Resident runners never depend on the player's lap progress.
	var minute:int=c._farm.minute_of_day
	if minute>=360 and minute<1290:
		for j in (2 if c._farm.weather_name() in ["Rain","Snow"] else 5):
			var speed:=float([43,27,38,46,32][j])
			var dist:=fposmod(_age*speed+j*453+115,_path.get_baked_length())
			var p:=_path.sample_baked(dist)
			if not area.has_point(p): continue
			_person(c,p,p.direction_to(_path.sample_baked(dist+3)),speed,[12,7,11,9,13][j])
		if area.has_point(Vector2(6062,1187)): _person(c,Vector2(6062,1187),Vector2.LEFT,0,1,true)
	for j in range(1,TRACK.size()):
		var p:Vector2=TRACK[j]
		if not area.has_point(p): continue
		var active:=laps==j
		var color:=Color("#ffda53") if active else Color("#fcf0cf")
		if j<TRACK.size()-1:
			var dir:Vector2=TRACK[j].direction_to(TRACK[j+1])
			for s in [-1,1]: c.draw_line(p+dir*6,p-dir*4+dir.orthogonal()*6*s,color,2.5)
		if active:
			c.draw_line(p,p-Vector2(0,31),INK,3)
			c.draw_colored_polygon(PackedVector2Array([p-Vector2(0,31),p+Vector2(21,-23),p-Vector2(0,15)]),color)
		elif p==ENTRY:
			c._tag(p-Vector2(0,20),"솔내공원 · 둘레길",87,true)
	# Keep equipment hints out of the HUD until the player approaches.
	if area.has_point(BARS): c._tag(BARS-Vector2(0,70),"철봉",40)
	if area.has_point(STEPPER): c._tag(STEPPER-Vector2(0,65),"운동 기구",53)
	if area.has_point(RIM): c._tag(RIM-Vector2(0,38),"자유투",54)

# A close-up from the edge of the park. Input remains in the same 640 × 360
# canvas regardless of the map zoom or window scale.
func _plaque(c,rect:Rect2,bg:Color,edge:Color)->void:
	c.draw_rect(rect.grow(-1),bg)
	c.draw_rect(rect,bg,false,2)
	c.draw_rect(rect.grow(-2),edge,false,1)

func _label(c,txt:String,x:float,y:float,w:float,size_:int=13,color:=PALE)->void:
	c._t(txt,Vector2(x,y),w,size_,color,HORIZONTAL_ALIGNMENT_CENTER)

func _background(c)->void:
	var night:bool=c._farm.minute_of_day>=1140 or c._farm.minute_of_day<360
	var season:int=c._farm._season_index()
	var tint:Color=[Color("ffdeda"),Color("caedb5"),Color("ffae7b"),Color("d9e5ef")][season]
	var sky1:=Color("2b435b") if night else Color("72c5e4")
	var sky2:=Color("82789e") if night else Color("fff4c9")
	for j in 18:
		c.draw_rect(Rect2(0,44+8*j,640,8),sky1.lerp(sky2,j/17.0))
	c.draw_circle(Vector2(548,81),18,Color("fff5bc"))
	if night:c.draw_circle(Vector2(540,76),15,Color("494c72"))
	for j in 6:
		var x:=fposmod(j*137+floorf(_age*3),738)-70
		var y:=64+j*17%42
		var fog:=Color("e4edff44") if night else Color("ffffe7b4")
		c.draw_rect(Rect2(x,y,56,5),fog)
		c.draw_rect(Rect2(x+8,y-5,35,5),fog)
		c.draw_rect(Rect2(x+13,y-9,16,4),fog)
	for j in 3:
		var shade:Color=[Color("8eb8b9"),Color("679797"),Color("458273")][j]
		if night:shade=shade.darkened(0.53)
		if season==2:shade=shade.lerp(Color("9a6241"),0.13*j)
		for x in range(0,640,4):
			var y:=int(112+j*19+14*sin(x*0.029+j*2.0)+6*sin(x*0.064+j*0.88)+2*sin(x*0.29))
			c.draw_rect(Rect2(x,y,4,205-y),shade)
	c._r(Rect2(0,170,640,21),"#589796" if night else "#7eb7bc")
	for j in 36:
		c._r(Rect2(fposmod(j*77+sin(_age+j)*4,638),172+j*13%17,8+j%26,1),"#fffed771")
	c._r(Rect2(0,190,640,100),"#729451" if season!=3 else "#c7dcde")
	for x in range(0,640,15):
		c._r(Rect2(x,184+sin(x*5.73)*3,15,10),"#688445" if season!=3 else "#dae9ee")
	Art.sprite(c,"park",0,Rect2(356,112,99,86))
	for spec in [[-35,83,127],[32,135,79],[161,146,66],[398,141,70],[539,99,120],[599,116,96]]:
		Art.sprite(c,"park",6,Rect2(spec[0],spec[1],spec[2],spec[2]),tint)
	for x in range(0,660,38):
		c._r(Rect2(x,185,6,38),"#765038")
		c._r(Rect2(x,185,3,36),"#c9884d")
		c._r(Rect2(x-1,184,8,4),"#edc78e")
	for y in [192,204]:
		c._r(Rect2(0,y,640,6),"#734936")
		c._r(Rect2(0,y,640,3),"#c89762")
	for x in [38,239,483,551]:
		Art.sprite(c,"park",5,Rect2(x,190,38,34),tint)
	Art.sprite(c,"park",1,Rect2(267,179,81,46))
	if night:c.draw_rect(Rect2(0,96,640,136),Color("15284978"))
	c._r(Rect2(0,225,640,68),"#bc6a49" if sport=="basket" else "#678477")
	c._r(Rect2(0,225,640,3),"#754832")
	for j in 10:
		c._r(Rect2(0,230+j*6,640,1),"#69283226")
	for j in 44:
		c._r(Rect2((17*j*j)%636,230+(24*j*j+3*j)%56,2+j%9,1),"#ffe8ae50")

func _ball(c,p:Vector2,r:float,turn:=0.0)->void:
	c.draw_circle(p,r+1,Color("542c28"))
	c.draw_circle(p,r,Color("dc6227"))
	c.draw_circle(p+Vector2(-1,-2),r*0.8,Color("ff9946"))
	for a in [turn,turn+PI/2]:
		var v:=Vector2.from_angle(a)*r
		c.draw_line(p-v,p+v,Color("6d3421"),1.5)
	c.draw_arc(p+Vector2.from_angle(turn)*r,r,-PI*4/3+turn,-PI*2/3+turn,12,Color("713728"),1)
	c.draw_rect(Rect2(p-Vector2(6,6),Vector2(3,2)),Color("ffd79c"))

# Cut out the resting arms when the sport needs a different pose. At this
# distance the original artwork has enough detail for the face and sandals.
func _actor_slice(c,index:int,bounds:Rect2,x:float,y:float,w:float,h:float)->void:
	var tex:=Art.texture("characters")
	if not tex:return
	var src:=Art.source_box("characters",index)
	var u:=Vector2(x,y)
	var size:=Vector2(w,h)
	c.draw_texture_rect_region(tex,Rect2(bounds.position+bounds.size*u,bounds.size*size),Rect2(src.position+src.size*u,src.size*size))

func _basket(c)->void:
	var rim:=_rim()
	var launch_time:=THROW-_flight
	var right:=rim+Vector2(30,-45)
	c._r(Rect2(rim.x-48,232,680-rim.x,47),"#508f85")
	c.draw_rect(Rect2(rim.x-48,232,680-rim.x,47),PALE,false,2)
	c.draw_arc(Vector2(rim.x-48,255),23,PI/2,PI*1.5,24,PALE,2)
	c._r(Rect2(148,232,2,47),"#ffedba")
	c._r(Rect2(right.x+15,118,8,136),"#394353")
	c._r(Rect2(right.x+17,118,3,134),"#8392a9")
	c._r(Rect2(right.x,118,16,8),"#415271")
	c._r(Rect2(right.x+3,242,33,14),"#384458")
	c._box(Rect2(right,Vector2(10,62)),"#efecd9","#344457")
	c._r(Rect2(right.x+2,right.y+5,3,51),"#df8253")
	var marker:=Color("ffd374")
	var doing:=_flight>0
	var aimed:=absf(_error(aim*3.0))<=_reach()
	if not doing and not finished:
		var stop:=_fall(aim*3,238)
		for j in 32:
			var dt:=stop*(j+0.3)/32.0
			var p:=_position(aim*3,dt)
			if p.x>632 or p.y<50:break
			c.draw_circle(p,2.6 if j%3==0 else 1.9,Color("203e4acc"))
			c.draw_circle(p,1.8 if j%3==0 else 1.2,MINT if aimed else Color("fff1c7"))
		var tip:=START+aim
		c.draw_line(START,tip,Color("efffea80"),1.5)
		c.draw_circle(tip,6,Color("253e4d"))
		c.draw_arc(tip,6,0,TAU,20,MINT if aimed else PALE,2)
		if aimed:marker=MINT
		if dragging or _driven:
			var msg:="골대 안쪽!" if aimed else "조금 더 높게" if _error(aim*3.0)<0 else "힘을 줄여요"
			_plaque(c,Rect2(tip+Vector2(13,-8),Vector2(86,19)),NIGHT,marker)
			_label(c,msg,tip.x+14,tip.y+6,84,11,marker)
	var lift:=minf(1.0,launch_time*5.0)
	var wave:=0.0
	if doing and _success and launch_time>_airtime:
		wave=sin((launch_time-_airtime)*7.0)*8
	for j in 8:
		var pt:=rim+Vector2((j-3.5)*7,1)
		var dst:=rim+Vector2((j-3.5)*4,26+wave)
		c.draw_line(pt,dst,Color("fff5de"),1.5)
		if j<7:c.draw_line(pt,dst+Vector2(4,0),Color("fce5cb"),1)
	var bob:=sin(lift*PI)*8 if doing and launch_time<0.2 else 0.0
	c._ellipse_shadow(Vector2(126,255),52,11)
	var figure:=Rect2(90,139-bob,70,116)
	_actor_slice(c,4,figure,0,0.435,1,0.565)
	# Cover the resting sleeve with the player's indigo overalls.
	c._box(Rect2(113,196-bob,25,33),"#46465b","#312330")
	c._r(Rect2(116,199-bob,16,29),"#545369")
	c._r(Rect2(122,211-bob,10,7),"#3a384d")
	_actor_slice(c,4,figure,0,0,1,0.44)
	var ball:=START
	if doing:
		var t:=minf(launch_time,1.21)
		ball=_position(_release,t)
		if _success and t>_airtime:
			ball.x=lerpf(rim.x+_error(_release),rim.x,clampf((t-_airtime)*7,0,1))
		if ball.y>243:ball.y=243-minf(27.0,(ball.y-243)*0.26)
		ball.x=minf(ball.x,630)
		c._ellipse_shadow(Vector2(ball.x,255),20,4)
	elif not finished:
		c.draw_arc(ball,17+sin(_age*4.0),0,TAU,24,PALE,1.5)
	var extend:=sin(PI*minf(launch_time/0.57,1)) if doing else 0.0
	var elbow:=Vector2(143,210-bob-22*extend)
	var hand:=Vector2(160,200-bob-37*extend)
	_limb(c,Vector2(121,199-bob),elbow,Color("e2a350"),14)
	_limb(c,elbow,hand,Color("ffca8e"),10)
	if not finished:
		if league.gear:c.draw_circle(ball,13,SUN)
		_ball(c,ball,10,launch_time*8 if doing else 0)
	c._box(Rect2(rim-Vector2(27,2),Vector2(59,5)),"#e55a33","#8b3c2e")
	c.draw_line(rim-Vector2(27,2),rim+Vector2(32,-2),marker,2)
	if doing and launch_time>0.79:
		_plaque(c,Rect2(251,120,136,32),NIGHT,MINT if _success else SUN)
		_label(c,result,251,142,136,17,MINT if _success else SUN)

func _limb(c,a:Vector2,b:Vector2,tone:Color,width:=10.0)->void:
	c.draw_line(a,b,Color("382d2f"),width+3)
	c.draw_circle(b,width*0.5+1.5,Color("382d2f"))
	c.draw_line(a,b,tone,width)
	c.draw_circle(b,width*0.5,tone)

func _bars(c)->void:
	var mid:=Vector2(320,196-_lift*42)
	c._ellipse_shadow(Vector2(320,259),86,12)
	for x in [207,419]:
		c._box(Rect2(x,85,14,174),"#474a58","#262632")
		c._r(Rect2(x+4,87,3,167),"#8ea0b0")
		c._box(Rect2(x-7,249,28,13),"#454056","#231f28")
		c._box(Rect2(x-3,85,20,23),"#bd4a36","#792d29")
		c._r(Rect2(x+1,88,10,3),"#ffe398")
	c._box(Rect2(215,99,210,9),"#a5b0bd","#3a3852")
	c._r(Rect2(216,100,208,2),"#f4efeb")
	for k in 2:
		var side:=k*2-1
		var grip:=Vector2(320+side*46,106)
		var elbow:=Vector2(320+side*(38+16*_lift),lerpf(mid.y-17,107,0.55)+20*_lift)
		_limb(c,mid+Vector2(14*side,-7),elbow,Color("e99e4c"))
		_limb(c,elbow,grip,Color("f8c18e"),9)
		c._box(Rect2(grip-Vector2(8,8),Vector2(16,13)),"#ffcc45" if league.gear else "#fac180","#754238")
		if _hand==k and _pulse>0:c.draw_arc(grip,12+(0.25-_pulse)*20,0,TAU,20,SUN,2)
		var on:=_next_hand()==k and _flight<=0
		var r:Rect2=HANDS[k]
		_plaque(c,r,Color("2a654f") if on else NIGHT,MINT if on else Color("8b947f"))
		_label(c,["왼손  A","오른손  D"][k],r.position.x,r.position.y+23,r.size.x,16,MINT if on else PALE)
		_label(c,"당기기" if on else "기다리기",r.position.x,r.position.y+41,r.size.x,11,Color.WHITE)
	var figure:=Rect2(mid-Vector2(39,62),Vector2(78,116))
	_actor_slice(c,0,figure,0.29,0.44,0.42,0.34)
	_actor_slice(c,0,figure,0.245,0.77,0.51,0.23)
	_actor_slice(c,0,figure,0,0,1,0.47)
	_plaque(c,Rect2(225,53,190,28),NIGHT,Color("d0a36b"))
	for j in 4:
		var side:=(j+tries)%2
		var x:=246+39*j
		var done:=_grips>j
		c.draw_circle(Vector2(x,67),10,Color("58c893") if done else Color("e2bb70") if j==_grips else Color("4f5962"))
		_label(c,"A" if side==0 else "D",x-10,71,20,11,Color("193744") if done or j==_grips else Color.WHITE)
	if _flight>0 or (result!="" and _pulse>0):
		_plaque(c,Rect2(238,261,164,24),NIGHT,SUN)
		_label(c,result,238,278,164,13,SUN)

func _bike(c)->void:
	var center:=Vector2(192,212)
	var spoke:=Vector2.from_angle(_phase)*25
	c._ellipse_shadow(Vector2(192,261),161,15)
	for x in [133,247]:
		c._box(Rect2(x-10,254,31,9),"#404759","#22212b")
		_limb(c,Vector2(x,255),Vector2(x,153),Color("378473"),11)
	_limb(c,Vector2(133,254),Vector2(247,254),Color("54a08c"),10)
	c.draw_circle(center,37,Color("332f3a"))
	c.draw_circle(center,34,Color("d29033"))
	c.draw_circle(center,29,Color("47545d"))
	for i in 6:c.draw_line(center,center+spoke.rotated(i*PI/3),Color("f5bf57"),3)
	c.draw_circle(center,6,Color("ffe3a3"))
	_limb(c,Vector2(247,171),Vector2(236,120),Color("377868"))
	_limb(c,Vector2(236,120),Vector2(214,120),Color("354254"))
	_limb(c,Vector2(134,183),Vector2(150,167),Color("d59944"))
	_limb(c,Vector2(132,167),Vector2(157,167),Color("354254"))
	var hip:=Vector2(147,163)
	var chest:=Vector2(158,135+sin(_phase)*2)
	_leg(c,hip,center-spoke,Color("2f5564"))
	c._box(Rect2(chest+Vector2(-18,-11),Vector2(35,40)),"#387380","#282734")
	_limb(c,hip,chest,Color("508987"),23)
	_limb(c,chest+Vector2(4,-5),Vector2(189,144),Color("d7943d"),13)
	_limb(c,Vector2(189,144),Vector2(217,121),Color("ffc989"),10)
	_actor_slice(c,4,Rect2(chest-Vector2(40,58),Vector2(74,122)),0,0,1,0.45)
	_leg(c,hip,center+spoke,Color("577792"))
	var dial:=Vector2(438,178)
	_plaque(c,Rect2(324,54,226,209),Color("193542f7"),Color("dab075"))
	c.draw_arc(dial,80,PI,TAU,56,Color("757e84"),12)
	c.draw_arc(dial,80,PI*(1.32 if league.gear else 1.38),PI*(1.77 if league.gear else 1.71),32,SUN if league.gear else MINT,12)
	for i in 11:
		var needle:=Vector2.from_angle(PI*(1+i*0.1))
		c.draw_line(dial+needle*68,dial+needle*62,PALE,1.5)
	c.draw_line(dial,dial+Vector2.from_angle(PI*(1+cadence))*69,CHERRY,4)
	c.draw_circle(dial,7,SUN)
	_label(c,"페달 속도",326,80,225,13)
	_label(c,"좋아요!" if _steady() else "누르기" if cadence<0.38 else "떼기",326,203,225,14,MINT if _steady() else PALE)
	_label(c,"유지  %.1f / 5초"%_good,333,226,205,15,MINT if _steady() else PALE)
	c._r(Rect2(345,235,186,11),"#45606a")
	c.draw_rect(Rect2(345,235,186*_good/EFFORT,11),MINT)

func _leg(c,hip:Vector2,foot:Vector2,tone:Color)->void:
	var v:=foot-hip
	var bend:=sqrt(maxf(0,54*54-v.length_squared()*0.25))
	var knee:=hip+v/2+Vector2(v.y,-v.x).normalized()*bend
	_limb(c,hip,knee,tone,15)
	_limb(c,knee,foot,tone,12)
	_limb(c,foot-Vector2(8,2),foot+Vector2(11,0),Color("9d5c37"),8)

func hud(c)->void:
	if not playing:return
	c._r(Rect2(0,0,640,360),"#182f34")
	_background(c)
	match sport:
		"basket":_basket(c)
		"bars":_bars(c)
		"step":_bike(c)
	c._r(Rect2(0,0,640,44),"#163937")
	c._r(Rect2(0,41,640,3),"#eebf6d")
	var header:String="솔내공원    /    "+NAMES[sport]
	if league.active and not finished and not _available():header=league.rival+"   ·   "+league.goal()
	c._t(header,Vector2(18,28),266,14,PALE)
	var tally:="성공 %d회    ·    %d / 3"%( [score,mini(tries+1,3)] )
	if sport=="step":tally="남은 시간  %.1f초"%maxf(0,LIMIT-_timer)
	if sport=="bars":tally="철봉  %d / 3회    ·    손 놓침 %d회"%[tries,_slips]
	_label(c,tally,279,27,245,14,SUN)
	_plaque(c,EXIT,Color("466059"),Color("789284"))
	_label(c,"Esc 종료",542,30,82,12)
	var prompts:Array={
		"basket":["공을 잡고 오른쪽 위로 끌어 놓으세요.   세 공 중 두 공을 넣으면 성공!","방향키로 궤적 조절 후 Enter   ·   마우스 오른쪽 버튼으로 취소"],
		"bars":["불이 켜진 손을 번갈아 당겨 철봉을 세 번 오르세요.","A와 D 또는 좌우 방향키   ·   화면의 손 버튼도 누를 수 있어요."],
		"step":["속도계의 초록 구간에서 총 5초를 보내세요.","↑ 또는 마우스를 누르면 빨라지고 떼면 느려져요."]}[sport]
	_label(c,prompts[0],10,317,620,15,Color("fff4d5"))
	_label(c,prompts[1],10,343,620,13,Color("b6d9c9"))
	if finished:
		c._r(Rect2(0,44,640,248),"#10232485")
		_plaque(c,Rect2(116,103,408,158),Color("1a3b39"),SUN)
		var line:="자유투   %d골"%score if sport=="basket" else "철봉 세 번 완주!" if sport=="bars" else "적정 속도  %.1f초"%_good
		_label(c,line,122,148,396,21,Color.WHITE)
		_label(c,result,119,185,402,15,MINT)
		_plaque(c,NEXT,Color("365960"),Color("65a09a"))
		_label(c,"Enter  마치기",224,243,192,14,PALE)
	if finished or _available():league.draw(c,finished)
