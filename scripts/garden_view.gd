extends Control
## A small, modal workbench. Only the second confirmation consumes resources.
const Garden=preload("res://scripts/garden.gd")
const Art=preload("res://scripts/garden_art.gd")
const INK:=Color("153b34")
const LEAF:=Color("216750")
const GOLD:=Color("ffda81")
const LIGHT:=Color("fffaec")
const PAPER:=Color("f2e4c6")
const CLAY:=Color("a94125")
const RIM:=Color("d1b88c")
const MUTE:=Color("705a42")
const PATHS:=Rect2(156,22,94,25)
const DRESS:=Rect2(257,22,74,25)
const CLOSE:=Rect2(531,22,73,25)
const STYLE:=Rect2(30,295,141,32)
const DISPLAY:=Rect2(179,295,142,32)
const ORDER:=Rect2(330,295,278,32)
var host:Node
var selected:=0
var confirming:=false
var notice:=""
var _quote:={}
var _font:=SystemFont.new()
var _clock:=0.0

func setup(world:Node)->void:
	host=world
	size=Vector2(640,360)
	mouse_filter=Control.MOUSE_FILTER_STOP
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	hide()

func _process(delta:float)->void:
	if not visible or host.gentle:return
	_clock+=delta
	queue_redraw()

func open_board()->void:
	_select(0)
	show()

func _select(index:int)->void:
	selected=posmod(index,3)
	notice=""
	_quote.clear()
	confirming=false

func _card(index:int)->Rect2:
	return Rect2(30+196*index,65,186,148)

func _accept()->void:
	var f=host.state
	var offer:Dictionary=f.garden.quote(f,Garden.IDS[selected])
	if offer.reason!="":
		_select(selected)
		notice=offer.reason
	elif not confirming:
		notice=""
		_quote=offer
		confirming=true
	elif _quote!=offer:
		_select(selected)
		notice="계획이 바뀌었어요. 다시 살펴보세요."
	else:
		_select(selected)
		notice=f.garden.buy(f,Garden.IDS[selected])
		host.queue_redraw()

func _click(p:Vector2)->int:
	if CLOSE.has_point(p):return KEY_PERIOD
	if PATHS.has_point(p):return KEY_APOSTROPHE
	if DRESS.has_point(p):return KEY_SEMICOLON
	if ORDER.has_point(p):return KEY_ENTER
	if STYLE.has_point(p):return KEY_ESCAPE if confirming else KEY_TAB
	if confirming:return 0
	if DISPLAY.has_point(p):return KEY_SPACE
	for i in 3:
		if _card(i).has_point(p):return KEY_1+i
	return 0

func handle(event:InputEvent)->void:
	if not visible:return
	var k:=0
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:k=_click(get_global_transform_with_canvas().affine_inverse()*event.position)
			MOUSE_BUTTON_RIGHT:k=KEY_ESCAPE
			MOUSE_BUTTON_WHEEL_UP:k=KEY_LEFT
			MOUSE_BUTTON_WHEEL_DOWN:k=KEY_RIGHT
	elif event is InputEventKey and event.pressed and not event.echo:
		k=event.physical_keycode if event.physical_keycode!=0 else event.keycode
	else:return
	if k==KEY_PERIOD or (k==KEY_ESCAPE and not confirming):
		_select(selected)
		hide()
	elif k==KEY_ESCAPE:_select(selected)
	elif k in [KEY_ENTER,KEY_KP_ENTER]:_accept()
	elif confirming:return
	elif k in [KEY_APOSTROPHE,KEY_SEMICOLON]:
		hide()
		if k==KEY_APOSTROPHE:host.yard_view.open_board()
		else:host.wardrobe_view.open_board()
		return
	elif k in [KEY_LEFT,KEY_UP,KEY_A,KEY_W]:_select(selected-1)
	elif k in [KEY_RIGHT,KEY_DOWN,KEY_D,KEY_S]:_select(selected+1)
	elif k>=KEY_1 and k<=KEY_3:_select(k-KEY_1)
	elif k in [KEY_SPACE,KEY_TAB]:
		var g=host.state.garden
		var id:String=Garden.IDS[selected]
		if g.level(id)==0:notice="첫 단계를 지은 뒤 색과 배치를 바꿀 수 있어요."
		elif k==KEY_TAB:
			g.cycle(id)
			notice="%s 빛깔로 바꿨어요. 색을 바꾸는 데 돈이 들지 않아요."%Garden.STYLES[g.styles[selected]]
		else:
			g.toggle(id)
			notice="다시 꺼냈어요." if g.shown[selected] else "잠시 치웠어요. 다시 꺼내도 단계와 빛깔은 그대로예요."
		host.queue_redraw()
	queue_redraw()

