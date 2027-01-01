extends Control
## Pocket viewfinder and stone wishing games. Practice is always free.
signal closed
const Stops=preload("res://scripts/hill_stamps.gd")
const Chime=preload("res://scripts/neighborhood_sound.gd")
const INK:=Color("203537")
const PAPER:=Color("fff3d9")
const HONEY:=Color("ffdb86")
const OK:=Color("72ffce")
const SKY:=[Color("a0d9f0"),Color("86cfe9"),Color("f9cb91"),Color("bdd4e4")]
const RIDGE:=[Color("729574"),Color("44857e"),Color("bd7750"),Color("8fa8bf")]
const PASTURE:=[Color("a8c964"),Color("83b155"),Color("dbab51"),Color("f2f6f5")]
const BARK:=[Color("3d7261"),Color("245952"),Color("834843"),Color("4b6b80")]
var _farm
var _font:=SystemFont.new()
var _chime:=AudioStreamPlayer.new()
var _sound:=false
var site:=6
var season:=0
var finished:=false
var note:=""
var focus:=320.0
var t:=0.0
var _clock:=0.0
var _flash:=0.0
var _warn:=0.0
var _stack:Array[float]=[]
var _photo:=true
var _x:=0.0
var _y:=0.0

func _ready()->void:
	hide()
	set_process(false)
	mouse_filter=MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	add_child(_chime)
	_chime.volume_db=-15

func open_view(farm,site_id:int,sound_on:=true)->void:
	_farm=farm
	site=site_id
	_sound=sound_on and DisplayServer.get_name()!="headless"
	season=farm._season_index()
	_photo=site in Stops.PHOTO
	_stack=[320.0]
	focus=320
	finished=false
	note=""
	t=0
	_clock=0
	_flash=0
	_warn=0
	_position()
	show()
	set_process(true)
	queue_redraw()

func close_view()->void:
	if not visible:return
	hide()
	set_process(false)
	closed.emit()

func _position()->void:
	if _photo:
		_x=320-150*cos(t*(1.54 if site==6 else 1.75 if site==7 else 1.32))
		_y=154+sin(t*5)*12 if site!=9 else 115-13*sin(t*1.32)
	else:
		_x=320+(-1 if _stack.size()%2 else 1)*119*cos(t*(1.54+_stack.size()*.24))
		_y=89

func _process(dt:float)->void:
	_flash=maxf(0,_flash-dt)
	_warn=maxf(0,_warn-dt)
	if not finished:
		t+=dt
		_clock+=dt
		_position()
	queue_redraw()

func aim_ok()->bool:
	return not finished and absf(_x-focus)<=(32.0 if _photo else 35.0-5*_stack.size())

func _action()->void:
	if finished:
		close_view()
		return
	if not aim_ok():
		_warn=.85
		return
	_warn=0
	if _sound:
		_chime.stream=Chime.sound("bell")
		_chime.pitch_scale=1.0 if _photo else 0.6+0.17*_stack.size()
		_chime.play()
	if not _photo:
		_stack.append(_x)
		focus=_x
		if _stack.size()<4:
			t=0
			_position()
			return
	finished=true
	_flash=.28
	note=_farm.hills.finish(_farm,site)

func _input(e:InputEvent)->void:
	if not is_visible_in_tree():return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed:return
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if not finished and _photo and k in [KEY_A,KEY_D,KEY_LEFT,KEY_RIGHT]:
			focus=clampf(focus+(-12 if k in [KEY_A,KEY_LEFT] else 12),180,460)
		elif not e.echo:
			if k==KEY_ESCAPE:close_view()
			elif k in [KEY_SPACE,KEY_ENTER,KEY_E]:_action()
	elif e is InputEventMouseButton and e.pressed:
		get_viewport().set_input_as_handled()
		var pt:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if e.button_index==MOUSE_BUTTON_RIGHT or (pt.y<62 and pt.x>473):close_view()
		elif e.button_index==MOUSE_BUTTON_LEFT:_action()

