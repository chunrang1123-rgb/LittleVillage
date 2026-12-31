extends Control
## A visit is only committed on a deliberate key or button press.
signal closed
const Art=preload("res://scripts/minhwa_art.gd")
const District=preload("res://scripts/district.gd")
const TINT:=["#365477","#953c2e","#306641","#a34123","#254c7b","#16675e"]
const DESK:=["귀농 지원","소포 찾기","영농 자재","산불 예방","마을 순찰","동네 진료"]
const CREAM:=Color("#fff9e7")
const INK:=Color("#233d33")
const SOFT:=Color("#636850")
const CLOSE:=Rect2(487,65,78,29)
const BUTTON:=Rect2(395,236,159,35)
var office:=-1
var receipt:=""
var _farm
var _font:=SystemFont.new()
var _hover:=false

func _ready()->void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])

func open_view(farm,i:int)->void:
	if i<0 or i>=District.PUBLIC.size(): return
	_farm=farm
	office=i
	receipt=""
	_hover=false
	show()
	queue_redraw()

func close_view()->void:
	if not visible: return
	hide()
	_farm=null
	office=-1
	closed.emit()

func _use()->void:
	if receipt!="":
		close_view()
		return
	if _farm.civic.status(_farm,office).enabled:
		receipt=_farm.civic.use(_farm,office)
		queue_redraw()

func _input(e:InputEvent)->void:
	if not is_visible_in_tree(): return
	if e is InputEventKey:
		get_viewport().set_input_as_handled()
		if not e.pressed or e.echo: return
		match e.physical_keycode if e.physical_keycode else e.keycode:
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _use()
			KEY_ESCAPE: close_view()
	elif e is InputEventMouse:
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*e.position
		var hit:=BUTTON.has_point(p)
		if hit!=_hover:
			_hover=hit
			queue_redraw()
		if e is InputEventMouseButton:
			get_viewport().set_input_as_handled()
			if not e.pressed or e.button_index!=MOUSE_BUTTON_LEFT or e.double_click: return
			if CLOSE.has_point(p): close_view()
			elif hit: _use()

func _panel(r:Rect2,tone:Color,corner:=5)->void:
	var style:=StyleBoxFlat.new()
	style.bg_color=tone
	style.set_corner_radius_all(corner)
	draw_style_box(style,r)

func _line(value:String,x:int,y:int,width:int,size:int,tone:Color,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while size>10 and _font.get_string_size(value,align,-1,size).x>width: size-=1
	draw_string(_font,Vector2(x,y),value,align,width,size,tone)

func _draw()->void:
	if not visible or _farm==null: return
	var s:Dictionary=_farm.civic.status(_farm,office)
	var color:=Color(TINT[office])
	var active:bool=s.enabled or receipt!=""
	var v=_farm.vitals
	draw_rect(Rect2(0,0,640,360),Color("#132c258c"))
	_panel(Rect2(62,62,524,248),Color("#132a2599"),11)
	_panel(Rect2(58,55,524,248),Color("#f8efd7"),11)
	_panel(Rect2(58,55,524,49),color,10)
	draw_rect(Rect2(58,89,524,15),color)
	_line(District.OFFICES[office],78,87,100,19,CREAM)
	_line(s.hours,185,85,119,12,CREAM)
	_line("소지금  %d원"%_farm.coins,305,85,160,13,Color("#ffdc9a"),HORIZONTAL_ALIGNMENT_RIGHT)
	_panel(CLOSE,Color("#ffffff22"))
	_line("Esc  닫기",487,84,78,12,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	_panel(Rect2(74,120,149,150),Color("#e5dfc2"),9)
	Art.sprite(self,"civic",office,Rect2(81,126,135,117))
	_line("솔내마을",74,261,149,11,SOFT,HORIZONTAL_ALIGNMENT_CENTER)
	_line(s.title if office==5 else DESK[office],241,144,119,17,color)
	_line(_farm.time_text().right(5),423,143,128,12,SOFT,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(241,154),Vector2(552,154),Color("#cfc5a9"))
	if receipt=="":
		_line(s.line1,241,181,311,14,INK)
		_line(s.line2,241,206,311,13,color if active else SOFT)
	else:
		_line(receipt,241,180,311,14,color)
		_line("체력 %d / %d     기력 %d / %d"%[v.health,v.max_health,v.stamina,v.max_stamina] if office==5 else "다음에 또 들러 주세요.",241,206,311,13,INK)
	var summary:String="기력 %d / %d"%[v.stamina,v.max_stamina]
	if office==5: summary="체력 %d / %d"%[v.health,v.max_health]
	if office==2: summary="하루 한 묶음"
	if office==1: summary="매주 한 번"
	if office==0: summary="한 철에 한 번"
	_line(summary,241,258,140,12,SOFT)
	_panel(BUTTON,color.lightened(0.1 if _hover else 0.0) if active else Color("#d6cfb7"))
	_line("Enter   "+("돌아가기" if receipt!="" else s.action) if active else "이용 대기",395,259,159,13,CREAM if active else SOFT,HORIZONTAL_ALIGNMENT_CENTER)
