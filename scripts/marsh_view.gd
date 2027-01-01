extends Control
signal closed
const Record=preload("res://scripts/marsh.gd")
const Art=preload("res://scripts/marsh_art.gd")
const Sound=preload("res://scripts/neighborhood_sound.gd")
enum {PICK,PLAY,CAUGHT,FREE}
const GOLD:=Color("ffda8b")
const PALE:=Color("fff1ce")
const INK:=Color("163836")
const TEAL:=Color("206552")
const MINT:=Color("abe3bf")
const BRICK:=Color("9f492f")
const SEASONS:=["봄","여름","가을","겨울"]
const ACTION:=[ "잎사귀 건너기", "흙탕물 속 뜰채", "바람을 타는 뜀뛰기" ]
const PADS:=[146,320,494]
var art:=Art.new()
var _font:=SystemFont.new()
var _voice:=AudioStreamPlayer.new()
var audio:=false
var f
var journal
var idx:=0
var mode:=PICK
var clock:=0.0
var elapsed:=0.0
var message:=""
var warning:=""
var ttl:=0.0
var net:=320.0
var goal:=320.0
var focus:=0.0
var band:=false
var left:=false
var right:=false
var hold:=false
var leap:=0.0
var last_pad:=0
var pad:=0
var hops:=0

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_voice.volume_db=-16
	add_child(_voice)

func _note(rate:float)->void:
	if not audio:return
	if not _voice.stream:_voice.stream=Sound.sound("bell")
	_voice.pitch_scale=rate
	_voice.play()

func reset()->void:
	mode=PICK
	elapsed=0
	message=""
	warning=""
	ttl=0
	leap=0
	pad=(int(f.day)+1)%3
	last_pad=pad
	hops=0
	band=false
	net=320
	goal=320
	focus=0
	clear_keys()

func clear_keys()->void:
	hold=false
	left=false
	right=false

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:clear_keys()

func open_view(farm,sound_on:=true)->void:
	f=farm
	journal=f.paddy.marsh
	audio=sound_on and DisplayServer.get_name()!="headless"
	clock=0
	idx=mini(2,f._season_index())
	for i in 3:
		if journal.first[i]==0 and Record.in_season(f.day,i):
			idx=i
			break
	reset()
	show()
	set_process(true)
	queue_redraw()

func close_view()->void:
	if not visible:return
	_voice.stop()
	clear_keys()
	hide()
	set_process(false)
	closed.emit()

func available()->bool:
	return not Record.resting(f) and Record.in_season(f.day,idx)

func _say(line:String)->void:
	warning=line
	ttl=1.2

func _back()->void:
	if mode==PICK:close_view()
	else:reset()

func _won()->void:
	mode=CAUGHT
	elapsed=0
	clear_keys()
	ttl=0
	_note(1.68)

func _act()->void:
	match mode:
		PICK:
			if not available():return
			reset()
			mode=PLAY
			_note(.8)
		PLAY:
			if idx==1:
				if band:_won()
				else:_say("미꾸라지를 따라가며 뜰채의 눈금을 채워요.")
			elif idx==2:hold=true
		CAUGHT:
			if elapsed<.32:return
			message=journal.release(f,idx)
			mode=FREE
			elapsed=0
			_note(1.23)
		FREE:reset()

func _throw()->void:
	if not hold:return
	hold=false
	if idx!=2 or mode!=PLAY:return
	if absf(jumper().x-320)<62 and focus>=.98:_won()
	else:
		_say("망을 펼쳐요. 가운데 기둥 사이로 뛰어오를 때 놓으세요.")
		focus=0

func target_pad()->int:
	return (pad+1+(int(f.day)+int(hops==2))%2)%3

func _leaf(i:int)->void:
	if leap>0 or mode!=PLAY or idx!=0:return
	if i!=target_pad():
		_say("수면이 흔들려요. 금빛 잎을 따라가세요.")
		return
	last_pad=pad
	pad=i
	hops+=1
	ttl=0
	leap=.53
	_note(.8+hops*.14)

