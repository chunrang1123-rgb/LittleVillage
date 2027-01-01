extends Control
## A short, voluntary dive. Time at the farm is paused. Collected crystals
## remain local to this round until the swimmer reaches the yellow float.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const Log=preload("res://scripts/dive_log.gd")
const SceneArt=preload("res://scripts/dive_art.gd")
const AREAS:=["coast","creek","reservoir","river","dam","lake"]
const NAMES:=Log.NAMES
const HAZARDS:=["해파리","소용돌이","수초 덩굴","급류","물기둥"]
const CURRENT:=["해초 사이의 산호초","맑은 바위 여울","수련 아래 잔물결","오른쪽으로 흐르는 물살","옛 돌담 사이의 상승류"]
const PRIZES:=["새내기","금빛 오리발","광각 렌즈","물빛 잠수복"]
const SPOTS:=[
	[Vector2(153,244),Vector2(295,137),Vector2(565,246)],
	[Vector2(145,248),Vector2(316,157),Vector2(553,247)],
	[Vector2(177,120),Vector2(319,190),Vector2(525,236)],
	[Vector2(153,250),Vector2(335,152),Vector2(527,247)],
	[Vector2(150,244),Vector2(313,146),Vector2(539,167)]
]
const PHOTO_BUTTON:=Rect2(385,310,108,35)
const ALBUM_BUTTON:=Rect2(437,8,85,34)
const BOOST_BUTTON:=Rect2(501,310,119,35)
var album:=false
var photos:=0
var _velocity:=Vector2.ZERO
var _dash:=0.0
var _rest:=0.0
var _burst:=Vector2.ZERO
var _flash:=0.0
var _note:=""
var _memo:=0.0
var _target:=Vector2.ZERO
var _pointer:=false
var _pitch:=0.0
var _fin:=0.0
var _shake:=0.0
var _waiting:=false
var _review:=0
var _new_photos:=0
var _exposure:=-1
var _level:=0
var _streak:Array[Vector2]=[]
const HOME:=Vector2(110,91)
const ROCKS:=[Vector2(110,211),Vector2(320,250),Vector2(530,205)]
const RETURN:=Rect2(74,70,72,40)
const SEA:=Rect2(27,83,586,193)
const IVORY:=Color("#fffae9")
const HONEY:=Color("#ffdc81")
const MINT:=Color("#91ffdc")
const CORAL:=Color("#ff9285")
const INK:=Color("#13343c")
const SPEED:=102.0
const AIR:=12.0
var sound:=preload("res://scripts/outing_sounds.gd").new()
var _font:=SystemFont.new()
var _farm
var _index:=0
var _day:=0
var _clock:=0.0
var _held:={}
var _away:=false
var _right:=true
var _moving:=false
var _stung:=0.0
var _spark:=0.0
var _found:=[false,false,false]
var _status:=""
var started:=false
var finished:=false
var paid:=false
var carried:=0
var swimmer:=HOME
var oxygen:=AIR
var capacity:=AIR

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	add_child(sound)
	hide()
	set_process(false)

func open_view(farm,region:String,listen:=true)->bool:
	if visible or farm==null or region not in AREAS or farm.dive_day>=farm.day: return false
	_farm=farm
	_index=AREAS.find(region) if region!="lake" else 2
	album=false
	photos=0
	_velocity=Vector2.ZERO
	_dash=0
	_rest=0
	_burst=Vector2.ZERO
	_flash=0
	_note=""
	_memo=0
	_pointer=false
	_pitch=0
	_fin=0
	_shake=0
	_waiting=false
	_review=_index
	_new_photos=0
	_exposure=-1
	_streak.clear()
	_level=farm.dives.rank()
	_day=farm.day
	capacity=AIR+2.0*float(farm.career.bonus("water"))+2.0*float(farm.pathways.rank_for("dive"))
	if farm.frontier and farm.council.direction(farm.day)=="water":capacity+=3.0
	oxygen=capacity
	_held.clear()
	_found.fill(false)
	_right=true
	_moving=false
	_stung=0
	_spark=0
	_clock=0
	_status=""
	carried=0
	swimmer=HOME
	started=false
	finished=false
	paid=false
	sound.set_listening(listen)
	show()
	set_process(true)
	queue_redraw()
	return true

