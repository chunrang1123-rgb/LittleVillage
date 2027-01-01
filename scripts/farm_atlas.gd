extends Control
## Illustrated village guide. Coordinates use the farm's 1460 × 640 world.
## It emits a waypoint only. Movement, collision, and the clock stay with the host.
signal selected(destination: Vector2, label: String)
signal cancelled

const MAP := Rect2(40, 62, 560, 218)
const CONFIRM := Rect2(463, 291, 137, 40)
const CANCEL := Rect2(507, 25, 93, 26)
const INK := Color("#213e42")
const CREAM := Color("#fff2cc")
const GOLD := Color("#ffcf70")
const LANDMARKS := [
	["집", Vector2(372,223), Vector2(183,105), "Y 툇마루 · V 집 증축 · C 휴식 · E 취침 · J 요리"],
	["텃밭", Vector2(458,247), Vector2(208,171), "집 옆 네 칸에 씨앗을 심고 물을 주세요."],
	["씨앗 상점", Vector2(591,487), Vector2(256,210), "이번 계절에 심을 씨앗을 골라 보세요."],
	["판매소", Vector2(671,487), Vector2(299,259), "수확물과 물고기, 광물을 골라 팔 수 있어요."],
	["광산", Vector2(772,194), Vector2(311,108), "광맥을 캐고 수호자에게 도전해 보세요."],
	["잣나무 숲", Vector2(802,100), Vector2(401,91), "산더덕 씨앗과 황금 다람쥐의 흔적을 찾아보세요."],
	["낚시터", Vector2(742,398), Vector2(329,222), "E 또는 Space로 낚시 화면에 들어가 입질과 장력을 조절해요."],
	["닭장", Vector2(1020,292), Vector2(431,123), "닭장 앞 E로 닭·오리·오골계·꿩을 함께 보살펴요."],
	["임업 구역", Vector2(425,466), Vector2(213,251), "묘목을 심고 다 자란 나무에서 목재를 얻어요."],
	["서쪽 밭", Vector2(123,450), Vector2(97,251), "여덟 칸의 밭을 갈아 농사를 넓혀 보세요."],
	["우사", Vector2(866,564), Vector2(373,266), "우사 앞 E로 여러 젖소의 우유와 분뇨를 얻어요."],
	["방목 축사", Vector2(1260,292), Vector2(523,123), "양·염소·알파카를 위한 축사를 건설하고 관리해요."],
	["토끼 축사", Vector2(1057,491), Vector2(445,255), "토끼 축사를 건설해 앙고라토끼 여러 마리를 키워요."],
	["돼지 축사", Vector2(1287,491), Vector2(534,255), "돼지 축사를 건설하고 흑돼지를 입식해요."],
	["산나물터", Vector2(72,235), Vector2(89,113), "봄이면 냉이 씨앗을 찾을 수 있어요."],
	["솔내마을",Vector2(1428,398),Vector2(559,205),"동쪽 길목에서 E · 마을에 들어가면 M으로 식당 찾기"],
	["서쪽 일터",Vector2(32,398),Vector2(82,190),"서쪽 길목에서 E · 일터에서 M으로 사업장 찾기"],
]
var choice := 0
var _player := Vector2.ZERO
var _title: Label
var _hint: Label
var _names: Array[Label] = []
var _previous: Control

var points:=LANDMARKS.duplicate(true)
var current
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	font.allow_system_fallback = true
	var t := Theme.new()
	t.default_font = font
	theme = t
	_label(Rect2(40,22,128,32), "산골마을 지도", 18, CREAM)
	_label(Rect2(195,25,72,26), "내 위치", 12, CREAM)
	_label(Rect2(262,25,240,26), "방향키 · Tab · 클릭으로 선택", 12, Color("#b1d6c3"))
	_label(CANCEL,"닫기  [G]",12,CREAM,true)
	_label(CONFIRM,"길 표시  [Enter]",14,INK,true)
	_title = _label(Rect2(40,285,401,22),"",15,GOLD)
	_hint = _label(Rect2(40,307,415,26),"",12,CREAM)
	for entry in points:
		var center: Vector2 = entry[2]
		var width := 14 + 12 * len(entry[0])
		var bounds := Rect2(center - Vector2(width/2.0,9), Vector2(width,18))
		_names.append(_label(bounds,entry[0],11,CREAM,true))
	hide()

func _label(bounds: Rect2, value: String, point_size: int, tint: Color, centered := false) -> Label:
	var l := Label.new()
	l.text = value
	l.position = bounds.position
	l.size = bounds.size
	l.add_theme_font_size_override("font_size", point_size)
	l.add_theme_color_override("font_color", tint)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	add_child(l)
	return l