func _pick(i:int)->void:
	idx=posmod(i,3)
	_note(.89+.13*idx)

func _key(k:int,down:bool)->void:
	if not down:
		if k in [KEY_LEFT,KEY_A]:left=false
		if k in [KEY_RIGHT,KEY_D]:right=false
		if k in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_KP_ENTER]:_throw()
		return
	if k in [KEY_ESCAPE,KEY_M]:
		_back()
	elif k==KEY_F6:
		close_view()
	elif k in [KEY_SPACE,KEY_ENTER,KEY_E,KEY_KP_ENTER]:_act()
	elif mode==PICK:
		if k in [KEY_1,KEY_2,KEY_3]:_pick(k-KEY_1)
		elif k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:_pick(idx+(1 if k in [KEY_RIGHT,KEY_D] else -1))
	elif mode==PLAY:
		if idx==0:
			if k in [KEY_LEFT,KEY_A]:_leaf(0)
			elif k in [KEY_UP,KEY_W]:_leaf(1)
			elif k in [KEY_RIGHT,KEY_D]:_leaf(2)
		elif idx==1:
			if k in [KEY_LEFT,KEY_A]:left=true
			if k in [KEY_RIGHT,KEY_D]:right=true

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.echo:_key(e.physical_keycode if e.physical_keycode else e.keycode,e.pressed)
	elif e is InputEventMouseMotion and mode==PLAY and idx==1:
		goal=clampf((get_global_transform_with_canvas().affine_inverse()*e.position).x,66,574)
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if not e.pressed:
			if e.button_index==MOUSE_BUTTON_LEFT:_throw()
			return
		if e.button_index==MOUSE_BUTTON_RIGHT or p.x>=536 and p.y<35:_back()
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if mode==PICK and p.y>=68 and p.y<268:
				var i:=clampi(int((p.x-16)/203),0,2)
				if i==idx:_act()
				else:_pick(i)
			elif mode==PLAY and idx==0:
				_leaf(0 if p.x<233 else 2 if p.x>407 else 1)
			else:_act()
	queue_redraw()

func fish()->Vector2:
	return Vector2(320-205*cos(elapsed*1.04+.45),200+16*sin(elapsed*3.3))

func jumper()->Vector2:
	var t:=fmod(elapsed,5.4)
	if t>2.7:t=5.4-t
	var a:=clampf((t-.64)/1.84,0,1)
	return Vector2(127+386*a,202-87*4*a*(1-a))

func _process(dt:float)->void:
	if not visible or not is_finite(dt) or dt<=0:return
	dt=minf(dt,.1)
	clock+=dt
	elapsed+=dt
	ttl=maxf(0,ttl-dt)
	if mode==PLAY:
		if idx==0:
			leap=maxf(0,leap-dt)
			if leap<=0 and hops==3:_won()
		elif idx==1:
			if left or right:goal=clampf(net+270*dt*(int(right)-int(left)),66,574)
			net=move_toward(net,goal,dt*315)
			if not band:
				focus=clampf(focus+dt*(.85 if absf(fish().x-net)<56 else -.28),0,1)
				if focus>=1:
					band=true
					_note(1.15)
			else:net=fish().x
		elif idx==2:focus=clampf(focus+dt*(1.56 if hold else -2),0,1)
	queue_redraw()

func box(x:float,y:float,w:float,h:float,color:Color)->void:
	draw_rect(Rect2(roundf(x),roundf(y),roundf(w),roundf(h)),color)

func center(s:String,x:int,y:int,w:int,size_:int,color:Color)->void:
	draw_string(_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,size_,color)

