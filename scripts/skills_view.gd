extends Control
## O opens the player's field notebook. All gains and costs live in GameState.
signal closed
signal changed(note: String)

const Art = preload("res://scripts/minhwa_art.gd")
const INK := Color("#342e21")
const MUTED := Color("#69593f")
const PAPER := Color("#f4e8ce")
const CREAM := Color("#fff8e7")
const RIM := Color("#c9b691")
const PINE := Color("#203f36")
const JADE := Color("#2f6951")
const MINT := Color("#d4e9d0")
const GOLD := Color("#ffda86")
const OCHRE := Color("#9b5129")
const CLOSE := Rect2(525,22,77,27)
const USE := Rect2(427,255,161,32)
const MEMORY_HINTS := {
	"farm":"봄 아침 · 만식과 첫 이랑",
	"ranch":"장날 오전 · 태경과 사료 포대",
	"forest":"한낮 정자 · 순덕과 새참",
	"explore":"아침 7시 48분 · 현우의 첫 편지"
}
# Profession emblem, teacher portrait and a serving of the signature dish.
const ILLUSTRATIONS := {
	"farm":["market_life",8,"village_life",13,9],
	"ranch":["supplies",4,"neighbors",11,10],
	"forest":["implements",3,"neighbors",15,8],
	"explore":["implements",13,"village_life",12,12]
}

var selected := 0
var _farm
var _rows: Array[Dictionary]=[]
var _notice := ""
var _font := SystemFont.new()
var _skins := {}
var _hover := Vector2(-1,-1)

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func open_view(farm) -> void:
	_farm=farm
	_rows=_farm.life.rows(farm)
	if _rows.is_empty(): return
	selected=0
	for i in range(_rows.size()):
		if _rows[i].active: selected=i
	_notice=""
	_hover=Vector2(-1,-1)
	show()
	queue_redraw()

func close_view() -> void:
	if not visible: return
	hide()
	_farm=null
	_rows.clear()
	closed.emit()

func _select(index: int) -> void:
	if index<0 or index>=_rows.size(): return
	selected=index
	_notice=""
	queue_redraw()

func _activate() -> void:
	# Free reversible toggle. A stale view must never activate a locked skill.
	var before: String=_farm.life.active
	var id: String=_rows[selected].id
	_rows=_farm.life.rows(_farm)
	if not _rows[selected].unlocked:
		_notice="일손을 익히거나 추천 음식을 맛보세요. 이웃 곁에서 Q로 배울 수도 있어요."
	elif _rows[selected].id==id:
		_notice=_farm.activate_skill(id)
		_rows=_farm.life.rows(_farm)
		if _farm.life.active!=before: changed.emit(_notice)
	queue_redraw()

func _row_box(i: int) -> Rect2:
	return Rect2(34,68+i*58,205,53)