func open_map(player: Vector2,farm=null) -> void:
	current=farm if farm!=null and farm.frontier else null
	points=LANDMARKS.duplicate(true)
	if current!=null:
		points[2]=["우물",Vector2(230,257),Vector2(119,141),"우물이나 연못 가장자리에서 E로 물을 떠요."]
		points[3]=["과수",Vector2(536,201),Vector2(257,123),"여름에는 복숭아, 가을에는 사과와 배를 따요."]
		if current.buildings.in_yard(current):
			points[7][1]=Vector2(298,300)
			points[7][2]=Vector2(147,171)
			points[7][3]="닭장 앞 E로 먹이를 주고 달걀을 모아요. V로 들어가요." if current.housing_built("coop") else "마당에 작은 닭장을 지어 보세요."
		if current.fields.beds.size()>0:
			points[9][1]=current.fields.beds[0]
			points[9][0]="새 밭"
		points[9][3]="첫 수확 후 F3으로 풀밭을 개간하고 묘목을 심어요."
		points[15][3]="동쪽 마을의 마트와 철물점에서 사고팔 수 있어요."
	for i in _names.size():
		_names[i].text=points[i][0]
		_names[i].position=points[i][2]-_names[i].size/2
	if visible:
		return
	_player = player.clamp(Vector2.ZERO,Vector2(1460,640))
	_previous = get_viewport().gui_get_focus_owner()
	show()
	grab_focus()
	var nearest := 0
	for i in range(points.size()):
		if _player.distance_squared_to(points[i][1]) < _player.distance_squared_to(points[nearest][1]):
			nearest = i
	_select(nearest)

func close_map() -> void:
	if has_focus():
		release_focus()
	hide()
	if is_instance_valid(_previous) and _previous.is_visible_in_tree() and _previous.focus_mode != Control.FOCUS_NONE:
		_previous.grab_focus()
	_previous = null

func _select(index: int) -> void:
	choice = posmod(index, points.size())
	_title.text = points[choice][0]
	_hint.text = points[choice][3]
	for i in range(_names.size()):
		_names[i].add_theme_color_override("font_color", INK if i == choice else CREAM)
	queue_redraw()

func _direction(dir: Vector2) -> void:
	var best := INF
	var next := choice
	for i in range(points.size()):
		var diff: Vector2 = points[i][2] - points[choice][2]
		var forward := diff.dot(dir)
		if forward <= 0.0:
			continue
		var cost := forward + 2.3*absf(diff.cross(dir))
		if cost < best:
			best = cost
			next = i
	_select(next)

func _confirm() -> void:
	var entry: Array = points[choice]
	close_map()
	selected.emit(entry[1],entry[0])

func _cancel() -> void:
	close_map()
	cancelled.emit()

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		match key:
			KEY_ESCAPE, KEY_G: _cancel()
			KEY_TAB: _select(choice + (-1 if event.shift_pressed else 1))
			KEY_A, KEY_LEFT: _direction(Vector2.LEFT)
			KEY_D, KEY_RIGHT: _direction(Vector2.RIGHT)
			KEY_W, KEY_UP: _direction(Vector2.UP)
			KEY_S, KEY_DOWN: _direction(Vector2.DOWN)
			KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _confirm()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if CANCEL.has_point(point):
			_cancel()
		elif CONFIRM.has_point(point):
			_confirm()
		else:
			var best := 15.0
			var index := -1
			for i in range(_names.size()):
				if _names[i].get_rect().has_point(point):
					index = i
					break
				var distance := point.distance_to(_project(points[i][1]))
				if distance < best:
					index = i
					best = distance
			if index >= 0:
				_select(index)
				if event.double_click:
					_confirm()

func _project(point: Vector2) -> Vector2:
	return (MAP.position + point / Vector2(1460,640) * MAP.size).round()

func _block(x: int, y: int, w: int, h: int, ink: String) -> void:
	draw_rect(Rect2(x,y,w,h),Color(ink))

func _pine(x: int, y: int) -> void:
	_block(x-1,y-5,3,6,"#795a3d")
	_block(x-6,y-9,13,6,"#3f7755")
	_block(x-4,y-13,9,6,"#548656")
	_block(x-2,y-17,5,7,"#6c9a55")
	_block(x-2,y-13,2,5,"#8cb264")
	_block(x+3,y-8,3,4,"#315b44")

func _roof(x: int, y: int, clay: bool) -> void:
	_block(x-16,y-5,33,12,"#855e43")
	_block(x-14,y-4,29,8,"#ffdf9e")
	_block(x-3,y-2,6,8,"#76583f")
	for i in range(4):
		_block(x-12-i*3,y-15+i*3,25+i*6,3,"#ba6944" if clay else "#45505c")
	_block(x-20,y-6,41,2,"#483e37")
	_block(x-15,y-15,31,2,"#d39260" if clay else "#6a7980")