func _album()->void:
	center("논둑에서 함께 살아가는 이웃    ·    %d / 3"%journal.total(),0,59,640,14,INK)
	for i in 3:
		var x:=20+i*203
		var active:bool=idx==i
		var z:bool=Record.in_season(f.day,i)
		box(x+3,78,193,189,Color("b7ad82"))
		box(x,74,193,189,TEAL if active else Color("fff8da"))
		box(x+5,79,183,93,Color(["acd8a9","7abebe","e9c670"][i]))
		art.sticker(self,i,x+96,127,4,clock)
		center(str(i+1)+"  "+Record.NAMES[i],x,194,193,15,GOLD if active else TEAL)
		center(Record.WHEN[i],x,214,193,12,PALE if active else INK)
		var d:int=journal.first[i]
		var date:="아직 못 만났어요" if d==0 else "%d년 %s %d일 첫 만남"%[(d-1)/112+1,SEASONS[(d-1)/28%4],(d-1)%28+1]
		center(date,x,235,193,11,MINT if active else INK)
		center("오늘 기록 완료" if journal.last[i]==f.day else "만날 수 있어요" if z and not Record.resting(f) else "쉬는 중",x,253,193,11,GOLD if active else BRICK)
		if d>0:
			box(x+163,83,20,20,BRICK)
			center("봄" if (d-1)%112<28 else "여" if (d-1)%112<56 else "가",x+163,98,20,11,PALE)
	var hint:String=Record.NOTE[idx] if journal.first[idx]>0 else Record.HABITAT[idx]+"에 사는 "+Record.NAMES[idx]+" 한 마리를 만나 볼까요?"
	center(hint,13,297,614,14,INK)
	var caption:String="1 ~ 3  고르기     ·     Space  "+ACTION[idx]
	if Record.resting(f):caption="방제한 논은 사흘간 쉬어요. 수첩을 펼쳐 보세요."
	elif not available():caption="1 ~ 3  고르기     ·     "+Record.WHEN[idx]+"에 만나요."
	center(caption,0,344,640,14,GOLD)

func _draw()->void:
	if not visible or f==null:return
	box(0,0,640,360,INK)
	box(0,34,640,283,Color("e6d6ac"))
	if mode==PICK:_album()
	else:
		art.scene(self)
		if mode==CAUGHT:
			box(127,66,386,180,INK)
			box(131,70,378,172,PALE)
			art.sticker(self,idx,320,123,5,clock)
			center(Record.NAMES[idx]+"    ·    "+Record.HABITAT[idx],136,190,368,15,TEAL)
			center(Record.NOTE[idx],136,220,368,12,INK)
			center("잠깐 살펴본 뒤 원래 자리로 보내 주세요.",0,297,640,14,INK)
			center("Space    놓아주고 기록하기",0,344,640,14,GOLD)
		elif mode==FREE:
			center(message,0,297,640,14,INK)
			center("다시 논둑으로 돌아갔어요.     Space  수첩 보기",0,344,640,14,GOLD)
		else:
			var lines:=["금빛으로 흔들리는 연잎을 세 번 따라가요.   %d / 3"%hops,"미꾸라지 아래에 뜰채를 맞춰 천천히 따라가요.","망을 활짝 펼친 뒤 두 기둥 사이로 뛰어오를 때 놓아요."]
			if idx==1 and band:lines[1]="뜰채에 들어왔어요. 지금 들어 올리세요!"
			center(warning if ttl>0 else lines[idx],0,297,640,14,BRICK if ttl>0 else INK)
			if idx>0:
				box(23,334,171,8,Color("477663"))
				box(23,334,171*focus,8,GOLD if focus>=.98 else MINT)
			center(["←    ↑    →      잎 고르기    ·    잎을 눌러도 돼요","← →  뜰채 이동    ·    Space  들어 올리기","Space 또는 클릭을 꾹 눌렀다가 놓기"][idx],202 if idx else 0,344,413 if idx else 640,14,GOLD)
	box(0,0,640,34,INK)
	center("솔내 논둑  /  "+("생태 수첩" if mode==PICK else Record.NAMES[idx]),5,23,190,15,GOLD)
	center("%s %d일   ·   %s"%[SEASONS[f._season_index()],f.season_day(),"오리와 함께" if f.paddy.get("ducks") else ["봄바람","풀잎이 무성한 날","이삭이 패는 때","겨울잠"][f._season_index()]],192,22,249,12,MINT)
	center("Esc  "+("돌아가기" if mode==PICK else "수첩"),533,22,105,12,PALE)
