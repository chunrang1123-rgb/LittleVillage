extends Control
## Winter shuttle, course selector and shared six-snowflake scorecard.
signal closed
const Log=preload("res://scripts/winter_log.gd")
const Ice=preload("res://scripts/winter_ice.gd")
const Snow=preload("res://scripts/winter_snow.gd")
const Vista=preload("res://scripts/winter_vista.gd")
const INK:=Color("21364a")
const SKY:=Color("badbe7")
const GOLD:=Color("ffd072")
const WOOD:=Color("934534")
const PALE:=Color("fff9df")
const JADE:=Color("23756d")
const BLUE:=Color("355573")
const TIPS:=[
	"두 손에 송곳을 쥐고, 한쪽씩 힘차게 밀어 보세요.",
	"팽이채를 감았다가 때를 맞춰 툭! 연달아 맞힐수록 빨라져요.",
	"눈꽃 여덟 송이를 지나는 길에 나만의 곡선을 남겨요.",
	"깃문 열 개가 기다려요. 회전하기 전에 다음 깃발을 보세요.",
	"도약을 준비하고 네 번의 점프대에서 공중 회전을 해 보세요.",
	"별을 모아 달리다가 도착 매트에 딱 맞춰 멈춰 보세요."
]
var f
var logbook
var sport
var playing:=false
var choice:=0
var snow:=false
var clock:=0.0
var result:=""
var last_score:=-1
var _rest:=0.0
var _focused:=true
var _enabled:=false
var _held:={}
var _flash:=0.0
var art:=Vista.new()
var sounds:=preload("res://scripts/outing_sounds.gd").new()
var font:=SystemFont.new()

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter=TEXTURE_FILTER_NEAREST
	mouse_filter=MOUSE_FILTER_STOP
	font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(sounds)

func open_view(farm,slopes:bool,audio:bool)->bool:
	if not Log.winter(farm.day):return false
	f=farm
	logbook=f.winter_log
	clock=0
	_enabled=audio
	sounds.set_listening(audio and _focused)
	_select(slopes,0)
	show()
	set_process(true)
	queue_redraw()
	return true

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_focused=false
		_release()
		if sounds:sounds.set_listening(false)
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_focused=true
		if sounds and visible:sounds.set_listening(_enabled)

func _release()->void:
	if playing and sport!=null:
		for k in _held:sport.key(k,false)
		sport.pointer(Vector2.ZERO,false)
	_held.clear()

func close_view()->void:
	_release()
	playing=false
	hide()
	set_process(false)
	sounds.set_listening(false)
	sport=null
	f=null
	logbook=null
	closed.emit()

func _id()->int:return choice+(3 if snow else 0)

func _select(slope:bool,i:int)->void:
	_release()
	playing=false
	snow=slope
	choice=posmod(i,3)
	result=""
	last_score=-1
	_rest=0.0
	sport=Snow.new() if snow else Ice.new()
	sport.start(choice)
	queue_redraw()

func _start()->void:
	if _rest>0 or playing:return
	_held.clear()
	_flash=0.0
	sport.start(choice)
	playing=true
	sounds.play("throw")

func _feedback()->void:
	var now:float=sport.flash
	if now>_flash and not sport.done:
		if snow:sounds.play("snow" if sport.gain>0 else "hit")
		elif sport.positive:sounds.play(["snow","hit","spin"][choice])
	_flash=now

func _process(dt:float)->void:
	if not _focused or not visible:return
	dt=minf(.125,dt)
	clock+=dt
	_rest=maxf(0,_rest-dt)
	if playing:
		sport.tick(dt)
		_feedback()
		if sport.done:
			last_score=sport.score
			playing=false
			_held.clear()
			result=logbook.finish(f,_id(),last_score)
			sounds.play("spin" if last_score>=Log.TARGET else "snow")
			_rest=.4
	queue_redraw()

func _key(k:int,pressed:bool)->void:
	if pressed and k in [KEY_ESCAPE,KEY_F11]:
		if playing:_select(snow,choice)
		else:close_view()
		return
	if playing:
		if pressed:_held[k]=true
		else:_held.erase(k)
		sport.key(k,pressed)
		_feedback()
		return
	if not pressed:return
	match k:
		KEY_TAB:_select(not snow,0)
		KEY_LEFT,KEY_A:_select(snow,choice-1)
		KEY_RIGHT,KEY_D:_select(snow,choice+1)
		KEY_1,KEY_2,KEY_3:_select(snow,k-KEY_1)
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:_start()

