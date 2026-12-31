extends Control
## A short, voluntary dive. Time at the farm is paused. Collected crystals
## remain local to this round until the swimmer reaches the yellow float.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const AREAS:=["coast","creek","reservoir"]
const NAMES:=["동쪽 바닷가","골짜기 계곡","산울 저수지"]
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
	_index=AREAS.find(region)
	_day=farm.day
	capacity=AIR+2.0*float(farm.career.bonus("water"))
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
	_held.clear()
	_farm=null
	sound.set_listening(false)
	closed.emit()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		_held.clear()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_away=false

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null: return
	get_viewport().set_input_as_handled()
	if _away: return
	if e is InputEventKey:
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if not e.echo:
			_held[k]=e.pressed
			if e.pressed and (k==KEY_ESCAPE or (finished and k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE])): close_view()
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if Rect2(535,13,91,31).has_point(p) or finished: close_view()

func _finish()->void:
	if finished: return
	finished=true
	_moving=false
	_held.clear()
	if oxygen<=0: _status="공기가 다 떨어져 빈손으로 돌아왔어요."
	elif carried<1 or _day!=_farm.day or _farm.dive_day>=_farm.day: _status="오늘은 더 가져갈 수 없어요."
	elif not _farm.add_item("quartz",carried): _status="가방을 비우고 다시 잠수하세요."
	else:
		_farm.dive_day=_day
		_farm.train_class("water",2)
		paid=true
		_status="석영 %d개를 가방에 넣었어요."%carried
	sound.play("splash")

func hazard(i:int)->Vector2:
	return Vector2(225+195*i+sin(_clock*1.5+i)*14,190+sin(_clock*1.8+i*2.6)*58)

func _swim(dt:float,dir:Vector2)->void:
	oxygen=maxf(0.0,oxygen-dt)
	_stung=maxf(0.0,_stung-dt)
	_spark=maxf(0.0,_spark-dt)
	if oxygen<=0:
		_finish()
		return
	swimmer=(swimmer+dir*SPEED*dt).clamp(SEA.position,SEA.end)
	if _stung<=0:
		for i in 2:
			if swimmer.distance_to(hazard(i))<21:
				_stung=1.5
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
	if carried>0 and RETURN.has_point(swimmer): _finish()

func _down(a:int,b:int)->int:
	return int(_held.get(a,false) or _held.get(b,false))

func _process(delta:float)->void:
	if not visible or _away or _farm==null or finished or not is_finite(delta) or delta<=0: return
	var dir:=Vector2(_down(KEY_D,KEY_RIGHT)-_down(KEY_A,KEY_LEFT),_down(KEY_S,KEY_DOWN)-_down(KEY_W,KEY_UP)).normalized()
	_moving=dir!=Vector2.ZERO
	if _moving: started=true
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
	var top:=Color("#3fb8c6") if _index==0 else Color("#45b7a7")
	for i in 24: _bar(0,53+10*i,640,11,top.lerp(Color("#0d3652"),float(i)/23.0))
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
	var kick:=roundi(sin(_clock*(12 if _moving else 3))*3)
	draw_set_transform(p,0.0,Vector2(1.0 if _right else -1.0,1))
	for side in [-1,1]:
		_bar(-21,side*(4+kick)-2,11,5,INK)
		_bar(-29,side*(5+kick)-2,10,5,Color("#f4a747"))
		_bar(-31,side*(6+kick)-2,5,5,HONEY)
	_bar(-14,-7,22,15,INK)
	_bar(-12,-11,15,7,Color("#b3dcda"))
	_bar(-7,-11,4,7,Color("#497780"))
	_bar(-10,3,11,3,Color("#49869c"))
	_bar(-2,4,14,4,Color("#eb914b"))
	_bar(8,6,9,4,HONEY)
	_bar(3,-10,17,15,INK)
	_bar(6,-13,11,4,INK)
	_bar(8,-9,14,10,HONEY)
	_bar(10,-7,10,6,Color("#58cde2"))
	_bar(11,-7,4,2,IVORY)
	_bar(16,0,8,4,INK)
	draw_set_transform(Vector2.ZERO)
	for i in 4:
		var h:=fposmod(_clock*32+i*9,36)
		if p.y-h>64: draw_circle(p+Vector2((20 if _right else -20)+sin(h/6)*3,-h),1+h/16.0,IVORY,false,0.8)
	if _stung>0.75: draw_circle(p,25,CORAL,false,2.0)
	if _spark>0: draw_circle(p,22+14*(1-_spark/0.65),Color(HONEY,_spark),false,2.0)

func _draw()->void:
	if not visible or _farm==null: return
	draw_rect(Rect2(0,0,640,360),INK)
	_water()
	_diver()
	_bar(0,0,640,49,INK)
	_text(NAMES[_index]+" 잠수",18,31,162,16,HONEY)
	_text("공기 %.1f초"%oxygen,190,31,92,12)
	_bar(270,21,144,10,Color("#0c222d"))
	_bar(271,22,142*oxygen/capacity,8,MINT if oxygen>4 else CORAL)
	_text("석영  %d / 3"%carried,433,31,96,13,HONEY,true)
	_bar(535,13,91,28,Color("#2c5b63"))
	_text("Esc  닫기" if finished else "Esc  취소",535,31,91,12,IVORY,true)
	_bar(0,300,640,60,INK)
	var hazard_name:="해파리" if _index==0 else "소용돌이"
	if finished:
		_bar(159,131,322,86,INK)
		draw_rect(Rect2(159,131,322,86),HONEY,false,2)
		_text("무사히 귀환했어요!" if paid else "잠수 종료",161,164,318,17,HONEY,true)
		_text(_status,161,194,318,13,IVORY,true)
		_text("Enter  물가로 돌아가기",0,335,640,14,HONEY,true)
	else:
		var goal:="석영을 찾아 헤엄치세요." if carried==0 else "노란 부표로 돌아오면 석영 %d개를 얻어요."%carried
		if not started: goal="방향키로 출발하세요. 움직이기 전에는 공기가 줄지 않아요."
		if _stung>0.7: goal=hazard_name+"에 닿았어요! 공기 −2초"
		_text(goal,8,324,624,14,CORAL if _stung>0.7 else HONEY,true)
		_text("WASD / 방향키  수영   ·   석영에 닿으면 수집   ·   노란 부표로 귀환   ·   "+hazard_name+" 주의",8,346,624,11,IVORY,true)
