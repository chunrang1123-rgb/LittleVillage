extends Control
## Open kitchen by the market stall. Ingredients for the lesson belong to the
## host. A successful final stroke is the only place that can award a dish.
signal closed
signal toggle_sound
const Art=preload("res://scripts/minhwa_art.gd")
const Kitchen=preload("res://scripts/seasonal_kitchen.gd")
const Sound=preload("res://scripts/hearth_sounds.gd")
const Rhythm=preload("res://scripts/jangdan.gd")
const INK:=Color("#263d34")
const DARK:=Color("#153a35")
const IVORY:=Color("#fff5dc")
const CREAM:=Color("#f5e8cb")
const GOLD:=Color("#ffd47d")
const GREEN:=Color("#327461")
const BROWN:=Color("#7d4833")
const RUST:=Color("#9d402a")
const SKY:=Color("#a3e0da")
const CLOSE:=Rect2(517,22,90,26)
const MAIN:=Rect2(247,253,340,38)
const SLOW:=Rect2(48,249,146,36)
const LIST:=Rect2(231,71,374,225)
const COUNTS:=[3,3,6,3]
const TECHNIQUES:=["새알 빚기","찬물에 국수 내리기","홍두깨로 면 밀기","메밀부침 말기","장단 주고받기"]
const HOME:=["감자 1개","찰옥수수 1개","메밀 1개 · 표고버섯 1개","메밀 1개 · 겨울배추 1개"]
const LIFE:=["감자 앙금을 섞어 동글동글 빚어요.","옥수수 반죽이 찬물에 닿으면 굳어요.","메밀 반죽을 밀어 굵직한 면을 뽑아요.","얇은 메밀부침에 배추 소를 올려 말아요."]
const WORDS:=["크기가 고만고만해야 고루 익지.","꼬리가 생겼네. 올챙이 같지 않니?","후루룩 먹다 보면 코끝에 탁, 닿을 거야.","끝을 살짝 눌러야 소가 안 빠져."]
enum { MENU, COOK, FINISH }
var rhythm
var fx:=AudioStreamPlayer.new()
var _farm
var _font:=SystemFont.new()
var enabled:=true
var _away:=false
var phase:=MENU
var choice:=0
var progress:=0
var slow:=false
var note:=""
var _t:=0.0
var _motion:=0.0
var _hold:=0
var _mistakes:=0
var _pulse:=0.0
var _fresh:=false
var _earned:=false
var _owner_day:=0

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"])
	rhythm=Rhythm.new()
	add_child(rhythm)
	rhythm.closed.connect(_band_closed)
	rhythm.toggle_sound.connect(toggle_sound.emit)
	fx.volume_db=-8.0
	add_child(fx)
	hide()
	set_process(false)

func open_view(farm,sound_on:bool=true)->bool:
	if farm==null or not farm.market_class_open(): return false
	_farm=farm
	_owner_day=farm.day
	enabled=sound_on
	choice=farm._season_index()
	_t=0
	_away=false
	_reset()
	show()
	set_process(true)
	return true

func set_listening(value:bool)->void:
	enabled=value
	if not enabled: fx.stop()
	if rhythm!=null: rhythm.set_listening(enabled)

func close_view()->void:
	if not visible: return
	hide()
	set_process(false)
	if rhythm.visible: rhythm.close_view()
	fx.stop()
	_farm=null
	_hold=0
	closed.emit()

func _band_closed()->void:
	_hold=0
	queue_redraw()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away=true
		_hold=0
		if phase==COOK and choice==0: _motion=0
		fx.stop()
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: _away=false

func _sound(key:String)->void:
	if not enabled: return
	fx.stream=Sound.sound(key)
	fx.play()

func _reset()->void:
	phase=MENU
	progress=0
	_hold=0
	_motion=0
	_mistakes=0
	_pulse=0
	note=""
	queue_redraw()