func close_view()->void:
	if not visible: return
	hide()
	set_process(false)
	album=false
	_held.clear()
	_farm=null
	sound.set_listening(false)
	closed.emit()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		_pointer=false
		_held.clear()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_away=false

func _choose(n:int)->void:
	if started or _index not in [2,4] or n not in [2,4]:return
	_index=n
	_review=n
	sound.play("skip")

func _browse()->void:
	if started and not finished:return
	album=not album
	_review=_index
	_held.clear()
	_pointer=false

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null: return
	get_viewport().set_input_as_handled()
	if _away:return
	if e is InputEventKey and not e.echo:
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		_held[k]=e.pressed
		if not e.pressed:return
		if k==KEY_B:
			_browse()
		elif album:
			if k==KEY_ESCAPE or k==KEY_ENTER:_browse()
			elif k in [KEY_A,KEY_LEFT,KEY_UP]:_review=posmod(_review-1,5)
			elif k in [KEY_D,KEY_RIGHT,KEY_DOWN]:_review=posmod(_review+1,5)
		elif k==KEY_ESCAPE or (finished and k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]):close_view()
		elif k in [KEY_1,KEY_KP_1]:_choose(2)
		elif k in [KEY_2,KEY_KP_2]:_choose(4)
		elif k==KEY_SHIFT:_kick()
		elif k in [KEY_SPACE,KEY_E]:_capture()
		elif k in [KEY_A,KEY_W,KEY_S,KEY_D,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT]:
			_pointer=false
			if _held.get(KEY_SHIFT,false) and not started:_kick()
	elif e is InputEventMouseButton and e.pressed:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if e.button_index==MOUSE_BUTTON_RIGHT:
			if album:_browse()
			elif not finished:_capture()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if Rect2(535,10,91,36).has_point(p):
				if album:_browse()
				else:close_view()
			elif ALBUM_BUTTON.has_point(p):_browse()
			elif album:
				if Rect2(42,93,556,170).has_point(p):_review=posmod(_review+(1 if p.x>320 else -1),5)
			elif finished:close_view()
			elif PHOTO_BUTTON.has_point(p):_capture()
			elif BOOST_BUTTON.has_point(p):_kick()
			elif _index in [2,4] and p.y>=300:_choose(2 if p.x<92 else 4)
			elif p.y>=52 and p.y<=297:
				_pointer=true
				_target=p.clamp(SEA.position,SEA.end)

func _direction()->Vector2:
	if _pointer:
		if swimmer.distance_to(_target)>4:return swimmer.direction_to(_target)
		_pointer=false
	return Vector2(_down(KEY_D,KEY_RIGHT)-_down(KEY_A,KEY_LEFT),_down(KEY_S,KEY_DOWN)-_down(KEY_W,KEY_UP)).normalized()

func _kick()->void:
	if finished or _rest>0:return
	var dir:=_direction()
	if dir==Vector2.ZERO:
		if not started:return
		dir=Vector2.RIGHT if _right else Vector2.LEFT
	_burst=dir
	_dash=0.28
	_rest=_farm.dives.kick_delay()
	_shake=.08
	sound.play("splash")

func subject(i:int)->Vector2:
	var p:Vector2=SPOTS[_index][i]
	if i==1:
		p.x+=sin(_clock*1.4)*28
		p.y+=sin(_clock*2.6)*8
	return p

func nearby()->int:
	for j in 3:
		if (photos&(1<<j))==0 and subject(j).distance_to(swimmer)<=_farm.dives.photo_radius():return j
	return -1

func _capture()->void:
	if not started or finished:return
	var i:=nearby()
	if i<0:
		_note="하얀 모서리 안의 피사체에 가까이 다가가세요."
		_memo=.68
		return
	_exposure=i
	photos|=1<<i
	_flash=.21
	_memo=1.15
	_note=Log.FINDS[_index][i]+" 촬영  ·  부표로 돌아오면 도감에 남아요."
	sound.play("skip")