func _r(x:float,y:float,w:float,h:float,c:Color)->void:
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func _txt(s:String,base:int,size:int,c:Color,x:=40,w:=560,align:=HORIZONTAL_ALIGNMENT_CENTER)->void:
	draw_string(_font,Vector2(x,base),s,align,w,size,c)

func _hill(x:int,j:int)->int:
	var a:=float(x)/100
	return int((178+33*j-absf(sin(a*1.21+j*.94))*45-21*absf(sin(3*a)) - 5*cos(a*7+j))/3)*3

func _land()->void:
	_r(66,58,508,209,SKY[season])
	for j in 4:
		_r(66,102+23*j,508,23,Color(1,.93,.8,.07+j*.055))
	for i in 4:
		var x:=87+119*i+roundf(6*sin(_clock*.5+i))
		var y:=76+i%2*19
		_r(x,y,65,5,Color(1,1,.93,.56))
		_r(x+14,y-5,35,5,Color(1,1,.93,.56))
		_r(x+19,y-10,13,5,Color(1,1,.93,.56))
	var sun:=Vector2(_x,_y) if site==9 else Vector2(462,106)
	for j in range(8,0,-1):
		draw_circle(sun,14+j*3,Color(1,.9,.64,.062))
	for j in range(-7,8):
		var w:=2*int(sqrt(56-j*j))
		_r(sun.x-w,sun.y+2*j,2*w,2,Color("fff3b7"))
	for j in 3:
		var c:Color=RIDGE[season].lerp(SKY[season],.54-.24*j)
		for x in range(66,574,4):
			var y:=_hill(x,j)
			_r(x,y,4,260-y,c)
			if season==3 or j==0:_r(x,y,4,4+(x%5),c.lightened(.3 if season==3 else .09))
	for i in 58:
		var x:=74+i*8.6
		var y:=202-absf(sin(i*.19))*18
		for j in 6:_r(x-j,y-(6-j)*3-(i*7)%13,3+j*2,24+(i*7)%13,BARK[season].lerp(RIDGE[season],.04*(i%8)))
	var water:=site==6 or site==9
	_r(66,207,508,60,Color("5296a7") if water else PASTURE[season])
	for i in 125:
		var x:=68+i*67%480
		var y:=209+i*41%56
		if water:
			_r(x+2*sin(_clock*2+i),y,6+i%19,2,Color("b4e4de") if i%4 else Color("38738c"))
		else:
			_r(x,y-4,2,6,RIDGE[season])
			_r(x-1,y-6,5,4,[PAPER,Color("ffb5a2"),HONEY][i%3] if season!=3 else Color("d9eaf6"))
	for j in 2:
		var x:=94+j*438
		_r(x,137,9,130,BARK[season])
		for i in 22:
			var y:=78+7*i
			var w:=6+(i%7)*3+i
			_r(x-w*.6,y,w*1.55,11,BARK[season] if i%7!=0 else RIDGE[season])
			if season==3:_r(x-w*.6,y,w,4,PAPER)