func recipe()->String:
	return str(Kitchen.MARKET_ART.keys()[choice]) if choice<4 else ""

func _begin()->void:
	if _farm.day!=_owner_day or not _farm.market_class_open(): close_view();return
	if choice==4:
		fx.stop()
		rhythm.open_view(_farm,enabled)
		return
	_reset()
	phase=COOK
	_sound("fire" if choice==3 else "chop")

func _target()->float:
	if choice==0: return [0.42,0.68,0.54][mini(progress,2)]
	if choice==1: return [0.52,0.29,0.72][mini(progress,2)]
	return 0.74

func _width()->float:
	return minf(0.31,(0.17 if slow else 0.126)+0.041*_mistakes)

func _pos()->float:
	return pingpong(_motion,1.0)

func _aim()->bool:
	return absf(_pos()-_target())<=_width()

func _arrow()->int:
	if choice==2: return KEY_LEFT if progress%2==0 else KEY_RIGHT
	return KEY_RIGHT if progress==1 else KEY_LEFT

func _uses_arrows()->bool:
	return choice==2 or (choice==3 and progress>=1)

func _process(dt:float)->void:
	if _away or rhythm.visible: return
	_t+=dt
	if phase==COOK:
		_pulse=maxf(0.0,_pulse-dt)
		if choice!=0 or _hold!=0:
			var speed:float=[0.57,0.57,0.0,0.39][choice]
			_motion+=dt*speed*(0.54 if slow else 1.0)
	queue_redraw()

func _try(good:bool)->void:
	if phase!=COOK: return
	if not good:
		_mistakes+=1
		note="천천히, 화살표 쪽으로 해 보세요." if _uses_arrows() else "괜찮아요. 초록 칸을 조금 넓혔어요." if _mistakes<5 else "횟수 제한은 없어요. 한 번 더 해 봐요."
		return
	progress+=1
	_mistakes=0
	_pulse=0.33
	note="좋아요!  "+WORDS[choice] if progress==1 else "그래, 그렇게 하는 거야."
	if progress<COUNTS[choice]:
		_sound("chop" if choice in [0,2] else "boil")
		return
	phase=FINISH
	_hold=0
	var id:=recipe()
	if _farm.day!=_owner_day or not _farm.market_class_open():
		close_view()
		return
	_fresh=not _farm.kitchen.learned(id)
	note=_farm.finish_market_class(id)
	_earned=_farm.kitchen.learned(id)
	if _earned: _sound("serve")

func _action(code:int)->void:
	if phase==FINISH: _reset();return
	if phase==MENU: _begin();return
	if _uses_arrows():
		if code in [KEY_LEFT,KEY_RIGHT]: _try(code==_arrow())
	elif choice==0:
		if _hold==0:
			_hold=code
			_motion=0
	else:
		_try(_aim())

func _release(code:int)->void:
	if _hold==code and _hold!=0 and phase==COOK:
		_hold=0
		_try(_aim())
		_motion=0

func _back()->void:
	if phase==MENU: close_view()
	else: _reset()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree() or rhythm.visible or _away: return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		var k:int=e.physical_keycode if e.physical_keycode else e.keycode
		if not e.pressed: _release(k);return
		if e.echo: return
		if k==KEY_ESCAPE: _back()
		elif phase==MENU and k>=KEY_1 and k<=KEY_5: choice=k-KEY_1
		elif phase==MENU and k in [KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_TAB]:
			choice=posmod(choice+(-1 if k in [KEY_UP,KEY_W] else 1),5)
		elif phase==COOK and k==KEY_S: slow=not slow
		elif k in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]: _action(k)
		elif phase==COOK and k in [KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D]:
			if _uses_arrows(): _action(KEY_LEFT if k in [KEY_LEFT,KEY_A] else KEY_RIGHT)
	elif e is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if e.button_index!=MOUSE_BUTTON_LEFT: return
		if not e.pressed: _release(-1);return
		if e.double_click and phase!=COOK: return
		var pt:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		if CLOSE.has_point(pt): _back()
		elif phase==MENU and LIST.has_point(pt):
			var row:=clampi(floori((pt.y-LIST.position.y)/45),0,4)
			if row==choice: _begin()
			else: choice=row
		elif phase==COOK and SLOW.has_point(pt): slow=not slow
		elif phase!=MENU and MAIN.has_point(pt):
			if phase==COOK and _uses_arrows(): _action(KEY_LEFT if pt.x<MAIN.get_center().x else KEY_RIGHT)
			else: _action(-1)
		elif phase==MENU and Rect2(35,250,179,42).has_point(pt): _begin()
	queue_redraw()