func _press(key: int) -> void:
	match key:
		KEY_O,KEY_ESCAPE: close_view()
		KEY_UP,KEY_W: _select(posmod(selected-1,_rows.size()))
		KEY_DOWN,KEY_S: _select(posmod(selected+1,_rows.size()))
		KEY_ENTER,KEY_KP_ENTER: _activate()
		_:
			if key>=KEY_1 and key<=KEY_4: _select(key-KEY_1)
			elif key>=KEY_KP_1 and key<=KEY_KP_4: _select(key-KEY_KP_1)

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_press(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		queue_redraw()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.double_click: return
		var p: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _select(maxi(0,selected-1))
			MOUSE_BUTTON_WHEEL_DOWN: _select(mini(_rows.size()-1,selected+1))
			MOUSE_BUTTON_LEFT:
				if CLOSE.has_point(p): close_view()
				elif USE.has_point(p): _activate()
				else:
					for i in range(_rows.size()):
						if _row_box(i).has_point(p):
							_select(i)
							break

func _box(rect: Rect2, fill: Color, edge: Color, radius:=6) -> void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_corner_radius_all(radius)
		style.set_border_width_all(1)
		_skins[key]=style
	draw_style_box(_skins[key],rect)

func _text(s: String,x: float,y: float,w: float,px: int,tint: Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _row(i: int) -> void:
	var row: Dictionary=_rows[i]
	var image: Array=ILLUSTRATIONS[row.id]
	var b:=_row_box(i)
	var y:=b.position.y
	var on:=i==selected
	var hover:=b.has_point(_hover)
	var ink:=CREAM if on else INK
	_box(b,PINE if on else (MINT if hover else CREAM),JADE if on or hover else RIM)
	_text(str(i+1),38,y+31,17,11,GOLD if on else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	_box(Rect2(58,y+7,39,39),PAPER if on else Color("#f3e6c8"),RIM,18)
	Art.sprite(self,image[0],image[1],Rect2(62,y+11,31,31))
	_text(row.title,106,y+21,82,13,ink)
	_text(str(row.value),205,y+21,20,14,GOLD if on else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	if row.active:
		_box(Rect2(170,y+7,37,17),GOLD if on else JADE,PINE,5)
		_text("사용 중",170,y+19,37,10,PINE if on else CREAM,HORIZONTAL_ALIGNMENT_CENTER)
	for j in range(10):
		var tint: Color = (GOLD if on else JADE) if j<row.value else (Color("#597165") if on else Color("#ded1b5"))
		draw_rect(Rect2(106+12*j,y+32,10,7),tint)

func _bonus(y: float, sheet: String, frame: int, label: String, name_: String, earned: bool) -> void:
	_box(Rect2(268,y,320,32),Color("#e5edd8") if earned else Color("#f4e9d0"),RIM)
	if sheet.is_empty():
		_box(Rect2(278,y+6,27,20),JADE if earned else PINE,PINE,4)
		_text("T",278,y+20,27,12,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
		_text(name_,313,y+20,201,12,PINE)
	else:
		Art.sprite(self,sheet,frame,Rect2(275,y+1,33,30))
		_text(label,313,y+20,55,11,MUTED)
		_text(name_,374,y+21,138,13,PINE)
	_text("완료  +1" if earned else "첫 회  +1",516,y+20,61,11,JADE if earned else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)

func _detail(row: Dictionary) -> void:
	var image: Array=ILLUSTRATIONS[row.id]
	_box(Rect2(250,68,354,227),CREAM,RIM,8)
	_text(row.skill,268,91,154,17,PINE)
	_text(row.effect,398,90,189,12,JADE,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(row.detail,268,112,180,12,MUTED)
	_text("일손 4회마다 +1  (최대 +2)",422,112,166,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_bonus(122,image[2],image[3],"곁에서 Q",row.teacher,row.lesson)
	_bonus(158,"bapsang",image[4],"맛보기",row.food,row.tasted)
	_bonus(194,"",0,"",MEMORY_HINTS[row.id],row.get("memory",false))
	_text("능력 2, 4, 7단계에 기력 절약 효과가 커져요.",268,244,320,11,MUTED)
	_text(row.requirement,268,276,150,12,JADE if row.unlocked else MUTED)
	var active: bool=row.active
	var fill:=Color("#e7ddc6")
	if row.unlocked:
		fill=(OCHRE if active else JADE).lightened(0.12 if USE.has_point(_hover) else 0.0)
	_box(USE,fill,PINE if row.unlocked else RIM)
	var button:="사용 해제" if active else ("기술 사용" if _farm.life.active.is_empty() else "이 기술로 변경")
	_text(button if row.unlocked else "아직 배우는 중",USE.position.x,276,USE.size.x,13,CREAM if row.unlocked else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	if not visible or _farm==null or _rows.is_empty(): return
	draw_rect(Rect2(0,0,640,360),Color("#101e20ad"))
	_box(Rect2(18,12,604,336),PAPER,RIM,12)
	_box(Rect2(23,17,594,38),PINE,JADE,8)
	draw_rect(Rect2(36,26,3,19),GOLD)
	_text("생활 기술",49,42,127,17,CREAM)
	_text("한 번에 한 가지만  ·  전환 비용 없음",170,41,332,12,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_box(CLOSE,GOLD if CLOSE.has_point(_hover) else CREAM,RIM)
	_text("닫기  O",CLOSE.position.x,40,CLOSE.size.x,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(_rows.size()): _row(i)
	_detail(_rows[selected])
	draw_line(Vector2(34,306),Vector2(604,306),RIM,1.0)
	var line:="↑↓ 또는 1~4   선택      ·      Enter   사용 / 해제      ·      O 또는 Esc   닫기"
	_text(line if _notice.is_empty() else _notice,34,330,570,12,MUTED if _notice.is_empty() else JADE,HORIZONTAL_ALIGNMENT_CENTER)