func _subject()->void:
	var x:=_x
	var y:=_y
	var k:=roundf(12*sin(t*10))
	if site==6:
		# Long bill, folded neck and contrasting wing tips.
		for side in [-1,1]:
			for i in 7:
				var dx:float=x+side*i*4
				_r(dx,y-6+k*i/6.0,6,9-i/2,INK)
				_r(dx,y-6+k*i/6.0,6,6-i/2,PAPER if i<5 else Color("536a7f"))
		_r(x-11,y+1,21,6,INK)
		_r(x-10,y,19,5,PAPER)
		_r(x+5,y-10,5,12,PAPER)
		_r(x+6,y-12,10,6,PAPER)
		_r(x+12,y-11,2,2,INK)
		_r(x+16,y-9,10,2,HONEY)
	elif site==7:
		for side in [-1,1]:
			for j in 5:
				var w:=9+absf(k)*.5-j
				var dx:float=x+(1 if side>0 else -w)-side*j
				_r(dx,y-14+6*j,w,7,INK)
				_r(dx+1,y-13+6*j,w-2,5,HONEY if season!=3 else Color("dcf6ff"))
				if j in [0,3]:_r(dx+3,y-12+j*6,3,3,Color("db744c"))
			_r(x+side*4,y-11,2,5,INK)
		_r(x-2,y-8,4,17,INK)
	if finished:return
	var cy:=102 if site==9 else 154
	var tint:=OK if aim_ok() else PAPER
	for a in [-1,1]:
		for b in [-1,1]:
			_r(focus+a*33-(12 if a>0 else 0),cy+b*29,14,3,tint)
			_r(focus+a*33,cy+b*29-(10 if b>0 else 0),3,13,tint)
	_r(focus-4,cy,10,2,tint)
	_r(focus,cy-4,2,10,tint)

func _rock(x:float,y:float,n:int)->void:
	var w:=44-6*n
	var c:Color=[Color("74685e"),Color("989188"),Color("b5a699"),Color("ded5bf")][n]
	for i in 10:
		var l:=w-maxi(0,5-i)*3-maxi(0,i-8)*3
		_r(x-l,y+i*2,l*2,2,INK)
		if i>0 and i<9:
			_r(x-l+2,y+i*2,l*2-4,2,c if i<7 else c.darkened(.25))
			if i<4:_r(x-l+6,y+i*2,l-3,2,c.lightened(.33))

func _stones()->void:
	_r(230,251,186,10,INK)
	_r(235,247,176,8,Color("987553"))
	for j in _stack.size():_rock(_stack[j],228-19*j,j)
	if finished:return
	var y:=228-19*_stack.size()
	var w:=35-5*_stack.size()
	_r(focus-w,112,w*2,y-111,Color(.79,1,.72,.26))
	_r(focus-w,y-2,w*2,3,OK if aim_ok() else PAPER)
	_rock(_x,_y,_stack.size())
	for j in range(116,y-9,7):_r(_x,j,2,4,OK if aim_ok() else PAPER)

func _draw()->void:
	_r(0,0,640,360,Color(.04,.1,.14,.74))
	_r(52,18,536,324,INK)
	draw_rect(Rect2(56,22,528,316),Color("b8ae8d"),false,1)
	var mode:String=Stops.ACTIONS[site] if _photo else "소원 돌탑   %d / 3"%(_stack.size()-1)
	if site==7 and season==3:mode="눈꽃나비 촬영"
	_txt(Stops.SEASONS[season]+"   /   "+Stops.title(site)+"    ·    "+mode,46,14,HONEY,70,405,HORIZONTAL_ALIGNMENT_LEFT)
	_txt("Esc  닫기",45,11,PAPER,482,85,HORIZONTAL_ALIGNMENT_RIGHT)
	_land()
	if _photo:_subject()
	else:_stones()
	if _flash>0:_r(66,58,508,209,Color(1,1,1,_flash*3))
	if finished:
		_txt(note,296,13,HONEY)
		_txt("Space  산책 계속하기",322,12,PAPER)
	else:
		var prompt:="초록색으로 바뀌면 사진을 찍어 보세요." if _photo else "아래 돌과 중심을 맞춰 한 층씩 올려 보세요."
		if _warn>0:prompt="조금 빗나갔어요. 천천히 다시 해 봐요."
		if aim_ok():prompt="지금이에요!   Space  /  클릭"
		_txt(prompt,296,14,OK if aim_ok() else HONEY)
		_txt("← →  초점 이동      Space 또는 클릭  촬영" if _photo else "Space 또는 클릭  돌 놓기     ·     세 층을 쌓으면 소원이 이뤄져요.",322,12,PAPER)