func _box(r:Rect2,col:Color,rim:Color=Color.TRANSPARENT)->void:
	draw_rect(r.grow(-2),col)
	draw_rect(Rect2(r.position+Vector2(2,0),r.size-Vector2(4,0)),col)
	draw_rect(Rect2(r.position+Vector2(0,2),r.size-Vector2(0,4)),col)
	if rim.a>0: draw_rect(r.grow(-1),rim,false,1)

func _text(value:String,x:float,y:float,w:int,size:=12,col:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),value,align,w,size,col)

func _center(value:String,x:float,y:float,w:int,size:=12,col:=INK)->void:
	_text(value,x,y,w,size,col,HORIZONTAL_ALIGNMENT_CENTER)

func _sprite(idx:int,r:Rect2)->void:
	Art.sprite(self,"jangteo",idx,r)

func _draw()->void:
	if not visible or _farm==null or rhythm.visible: return
	draw_rect(Rect2(0,0,640,360),Color("#091e22be"))
	_box(Rect2(17,12,606,336),CREAM,Color("#c49255"))
	_box(Rect2(25,17,590,42),DARK)
	_text("솔내 장터  ·  "+("첫날 마중" if _owner_day==1 else "오일장"),39,44,249,18,IVORY)
	var learned:=0
	for id in Kitchen.MARKET_ART:
		if _farm.kitchen.learned(id): learned+=1
	_text("집밥 전수  %d / 4      08:00 ~ 18:00"%learned,301,42,208,12,GOLD)
	_box(CLOSE,Color("#f3deb1"))
	_center("Esc   "+("닫기" if phase==MENU else "목록"),517,40,90)
	if phase==MENU: _menu()
	else: _kitchen()

func _menu()->void:
	_box(Rect2(34,71,183,221),DARK)
	_sprite(6,Rect2(41,77,167,118))
	_sprite(7 if choice==4 else 4+choice%2,Rect2(92,128+sin(_t*3)*1.6,67,76))
	_center("함께 치는 장단" if choice==4 else "집에서도 만들어요",39,226,173,14,GOLD)
	_center("듣고 따라 치면 돼요" if choice==4 else "처음엔 장터에서 한 그릇",39,245,173,11,IVORY)
	_box(Rect2(44,254,163,28),GOLD)
	_center("Enter   "+("풍물마당" if choice==4 else "한 수 배우기"),44,274,163,13)
	for i in 5:
		var y:=71+i*45
		var on:=i==choice
		var id:String=str(Kitchen.MARKET_ART.keys()[i]) if i<4 else ""
		_box(Rect2(231,y,374,41),GREEN if on else IVORY)
		var ink:=IVORY if on else INK
		_center(str(i+1),235,y+26,19,13,GOLD if on else BROWN)
		_sprite(i if i<4 else 7,Rect2(258,y+1,46,38))
		_text("풍물마당" if i==4 else Kitchen.RECIPES[id].label,315,y+26,112,14,ink)
		_text(TECHNIQUES[i],423,y+25,109,11,ink)
		_center("한마당" if i==4 else "복습" if _farm.kitchen.learned(id) else "배우기",532,y+26,64,12,GOLD if on else RUST)
	_footer("↑ ↓  또는  1 ~ 5  고르기      ·      Enter  참여하기      ·      내 재료나 돈은 들지 않아요")