func _input(e:InputEvent)->void:
	if not visible or not _focused:return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.echo:_key(e.physical_keycode if e.physical_keycode else e.keycode,e.pressed)
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if e.button_index==MOUSE_BUTTON_RIGHT and e.pressed:_key(KEY_ESCAPE,true)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed and p.y<32 and p.x>558:_key(KEY_ESCAPE,true)
			elif playing:
				if not e.pressed or p.y>=32 and p.y<=312:sport.pointer(p,e.pressed)
				_feedback()
			elif e.pressed:
				if p.y<32 and p.x<315:_select(p.x>150,0)
				elif p.y>=197 and p.y<=257:_select(snow,clampi(int((p.x-9)/208),0,2))
				elif p.y>=310:
					if p.x>407:_start()
					else:_key(KEY_TAB,true)

func b(x:float,y:float,w:float,height:float,col:Color)->void:
	draw_rect(Rect2(round(x),round(y),round(w),round(height)),col)

func txt(s:String,x:float,y:float,w:float,px:int,col:Color,mid:=false)->void:
	while px>10 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:px-=1
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER if mid else HORIZONTAL_ALIGNMENT_LEFT,w,px,col)

func _chip(x:int,y:int,w:int,height:int,col:Color)->void:
	b(x+3,y,w-6,height,col)
	b(x,y+3,w,height-6,col)
	b(x+2,y+height-3,w-4,3,col.darkened(.15))

func _seal(x:int,y:int,done:bool)->void:
	var col:=Color("ffec9a") if done else Color("61879a")
	draw_circle(Vector2(x,y),9,JADE if done else INK)
	for a in 3:
		var dir:=Vector2.RIGHT.rotated(PI*a/3)
		draw_line(Vector2(x,y)-dir*6,Vector2(x,y)+dir*6,col,2)
	b(x-1,y-1,3,3,PALE if done else BLUE)

func _draw()->void:
	if not visible or f==null:return
	b(0,0,640,360,INK)
	if playing:
		sport.paint(self)
		b(0,312,640,48,INK)
		txt(sport.hint(),14,334,610,15,PALE,true)
		txt("60점 이상이면 눈꽃 한 송이   ·   Esc  종목으로 돌아가기",18,351,604,11,SKY,true)
	else:
		art.paint(self,snow,choice)
		b(0,196,640,164,INK)
		for i in 3:
			var x:=10+i*208
			var idx:=i+(3 if snow else 0)
			var active:=i==choice
			var mark:int=logbook.score(f.day,idx)
			_chip(x,201,202,53,GOLD if active else BLUE)
			txt(str(i+1)+"   "+Log.TITLES[idx],x+12,222,154,15,INK if active else PALE)
			txt("올겨울 %d점     최고 %d점"%[mark,logbook.best[idx]],x+12,243,180,12,WOOD if active else SKY)
			_seal(x+178,219,mark>=Log.TARGET)
		var won:int=logbook.stamps(f.day)
		if last_score>=0:
			txt("%s  %d점     ·     눈꽃 %d / 6"%[Log.TITLES[_id()],last_score,won],14,277,612,16,GOLD,true)
			txt(result,12,299,616,13,PALE,true)
		else:
			txt(TIPS[_id()],12,275,616,14,PALE,true)
			txt(sport.hint(),12,297,616,13,GOLD,true)
		_chip(12,312,386,38,BLUE)
		txt("Tab  "+("빙상장으로" if snow else "스키장으로")+"    ·    6종목 60점 이상이면 눈꽃등",17,336,375,13,PALE,true)
		_chip(407,312,221,38,JADE if _rest<=0 else BLUE)
		txt("Space   "+("한 번 더" if last_score>=0 else "시작하기"),410,336,215,15,PALE,true)
	b(0,0,640,32,INK)
	if playing:
		txt(Log.TITLES[_id()],15,22,205,17,GOLD)
		txt("현재 %d점    ·    최고 %d점"%[sport.score,logbook.best[_id()]],238,22,245,14,PALE,true)
	else:
		for j in 2:
			var x:=8+j*145
			var active:bool=snow==(j==1)
			_chip(x,4,142,25,JADE if active else BLUE)
			txt(["솔내공원 빙상장","산마루 스키장"][j],x,21,142,13,PALE,true)
		txt("겨울 %d일    눈꽃 %d / 6    기념등 %d개"%[f.season_day(),logbook.stamps(f.day),logbook.lanterns],308,21,240,12,SKY,true)
	txt("Esc  "+("그만" if playing else "닫기"),555,21,77,12,PALE,true)
