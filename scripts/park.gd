extends RefCounted
## A sports park in the east quarter. Elapsed time, targets and the walking
## circuit belong to this visit. Only today's shared recovery is durable.
const Art=preload("res://scripts/minhwa_art.gd")
const Runners=preload("res://scripts/resident_art.gd")
const ENTRY:=Vector2(3450,620)
const PARK:=Rect2(2960,540,1040,490)
const COURT:=Rect2(3490,694,244,168)
const BARS:=Vector2(3298,770)
const STEPPER:=Vector2(3364,770)
const RIM:=Vector2(3710,727)
const RECOVERY:=7
const ROUNDS:=3
const INK:=Color("#244638")
const PALE:=Color("#ffedba")
const NAMES:={"basket":"자유투","bars":"철봉 리듬","step":"하늘 자전거","lap":"공원 한 바퀴"}
# Clockwise. A lap starts by the sign and ends at that same sign.
const TRACK:=[
	ENTRY,Vector2(3640,620),Vector2(3822,620),Vector2(3910,696),
	Vector2(3910,889),Vector2(3822,968),Vector2(3571,968),Vector2(3334,968),
	Vector2(3117,968),Vector2(3030,889),Vector2(3030,696),Vector2(3117,620),
	Vector2(3295,620),ENTRY]
# Atlas index, foot x/y, maximum width/height. Grounds stay open on all sides.
const PROPS:=[
	[6,3060,603,100,96],[6,3234,586,107,103],[6,3554,593,102,98],
	[6,3800,598,98,93],[6,3960,739,100,96],[6,3750,946,95,91],
	[6,3201,925,102,98],[6,3022,958,86,85],[6,3965,868,75,84],
	[5,3395,594,43,38],[7,3429,595,49,48],[5,3485,594,43,38],
	[0,3133,780,138,108],[1,3132,852,68,50],[5,3090,852,41,38],
	[5,3175,852,41,38],[1,3340,907,72,54],[1,3554,915,72,54],
	[5,3500,915,47,36],[5,3609,915,47,36],[1,3813,769,67,47],
	[5,3813,711,47,39],[5,3813,853,54,38],[6,3290,703,80,81],
	[4,3298,770,67,68],[2,3364,770,59,61],[3,3514,779,67,77],[3,3710,779,67,77]
]
var playing:=false
var sport:=""
var laps:=-1
var score:=0
var tries:=0
var finished:=false
var result:=""
var _timer:=0.0
var _flight:=0.0
var _launch:=Vector2.ZERO
var _end:=Vector2.ZERO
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
		return "초록 구간에 맞춰 Space   ·   세 번 중 두 번 성공   ·   Esc  그만두기"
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
	farm.travel.sport_day=farm.day
	var prior:int=farm.vitals.stamina
	farm.vitals.recover(RECOVERY,0,0)
	var amount:int=farm.vitals.stamina-prior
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
	score=0
	tries=0
	_timer=0
	_flight=0
	result=""
	finished=false
	_success=false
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

func marker()->float:
	# Reflect at either end so it's always possible to wait for another pass.
	var period:=1.18-0.11*tries
	return 1.0-absf(fposmod(_timer/period,2.0)-1.0)

func target()->float:
	if sport=="basket": return [0.61,0.36,0.70][mini(tries,2)]
	if sport=="bars": return [0.80,0.20,0.80][mini(tries,2)]
	return [0.33,0.68,0.45][mini(tries,2)]

func _radius()->float:
	return 0.125 if sport=="basket" else 0.14

func key(c,code:int)->void:
	if not playing: return
	if code==KEY_ESCAPE or (finished and code in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]):
		playing=false
		_flight=0
		_toast=0
		return
	if finished or _flight>0.0 or code not in [KEY_SPACE,KEY_E,KEY_ENTER,KEY_KP_ENTER]: return
	var offset:=marker()-target()
	_success=absf(offset)<=_radius()
	_launch=_hold(c.avatar)
	_end=RIM if _success else RIM+Vector2(29 if offset>0 else -31,14)
	_flight=0.88
	result="골인!" if _success and sport=="basket" else "좋아요!" if _success else "조금 일러요" if offset<0 else "조금 늦었어요"

func advance(c,delta:float)->void:
	if c.id!="village" or delta<=0 or not is_finite(delta): return
	_age+=delta
	_toast=maxf(0,_toast-delta)
	if not playing:
		_lap(c,delta)
		return
	if finished: return
	if _flight<=0:
		_timer+=delta
		return
	_flight=maxf(0,_flight-delta)
	if _flight>0: return
	if _success: score+=1
	tries+=1
	_timer=0
	if tries>=ROUNDS:
		finished=true
		result="운동 성공!    "+_reward(c) if score>=2 else "다음에는 천천히 호흡을 맞춰 봐요."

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
	c.draw_circle(Vector2(3550,783),7,Color("#efcf72b0"))

func _hold(foot:Vector2)->Vector2:
	return foot+Vector2(14 if foot.x<RIM.x else -14,-21)

func _court_ball(c)->void:
	var ball:=Vector2(3550,773)
	var air:=0.0
	if playing and sport=="basket":
		ball=_hold(c.avatar)
		if _flight>0:
			var u:=1.0-_flight/0.88
			ball=_launch.lerp(_end,u)
			air=4.0*40.0*u*(1.0-u)
			ball.y-=air
		elif finished: return
	var shadow:=ball+Vector2(0,air+9)
	if playing and sport=="basket": shadow.y=lerpf(c.avatar.y,779.0,1.0-_flight/0.88) if _flight>0 else c.avatar.y
	c._ellipse_shadow(shadow,11,5)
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
	c.scenery._ribbon(c,[14,3125,812,3351,813,3450,802,3490,801],16,1,shade)
	c.scenery._ribbon(c,[15,3450,620,3441,700,3450,802,3450,965],18,1,shade)
	c.scenery._ribbon(c,[15,3910,797,3827,796,3730,807],18,1,shade)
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
		if area.has_point(Vector2(3130,813)): _person(c,Vector2(3130,813),Vector2.LEFT,0,1,true)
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

func hud(c)->void:
	if not playing: return
	c._box(Rect2(112,231,416,62),"#183b35f5","#ecce8d")
	c._t(NAMES[sport]+"    %d / 3"%mini(tries+1,3),Vector2(125,250),166,13,PALE)
	c._t("성공  %d회"%score,Vector2(414,250),98,13,PALE,HORIZONTAL_ALIGNMENT_RIGHT)
	if finished or _flight>0.0:
		c._t(result,Vector2(128,278),384,14,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		c.draw_rect(Rect2(130,267,380,11),Color("#93a79a"))
		c.draw_rect(Rect2(130+380*(target()-_radius()),267,760*_radius(),11),Color("#70df8a"))
		c.draw_rect(Rect2(127+380*marker(),262,6,21),PALE)
		c._t("Space",Vector2(279,250),82,11,Color.WHITE,HORIZONTAL_ALIGNMENT_CENTER)