func _footer(line:String)->void:
	draw_line(Vector2(37,304),Vector2(605,304),Color("#cbb38a"),1.0)
	_center(line,29,329,582,12,BROWN)

func _kitchen()->void:
	var id:=recipe()
	var done:=phase==FINISH
	_box(Rect2(34,71,174,222),DARK)
	_center(Kitchen.RECIPES[id].label,35,102,172,17,GOLD)
	_sprite(choice if done else choice+8,Rect2(49,110,144,105))
	_center("집에서 쓸 재료",35,237,172,11,SKY)
	if done:
		_center(HOME[choice],35,268,172,12,IVORY)
		_sprite(4+choice%2,Rect2(245,81,116,129))
		_text("한 수 배웠어요" if _earned and _fresh else "다시 손에 익혔어요" if _earned else "잠시만요",374,123,221,18,GREEN)
		_text("“"+WORDS[choice]+"”",368,155,229,12)
		_center(note,215,231,395,12,BROWN)
		_box(MAIN,GREEN)
		_center("Enter   목록으로",247,278,340,14,IVORY)
		_footer("집 앞에서 J → 요리로 만들거나 Y → F로 툇마루에 앉아 보세요." if _earned else "가방에 여유가 있을 때 다시 배울 수 있어요.")
		return
	_box(SLOW,Color("#ebdab4") if not slow else GOLD)
	_center("S  "+("천천히 하는 중" if slow else "천천히 하기"),48,272,146,12)
	_text(TECHNIQUES[choice],235,95,235,17)
	_text("%d  /  %d"%[progress,COUNTS[choice]],511,94,79,14,GREEN,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(LIFE[choice],235,117,355,12,BROWN)
	_box(Rect2(235,129,365,108),Color("#dcc599"))
	var p:=_pos()
	var arrows:=_uses_arrows()
	if arrows:
		var direction:=_arrow()
		var dx:=(-1.0 if direction==KEY_LEFT else 1.0)*_pulse*98
		_sprite(12+choice,Rect2(350+dx,133,133,88))
		for i in COUNTS[choice]:
			_box(Rect2(248+i*57,222,49,6),GREEN if i<progress else Color("#b89262"))
		for i in 2:
			var next:bool=(direction==KEY_LEFT)==(i==0)
			var x:=247+i*171
			_box(Rect2(x,253,168,38),GREEN if next else Color("#cbb48b"))
			_center("←   왼쪽" if i==0 else "오른쪽   →",x,278,168,15,IVORY if next else INK)
	else:
		var px:=257+p*316
		var tx:=257+_target()*316
		var span:=316*_width()
		_sprite(12+choice,Rect2((px-35 if choice==1 else 372),128+(_pulse*15),85,73))
		if choice==1:
			for i in 4: draw_circle(Vector2(px+i*4,182+fposmod(_t*55+i*4,22)),2.1,GOLD)
		if choice==0:
			for i in progress: draw_circle(Vector2(281+i*25,177),10,IVORY)
		_box(Rect2(253,204,324,18),BROWN)
		draw_rect(Rect2(maxf(257,tx-span),206,minf(573,tx+span)-maxf(257,tx-span),14),GREEN)
		draw_rect(Rect2(roundf(px)-3,201,6,24),IVORY)
		_box(MAIN,GREEN if _aim() else DARK)
		var button:="Space 누르고 있다가 초록 칸에서 놓기" if choice==0 else "초록 칸에 오면 Space로 국수 내리기" if choice==1 else "노릇해질 때 초록 칸에서 Space"
		_center(button,247,277,340,13,IVORY)
	_footer(note if note!="" else "초록색 화살표 방향으로 눌러 주세요." if arrows else "실수해도 괜찮아요. 재료는 얼마든지 준비해 뒀어요.")