func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(Vector2.ZERO, size),Color(0.04,0.07,0.1,0.75))
	draw_rect(Rect2(21,10,598,340),INK)
	draw_rect(Rect2(21,10,598,340),Color("#ddc08a"),false,2)
	draw_rect(MAP.grow(3),Color("#ddc08a"))
	draw_rect(MAP,Color("#aec37c"))
	for i in range(113):
		var x := 40 + posmod(i*347,551)
		var y := 66 + posmod(i*149,209)
		_block(x,y,2,4,"#91aa60")
		_block(x+3,y+2,2,2,"#91aa60")
	# North ridgeline and far pine forests.
	for i in range(112):
		var h := 11 + roundi(8*sin(i*0.38)+7*sin(i*0.19))
		_block(40+i*5,62,5,12+h,"#739263")
		_block(40+i*5,62,5,6+h,"#4e7460")
	for i in range(28):
		_pine(51+i*19,82+posmod(i*21,17))
	for i in range(18):
		_pine(353 + posmod(i*37,34), 105+posmod(i*17,47))
	# Trails run where the player actually walks.
	_block(40,189,560,17,"#b7a16d")
	_block(40,191,560,13,"#efce8e")
	for x in [183,273,424,468,512,556]:
		_block(x-4,135 if x<300 else 161,9,59 if x<300 else 34,"#eed098")
	_block(104,103,157,78,"#745f44")
	_block(107,106,151,72,"#dcc188")
	_block(178,128,10,67,"#f7e2b4")
	_block(264,202,8,26,"#eed098")
	_block(268,222,104,9,"#eed098")
	_block(159,202,9,22,"#eed098")
	_block(160,216,79,8,"#eed098")
	_block(286,145,77,45,"#819e6c")
	_block(290,147,70,42,"#64a3a8")
	_block(296,150,57,35,"#6eb8be")
	for i in range(10):
		_block(299+posmod(i*13,44),152+posmod(i*17,30),7,1,"#b8dcd1")
	_block(317,184,17,12,"#916c4b")
	_block(320,186,11,7,"#bb925d")
	for row in range(2):
		for col in range(4 if current==null else 0):
			_block(61+18*col,209+16*row,15,13,"#855e43")
			_block(63+18*col,211+16*row,11,9,"#bf8c56")
		for col in range(2):
			_block(194+18*col,150+15*row,15,13,"#835e41")
			_block(197+18*col,153+15*row,8,5,"#94c359")
	for x in [195,206,228,239]:
		_pine(x,230)
	for x in [64,78,88,102,114]:
		_pine(x,158+posmod(x,18))
	# Each building + yard is represented as one shared farm facility.
	# World positions here match the selectable entrance markers.
	for entry in [[Vector2(1020,292),true], [Vector2(1260,292),false], [Vector2(1057,491),true], [Vector2(1287,491),false]]:
		if current!=null:
			var id:String={1020:"coop",1260:"grazing",1057:"rabbit",1287:"pig"}[int(entry[0].x)]
			if not current.housing_built(id):continue
			if id=="coop" and current.buildings.in_yard(current):
				_roof(154,144,true)
				continue
		var entrance := _project(entry[0])
		var x := int(entrance.x)
		var y := int(entrance.y)
		_block(x-30,y-15,60,27,"#786447")
		_block(x-28,y-13,56,23,"#bbcb82")
		_roof(x,y-14,entry[1])
		_block(x-2,y-6,5,12,"#ebd29a")
	_roof(183,123,false)
	if current==null or current.housing_built("cow"):_roof(372,239,true)
	if current==null:
		_roof(267,220,true)
		_roof(297,220,true)
	else:
		for b in current.fields.beds:draw_rect(Rect2(_project(b)-Vector2(6,5),Vector2(12,10)),Color("855e43"))
		for p in current.fields.wild:draw_circle(_project(p),4,Color("396855"))
		for t in current.fields.trees:draw_circle(_project(t.at),4,Color("ffbd75"))
	for i in range(5):
		_block(329-i*3,114+i*4,15+i*6,5,"#536966")
	_block(329,123,13,10,"#283a43")
	_block(327,122,17,3,"#b48350")
	for i in range(_names.size()):
		var pos := _project(points[i][1])
		var label_at: Vector2 = points[i][2]
		var current := choice == i
		var tint := GOLD if current else CREAM
		draw_line(pos,label_at,INK,2.0)
		draw_rect(Rect2(pos-Vector2(4,4),Vector2(9,9)),INK)
		draw_rect(Rect2(pos-Vector2(2,2),Vector2(5,5)),tint)
		if current:
			draw_rect(Rect2(pos-Vector2(7,7),Vector2(15,15)),GOLD,false,2.0)
	for i in range(_names.size()):
		draw_rect(_names[i].get_rect(), GOLD if i == choice else INK)
	# A scarlet diamond distinguishes the moving player from square waypoints.
	for center in [Vector2(183,38),_project(_player)]:
		var point: Vector2 = center
		for j in range(-6,7):
			var r := 6-absi(j)
			_block(int(point.x)-r,int(point.y)+j,2*r+1,1,"#fff1cd")
			if r > 1:
				_block(int(point.x)-r+2,int(point.y)+j,2*r-3,1,"#c54735")