func _box(r:Rect2,color:Color,stroke:Color,rounding:=6)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=stroke
	style.set_border_width_all(1)
	style.set_corner_radius_all(rounding)
	draw_style_box(style,r)

func _line(x:int,y:int,w:int,text:String,sz:int,col:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	draw_string(_font,Vector2(x,y),text,align,w,sz,col)

func _button(r:Rect2,text:String,paper:Color,ink:Color)->void:
	_box(r,paper,paper)
	_line(roundi(r.position.x),roundi(r.get_center().y)+5,roundi(r.size.x),text,12,ink,HORIZONTAL_ALIGNMENT_CENTER)

func _won(v:int)->String:
	var txt:=str(v)
	var j:=txt.length()-3
	while j>0:
		txt=txt.insert(j,",")
		j-=3
	return txt+"원"

func _draw_card(f,i:int,season:int)->void:
	var g=f.garden
	var r:=_card(i)
	var x:=int(r.position.x)
	var n:int=g.levels[i]
	var on:bool=i==selected
	var hidden:bool=not g.shown[i]
	var ink:=LIGHT if on else INK
	var show_next:bool=(on and confirming) or n==0
	var tier:int=mini(3,n+1) if show_next else n
	_box(r,LEAF if on else LIGHT,INK if on else RIM,8)
	_button(Rect2(x+10,73,22,22),str(i+1),GOLD if on else PAPER,INK)
	_line(x+39,89,138,Garden.TITLES[i],14,ink)
	var grass:Color=[Color("bfd897"),Color("96c69b"),Color("e2c78e"),Color("cddfe0")][season]
	_box(Rect2(x+9,100,168,75),grass,grass,5)
	for j in 13:
		var at:=Vector2(x+18+(j*43)%146,111+(j*j*17)%55)
		draw_rect(Rect2(at,Vector2(4,2)),grass.darkened(0.11))
		draw_rect(Rect2(at-Vector2(1,1),Vector2(2,2)),grass.lightened(0.38))
	Art.preview(self,Vector2(x+93,168),i,tier,g.styles[i],season,_clock)
	for j in 3:
		draw_rect(Rect2(x+10+j*14,191,11,6),GOLD if on and j<n else (LEAF if j<n else (INK if on else PAPER)))
	var label:String=Garden.STEPS[i][tier]
	if show_next:label+=" 예정"
	elif hidden:label+=" 보관"
	_line(x+54,198,119,label,12,ink,HORIZONTAL_ALIGNMENT_RIGHT)

func _draw()->void:
	if not visible or not is_instance_valid(host):return
	var f=host.state
	var g=f.garden
	var q:Dictionary=g.quote(f,Garden.IDS[selected])
	draw_rect(Rect2(0,0,640,360),Color("132c24ad"))
	_box(Rect2(16,10,608,334),PAPER,RIM,10)
	_box(Rect2(21,15,598,39),INK,INK,9)
	_line(34,41,148,"마당 꾸미기",17,LIGHT)
	_button(PATHS,"'  길과 울타리",GOLD,INK)
	_button(DRESS,";  옷장",PAPER,INK)
	_line(337,40,182,"목재 %d     %s"%[f.item_count("wood"),_won(f.coins)],13,LIGHT,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc  닫기",PAPER,INK)
	for i in 3:_draw_card(f,i,f._season_index())
	_box(Rect2(30,222,578,64),LIGHT,RIM)
	var ready:bool=q.reason==""
	var done:bool=q.level==3
	var name:String=("완성  ·  " if done else "다음  ·  ")+q.name
	_line(43,245,215,name,14,INK)
	var cost:String="목재 %d개     %s"%[q.wood,_won(q.price)] if not done else "모든 단계를 갖췄어요"
	_line(268,245,326,cost,13,CLAY if not ready and not done else LEAF,HORIZONTAL_ALIGNMENT_RIGHT)
	var tip:String=q.description if ready or done else q.reason
	if confirming:tip="목재와 비용을 내고 %s 꾸미기를 마칠까요?"%q.name
	elif notice!="":tip=notice
	_line(43,272,550,tip,12,MUTE)
	if confirming:
		_button(STYLE,"Esc  취소",RIM,INK)
		_button(ORDER,"Enter  확정",CLAY,LIGHT)
	else:
		var owned:bool=q.level>0
		_button(STYLE,"Tab  ·  "+Garden.STYLES[g.styles[selected]],LIGHT,MUTE if not owned else INK)
		_button(DISPLAY,"Space  ·  "+("치우기" if g.shown[selected] else "꺼내기"),LIGHT,MUTE if not owned else INK)
		_button(ORDER,"Enter  꾸미기" if ready else ("꾸미기 완료" if done else "재료와 비용 확인"),LEAF if ready else RIM,LIGHT if ready else MUTE)