func _finish()->void:
	if finished: return
	finished=true
	_moving=false
	_held.clear()
	if oxygen<=0: _status="공기가 다 떨어져 빈손으로 돌아왔어요."
	elif (carried<1 and photos==0) or _day!=_farm.day or _farm.dive_day>=_farm.day: _status="오늘은 더 가져갈 수 없어요."
	elif carried>0 and not _farm.add_item("quartz",carried): _status="가방을 비우고 다시 잠수하세요."
	else:
		_farm.dive_day=_day
		_farm.train_class("dive",2)
		paid=true
		var before:int=_farm.dives.total()
		_farm.dives.commit(_day,_index,photos,carried)
		_new_photos=_farm.dives.total()-before
		_status="석영 %d개    ·    새 사진 %d장    ·    도감 %d / 15"%[carried,_new_photos,_farm.dives.total()]
		if _farm.frontier and carried>0:
			# Keep the original haul if only one inventory slot was free.
			var shell:bool=_farm.add_item("river_shell",1)
			_status="석영 %d개  ·  %s  ·  새 사진 %d장"%[carried,"물빛 조가비 1개" if shell else "가방이 차서 조가비는 두고 왔어요",_new_photos]
	sound.play("splash")

func hazard(i:int)->Vector2:
	if _index==3:return Vector2(205+214*i+sin(_clock*2.1+i)*40,202-51*cos(_clock*1.6+i*2))
	if _index==4:return Vector2(219+181*i+sin(_clock*2.1+i)*13,190+cos(2.5*_clock+3*i)*69)
	return Vector2(225+195*i+sin(_clock*1.5+i)*14,190+sin(_clock*1.8+i*2.6)*58)

func _swim(dt:float,dir:Vector2)->void:
	oxygen=maxf(0.0,oxygen-dt)
	_stung=maxf(0.0,_stung-dt)
	_spark=maxf(0.0,_spark-dt)
	if oxygen<=0:
		_finish()
		return
	_rest=maxf(0,_rest-dt)
	_dash=maxf(0,_dash-dt)
	_shake=maxf(0,_shake-dt)
	_flash=maxf(0,_flash-dt)
	_memo=maxf(0,_memo-dt)
	# Drag is integrated in fixed sub-steps. A kick briefly displaces the
	# swimmer through the current, without using the simulation random stream.
	var flow:=Vector2.ZERO
	if _index==3:flow.x=14+5*sin(_clock*2+swimmer.y*.05)
	if _index==4 and swimmer.x>174:flow.y=-8-7*sin(_clock*2)
	_velocity=_velocity.lerp(dir*SPEED+flow,1-exp(-23.0*dt))
	var v:=_velocity
	if _dash>0:v=_burst*(SPEED+166*sqrt(_dash/.28))
	swimmer=(swimmer+v*dt).clamp(SEA.position,SEA.end)
	_pitch=lerpf(_pitch,clampf(v.y*.006,-.95,.95),1-exp(-11*dt))
	_fin+=dt*(16 if _dash>0 else 9.5 if _moving else 3.0)
	if _dash>0:_streak.push_front(swimmer)
	elif not _streak.is_empty():_streak.pop_back()
	if _streak.size()>12:_streak.pop_back()
	if _stung<=0 and _dash<=0:
		for i in 2:
			if swimmer.distance_to(hazard(i))<21:
				_stung=1.5
				_shake=.23
				oxygen=maxf(0.0,oxygen-2.0)
				sound.play("hit")
				if oxygen<=0:
					_finish()
					return
				break
	for i in ROCKS.size():
		if not _found[i] and swimmer.distance_to(ROCKS[i])<22:
			_found[i]=true
			carried+=1
			_spark=0.65
			sound.play("skip")
	if (carried>0 or photos>0) and RETURN.has_point(swimmer): _finish()

func _down(a:int,b:int)->int:
	return int(_held.get(a,false) or _held.get(b,false))

func _process(delta:float)->void:
	if not visible or _away or _farm==null or not is_finite(delta) or delta<=0: return
	if album or finished:
		queue_redraw()
		return
	var dir:=_direction()
	_moving=dir!=Vector2.ZERO
	if _moving or _dash>0: started=true
	if dir.x!=0: _right=dir.x>0
	if started:
		# Short steps let a fast diagonal swim touch pickups at low frame rates.
		var left:=minf(delta,capacity+1.0)
		while left>0.000001 and not finished:
			var dt:=minf(left,1.0/60)
			_clock+=dt
			_swim(dt,dir)
			left-=dt
	else: _clock+=delta
	queue_redraw()

func _text(t:String,x:float,y:float,w:float,px:int,color:Color=IVORY,center:=false)->void:
	var align:=HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(_font,Vector2(x,y),t,align,w,px,color)

func _bar(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func _plant(x:float,y:float,h:float,offset:int)->void:
	for i in 3:
		var p:=Vector2(x+i*4,y)
		for k in 6:
			var q:=p+Vector2(sin(_clock*1.65+offset+i+k*.35)*2.7,-h*(4+i%2)*0.035)
			draw_line(p.round(),q.round(),Color("#298a79") if i%2 else Color("#40b086"),3)
			if k%2==0: draw_line(q,q+Vector2(5 if (i+k)%3 else -5,-6),Color("#60c994"),3)
			p=q

func _water()->void:
	var top:Color=SceneArt.TOP[_index]
	for i in 24: _bar(0,53+10*i,640,11,top.lerp(SceneArt.BASE[_index],float(i)/23.0))
	SceneArt.backdrop(self)
	for i in 6:
		var x:=float(96*i+20)+sin(_clock*0.7+i)*8
		draw_colored_polygon(PackedVector2Array([Vector2(x,54),Vector2(x+27,54),Vector2(x-12,273),Vector2(x-102,273)]),Color("#b3f3c715"))
	for i in 42:
		_bar(fposmod(i*53+_clock*7,660)-10,54+(i%4)*3+sin(i+_clock*1.9)*2,6+i%7*3,2,Color("#c1ffefbb"))
		var p:=Vector2(fposmod(i*72.6+sin(_clock*1.5+i)*6,640),286-fposmod(i*47.8+_clock*(13+i%5),215))
		draw_circle(p,0.8+i%3*.65,Color("#d6fff088"),false,0.7)
	for i in 7:
		var x:=fposmod(96*i+_clock*(12+i)*(1 if i%2 else -1),730)-60
		Art.sprite(self,"fishes",i%6,Rect2(x,93+posmod(i*46,150)+sin(_clock*1.5+i)*5,37+i%3*8,18),Color(0.65,1,1,0.55),true,i%2==1)
	for i in 33:
		var y:=285+roundf(5*sin(i*0.72))
		_bar(i*20,y,21,25,Color("#225662"))
		_bar(i*20,y,21,3,Color("#539889"))
		if i%5==1: _plant(i*20,y+3,44+i%4*9,i)
		if i%3==1: Art.sprite(self,"mine_props",14,Rect2(i*20-12,y-23,52,34),Color("#75918b"))
	for i in 2:
		var p:=hazard(i)
		if _index==0:
			for n in 4:
				for j in 3: _bar(p.x-9+6*n+sin(_clock*4+j)*2,p.y+2+j*4,2,6,CORAL)
			draw_circle(p-Vector2(0,4),12,Color("#f795a6cc"))
			_bar(p.x-13,p.y-1,26,5,Color("#ffbbad"))
			_bar(p.x-7,p.y-12,7,3,IVORY)
		elif _index==2:
			for j in 5:
				var v:=Vector2.from_angle(TAU*j/5+_clock)*13
				draw_line(p,p+v,CORAL,3)
				draw_circle(p+v,4,Color("bb6b52"))
		elif _index==4:
			for j in 4:
				var y:=p.y+12-fposmod(_clock*42+8*j,26)
				for side in [-1,1]:draw_line(Vector2(p.x+side*9,y+6),Vector2(p.x,y),CORAL,2.2)
		else:
			for n in 3:
				var angle:=_clock*3+n*2.1
				draw_arc(p,17-n*4,angle,angle+4,16,CORAL,2.0)
		draw_circle(p,21,Color("#ffd8a885"),false,1.0)
	for i in ROCKS.size():
		if _found[i]: continue
		var p:Vector2=ROCKS[i]
		draw_circle(p,20+sin(4*_clock+i)*2,Color("#ffe7a633"))
		draw_arc(p,21,_clock*2,_clock*2+4.5,24,HONEY,1.2)
		Art.sprite(self,"mine_props",2,Rect2(p-Vector2(16,15),Vector2(32,29)))
		_bar(p.x+9,p.y-20,2,10,IVORY)
		_bar(p.x+5,p.y-16,10,2,IVORY)
	SceneArt.targets(self)
	# The pennant is visible above the water even while the swimmer is below.
	draw_rect(RETURN,Color("#ffdd7435"))
	draw_rect(RETURN,HONEY,false,1.0)
	_bar(100,50,3,22,INK)
	_bar(103,50,20,10,HONEY)
	_bar(92,68,36,7,Color("#e78432"))
	_bar(95,65,30,5,HONEY)
	_bar(50,73,42,17,INK)
	_text("귀환",50,85,42,11,HONEY,true)

func _diver()->void:
	var p:=swimmer.round()
	var mirror:=1.0 if _right else -1.0
	var tilt:=mirror*_pitch
	var fin:=HONEY if _level>0 else Color("ef9950")
	var suit:=Color("40ccf0") if _level>2 else Color("4383a1")
	for j in _streak.size():
		var at:=_streak[j]
		draw_circle(at,10-.58*j,Color(.75,1,.95,.42-.028*j))
	draw_set_transform(p,tilt,Vector2(mirror,1))
	# Opposed thigh strokes, delayed knee flexion and flexible fin tips.
	for side in [-1,1]:
		var upper:=Vector2(-10,side*3)
		var knee:=upper+Vector2(-9,side*(1+sin(_fin)*4))
		var ankle:=knee+Vector2(-8,side*(1+sin(_fin-.64)*4)-2)
		var toe:=ankle+Vector2(-11,side*sin(_fin-1.1)*3)
		draw_line(upper,knee,INK,6)
		draw_line(knee,ankle,INK,5)
		draw_line(ankle,toe,fin if _level>0 else Color("f6a450"),5)
		draw_line(toe-Vector2(2,0),toe+Vector2(3,0),HONEY,7)
	_bar(-14,-7,22,15,INK)
	_bar(-12,-11,15,7,Color("#b3dcda"))
	_bar(-7,-11,4,7,Color("#497780"))
	_bar(-10,3,11,3,suit)
	_bar(-2,4,14,4,Color("#eb914b"))
	_bar(8,6,9,4,HONEY)
	_bar(3,-10,17,15,INK)
	_bar(6,-13,11,4,INK)
	_bar(8,-9,14,10,HONEY)
	_bar(10,-7,10,6,Color("#58cde2"))
	_bar(11,-7,4,2,IVORY)
	_bar(16,0,8,4,INK)
	_bar(13,6,10,6,INK)
	_bar(21,7,4,4,MINT)
	if started and not finished:
		var glow:=Color(.74,1,.88,.22 if _level>=2 else .13)
		var reach:float=_farm.dives.photo_radius()
		draw_colored_polygon(PackedVector2Array([Vector2(25,8),Vector2(reach+24,-13),Vector2(reach+24,27)]),glow)
	draw_set_transform(Vector2.ZERO)
	var face:=p+Vector2(21*mirror,1).rotated(tilt)
	for i in 5:
		var h:=fposmod(_clock*32+i*9,43)
		if face.y-h>64:draw_circle(face+Vector2(sin(h/6)*3,-h),1+h/16.0,IVORY,false,0.8)
	if _stung>0.75:draw_circle(p,25,CORAL,false,2.0)
	if _spark>0:
		var r:=22+14*(1-_spark/0.65)
		draw_circle(p,r,Color(HONEY,_spark),false,2.0)
		for i in 8:
			var ray:=Vector2.from_angle(i*TAU/8+_spark)
			draw_line(p+r*ray,p+(r+5)*ray,HONEY,2)
		_text("+1",p.x-15,p.y-18-(.65-_spark)*35,30,12,HONEY,true)
	if _dash>0:draw_circle(p,24,MINT,false,1.5)

func _expose()->void:
	if _flash>0:_bar(0,52,640,244,Color(1,1,1,_flash*2.9))
	if _memo<=0 or _exposure<0 or _note.begins_with("하얀"):return
	# A viewfinder snaps shut and the print develops on the opposite side.
	var x:=462 if swimmer.x<326 else 22
	_bar(x,101,156,143,Color("f7ecd3"))
	_bar(x+6,107,144,103,SceneArt.BASE[_index])
	draw_set_transform(Vector2(x+78,156),-.05,Vector2.ONE*2.12)
	SceneArt.icon(self,Vector2.ZERO,_index,_exposure)
	draw_set_transform(Vector2.ZERO)
	_text(Log.FINDS[_index][_exposure],x,231,156,13,INK,true)

func _draw()->void:
	if not visible or _farm==null:return
	draw_rect(Rect2(0,0,640,360),INK)
	if _shake>0 and not finished:
		var d:=Vector2(cos(_clock*91),sin(_clock*77))*11*_shake
		draw_set_transform(d)
	_water()
	draw_set_transform(Vector2.ZERO)
	_diver()
	if not finished:_expose()
	_bar(0,0,640,49,INK)
	_text(NAMES[_index],16,30,121,16,HONEY)
	_text("공기 %.1f초"%oxygen,139,29,80,11)
	_bar(217,21,102,9,Color("#0c222d"))
	_bar(218,22,100*oxygen/capacity,7,MINT if oxygen>4 else CORAL)
	_text("석영  %d / 3"%carried,322,30,105,13,HONEY,true)
	_bar(435,11,90,28,Color("#276159"))
	_text("B  사진첩" if not started or finished else "사진  %d / 3"%[0,1,1,2,1,2,2,3][photos],435,30,90,12,IVORY,true)
	_bar(535,11,91,28,Color("#2c5b63"))
	_text("Esc  닫기" if finished or album else "Esc  취소",535,30,91,12,IVORY,true)
	_bar(0,299,640,61,INK)
	if album:
		SceneArt.notebook(self)
		return
	if finished:
		_bar(122,114,396,130,INK)
		draw_rect(Rect2(122,114,396,130),HONEY,false,2)
		_text("부표로 돌아왔어요!" if paid else "잠수 종료",122,150,396,18,HONEY,true)
		_text(_status,122,182,396,13,IVORY,true)
		var next_rank:int=_farm.dives.rank()
		var detail:="잠수 준비를 마치면 물가에서 다시 도전하세요."
		if paid:
			detail="공기 %.1f초 남음   ·   B  방금 찍은 사진 보기"%oxygen
			if next_rank>_level:detail="새 장비   ·   "+PRIZES[next_rank]+" 적용!"
		_text(detail,122,215,396,12,MINT,true)
		_text("B   사진첩      ·      Enter   물가로 돌아가기",0,335,640,14,HONEY,true)
		return
	var goal:="석영에 닿거나 흰 테두리 가까이에서 촬영하세요."
	if carried or photos:goal="노란 부표로 돌아가세요. 공기가 모자라면 기록을 잃어요."
	if not started:goal=CURRENT[_index]+"   ·   방향키나 클릭으로 출발"
	if _stung>.7:goal=HAZARDS[_index]+"에 닿았어요! 공기 −2초"
	elif _memo>0:goal=_note
	elif started and nearby()>=0:goal="Space  "+Log.FINDS[_index][nearby()]+" 촬영"
	_text(goal,16,321,367,12,CORAL if _stung>.7 else HONEY)
	var help:="WASD  수영    ·    석영 수집    ·    노란 부표로 귀환"
	if not started and _index in [2,4]:help="1  호수         2  댐         ·     잠수 전 장소를 고르세요."
	elif started:help="방향키  수영     ·    Shift  회피     ·     "+HAZARDS[_index]+" 주의"
	_text(help,16,344,367,11,IVORY)
	_bar(385,310,108,35,Color("237c76") if nearby()>=0 else Color("305366"))
	_text("Space  촬영",385,333,108,12,IVORY,true)
	_bar(501,310,119,35,Color("8f552d") if _rest<=0 else Color("325057"))
	_bar(501,343,119*(1-_rest/_farm.dives.kick_delay()),2,HONEY)
	_text("Shift  힘차게" if _rest<=0 else "재충전 %.1f초"%_rest,501,333,119,12,IVORY,true)
