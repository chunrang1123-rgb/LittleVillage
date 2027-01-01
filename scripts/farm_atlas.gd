extends Control
## Illustrated village guide. Project the original or expanded farm into one frame.
## It emits a waypoint only. Movement, collision, and the clock stay with the host.
signal selected(destination: Vector2, label: String)
signal cancelled

const Yard = preload("res://scripts/courtyard.gd")
const Plan = preload("res://scripts/field_plan.gd")
const Buildings = preload("res://scripts/farm_buildings.gd")
const Store = preload("res://scripts/save_store.gd")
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
# The first 17 slots match the original travel guide. On a homestead, the
# watering well and orchard take the places of the old courtyard shops.
const HOME_LABELS := [
	Vector2(252,109), Vector2(298,143), Vector2(201,195), Vector2(145,128),
	Vector2(343,134), Vector2(371,107), Vector2(359,235), Vector2(457,146),
	Vector2(262,258), Vector2(168,249), Vector2(415,236), Vector2(529,146),
	Vector2(464,264), Vector2(546,264), Vector2(72,94), Vector2(541,219), Vector2(91,229)
]
const STONES := [
	["청룡",Vector2(1400,350),Vector2(577,176)],
	["백호",Vector2(-218,245),Vector2(63,194)],
	["주작",Vector2(740,580),Vector2(325,261)],
	["현무",Vector2(515,-115),Vector2(254,75)]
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
	_place_labels()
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

func _homestead_landmarks() -> void:
	for i in HOME_LABELS.size():
		points[i][2] = HOME_LABELS[i]
	points[0][1] = current.site_plan.at(current,"home")
	points[1][1] = current.site_plan.at(current,"plot0")
	points[2] = ["우물", current.site_plan.at(current,"well") + Vector2(0,10), HOME_LABELS[2], "우물이나 연못 가장자리에서 E로 물을 떠요."]
	# Target the walkable ground just in front of each trunk.
	points[3] = ["과수", current.site_plan.at(current,"tree0") + Vector2(0,15), HOME_LABELS[3], "가을에는 이 나무에서 사과를 따요."]
	if current.buildings.in_yard(current):
		points[7] = ["닭장", Buildings.COURT, Vector2(138,181), "E로 먹이를 주고 달걀을 모아요. V로 들어가요."]
	else:
		points[7][3] = "바깥 닭장은 야생동물에 대비해 철망을 보강해 주세요."
	if current.fields.beds.size() > 0:
		points[9][0] = "새 밭"
		points[9][1] = current.site_plan.at(current,"plot4")
		points[9][2] = _project(points[9][1]) + Vector2(0,22)
	points[9][3] = "첫 수확 후 F3으로 풀밭을 개간하고 묘목을 심어요."
	points[14][1] = Vector2(-222,66)
	points[15][3] = "동쪽 마을의 마트와 철물점에서 사고팔 수 있어요."
	points.append(["복숭아", current.site_plan.at(current,"tree1") + Vector2(0,15), Vector2(203,124), "여름에는 이 나무에서 복숭아를 따요."])
	points.append(["퇴비통", current.site_plan.at(current,"compost"), Vector2(144,101), "가축의 분뇨로 퇴비를 만들어요."])
	for idx in {7:"coop",8:"forest0",10:"cow",11:"grazing",12:"rabbit",13:"pig"}:
		points[idx][1]=current.site_plan.at(current,{7:"coop",8:"forest0",10:"cow",11:"grazing",12:"rabbit",13:"pig"}[idx])
	if not current.site_plan.placed.is_empty():
		for i in [0,1,2,3,7,8,10,11,12,13,17,18]:
			points[i][2]=_project(points[i][1])+Vector2(0,19)
	points.append(["냉이밭", Vector2(-215,153), Vector2(100,150), "봄에는 서쪽 울타리 밖에서 냉이 씨앗을 찾아보세요."])
	if current.guardians.available(current.day):
		for stone in STONES:
			points.append([stone[0],stone[1],stone[2],"돌 앞에서 E를 눌러 사방신의 이야기를 들어 보세요."])

func _place_labels() -> void:
	# Reserve the player, every pin and the south gate before placing labels.
	# A newly cleared field may be anywhere on the map, including by a sign.
	var blocked: Array[Rect2] = []
	if current != null:
		for entry in points:
			blocked.append(Rect2(_project(entry[1])-Vector2(8,8),Vector2(17,17)))
		blocked.append(Rect2(_project(_player)-Vector2(7,7),Vector2(15,15)))
		blocked.append(Rect2(_project(Yard.GATE)-Vector2(11,5),Vector2(22,12)))
	while _names.size() < points.size():
		_names.append(_label(Rect2(),"",11,CREAM,true))
	for i in _names.size():
		_names[i].visible = i < points.size()
		if i >= points.size():
			continue
		var entry: Array = points[i]
		var extent := Vector2(14 + 12 * len(entry[0]),18)
		var bounds := Rect2(entry[2]-extent/2,extent)
		if current != null:
			bounds = _free_label(bounds,blocked)
			blocked.append(bounds.grow(3))
			entry[2] = bounds.get_center()
		_names[i].text = entry[0]
		_names[i].position = bounds.position
		_names[i].size = bounds.size

func _free_label(desired: Rect2, blocked: Array[Rect2]) -> Rect2:
	var best := INF
	var result := desired
	# Prefer the hand-positioned label. If a dynamic pin overlaps, find the
	# nearest clear slot in increasing steps of roughly one caption height.
	for radius in range(0,600,10):
		if radius * radius >= best:
			break
		for dx in range(-radius,radius+1,10):
			for dy in range(-radius,radius+1,10):
				if maxi(absi(dx),absi(dy)) != radius:
					continue
				var candidate := Rect2(desired.position + Vector2(dx,dy),desired.size)
				var distance := dx*dx + dy*dy
				if distance >= best or not MAP.encloses(candidate):
					continue
				var clear := true
				for other in blocked:
					if candidate.intersects(other):
						clear = false
						break
				if clear:
					result = candidate
					best = distance
	return result

func open_map(player: Vector2,farm=null) -> void:
	if visible:
		return
	current = farm if farm != null and farm.frontier else null
	points = LANDMARKS.duplicate(true)
	_player = player.clamp(Store.FRONTIER_MIN if current != null else Vector2.ZERO,Store.FRONTIER_MAX)
	if current != null:
		_homestead_landmarks()
	_place_labels()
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
	if current != null:
		_title.text += "   ·   울타리 안  (안전)" if Yard.BASE_YARD.has_point(points[choice][1]) else "   ·   울타리 밖"
	_hint.text = points[choice][3]
	for i in range(points.size()):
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
			for i in range(points.size()):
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
	var origin := Store.FRONTIER_MIN if current != null else Vector2.ZERO
	return (MAP.position + (point-origin) / (Store.FRONTIER_MAX-origin) * MAP.size).round()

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
	if current == null:
		_draw_legacy()
	else:
		_draw_homestead()
	for i in range(points.size()):
		var pos := _project(points[i][1])
		var label_at: Vector2 = points[i][2]
		var focused := choice == i
		var tint := GOLD if focused else CREAM
		draw_line(pos,label_at,INK,2.0)
		draw_rect(Rect2(pos-Vector2(4,4),Vector2(9,9)),INK)
		draw_rect(Rect2(pos-Vector2(2,2),Vector2(5,5)),tint)
		if focused:
			draw_rect(Rect2(pos-Vector2(7,7),Vector2(15,15)),GOLD,false,2.0)
	for i in range(points.size()):
		draw_rect(_names[i].get_rect(), GOLD if i == choice else INK)
	# A scarlet diamond distinguishes the moving player from square waypoints.
	for center in [Vector2(183,38),_project(_player)]:
		var point: Vector2 = center
		for j in range(-6,7):
			var r := 6-absi(j)
			_block(int(point.x)-r,int(point.y)+j,2*r+1,1,"#fff1cd")
			if r > 1:
				_block(int(point.x)-r+2,int(point.y)+j,2*r-3,1,"#c54735")

func _draw_legacy() -> void:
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
		for col in range(4):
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
		var entrance := _project(entry[0])
		var x := int(entrance.x)
		var y := int(entrance.y)
		_block(x-30,y-15,60,27,"#786447")
		_block(x-28,y-13,56,23,"#bbcb82")
		_roof(x,y-14,entry[1])
		_block(x-2,y-6,5,12,"#ebd29a")
	_roof(183,123,false)
	_roof(372,239,true)
	_roof(267,220,true)
	_roof(297,220,true)
	for i in range(5):
		_block(329-i*3,114+i*4,15+i*6,5,"#536966")
	_block(329,123,13,10,"#283a43")
	_block(327,122,17,3,"#b48350")

func _region(area: Rect2, tint: String) -> void:
	var start := _project(area.position)
	draw_rect(Rect2(start,_project(area.end)-start), Color(tint))

func _draw_homestead() -> void:
	# Roads and boundaries use the same world-space survey as collision.
	_region(Rect2(Store.FRONTIER_MIN.x,378,Store.FRONTIER_MAX.x-Store.FRONTIER_MIN.x,46),"#ebc88c")
	for x in [740,900,1020,1260]:
		_region(Rect2(x-11,128 if x == 900 else 292,22,270 if x == 900 else 106),"#ebc88c")
	for pair in [[32,607],[425,466],[740,620],[866,564],[1057,491],[1287,491]]:
		_region(Rect2(pair[0]-11,398,22,pair[1]-398),"#ebc88c")
	for exit_at in [Vector2(900,50),Vector2(740,620),Vector2(32,607)]:
		var pos := _project(exit_at)
		var vertical := -1 if exit_at.y < 100 else 1
		for i in 5:
			_block(int(pos.x)-i,int(pos.y)+(2-i)*vertical,2*i+1,2,"#325547")
	_region(Plan.POND,"#5497a8")
	_region(Plan.POND.grow(-9),"#6ab5bf")
	for i in 10:
		var wave := _project(Plan.POND.position+Vector2(12+posmod(i*23,133),13+posmod(i*41,95)))
		_block(int(wave.x),int(wave.y),7,1,"#c5e6dd")
	var mine := _project(points[4][1])
	for i in 5:
		_block(int(mine.x)-8-i*3,int(mine.y)-22+i*4,16+i*6,5,"#536966")
	_block(int(mine.x)-7,int(mine.y)-12,14,11,"#283a43")
	_block(int(mine.x)-9,int(mine.y)-13,18,3,"#b48350")
	var yard := Yard.BASE_YARD
	_region(yard,"#ebd098")
	_region(yard.grow(-14),"#d9cd88")
	_region(Rect2(353,165,38,233),"#f6e2b8")
	_region(Rect2(-84,275,453,24),"#ead396")
	_region(Rect2(215,149,28,147),"#ead396")
	for rail in Yard.rails(yard):
		_region(rail,"#825537")
		_region(Rect2(rail.position, Vector2(rail.size.x,4) if rail.size.x>rail.size.y else Vector2(4,rail.size.y)),"#c49159")
	for sign in [-1,1]:
		var peg := _project(Yard.GATE + Vector2(sign*(Yard.GATE_HALF+5),0))
		_block(int(peg.x)-2,int(peg.y)-6,5,9,"#673f2a")
		_block(int(peg.x)-2,int(peg.y)-6,5,3,"#ffe3a5")
	var home := _project(points[0][1])
	_roof(int(home.x),int(home.y)-6,false)
	for dx in [0,48]:
		for dy in [0,48]:
			var plot := _project(current.site_plan.at(current,"plot"+str((dx+2*dy)/48)))
			_block(int(plot.x)-7,int(plot.y)-5,14,11,"#835e41")
			_block(int(plot.x)-4,int(plot.y)-3,8,6,"#94c359")
	var compost := _project(points[18][1])
	_block(int(compost.x)-8,int(compost.y)-10,16,9,"#895937")
	_block(int(compost.x)-8,int(compost.y)-9,16,2,"#ca9663")
	draw_circle(_project(current.site_plan.at(current,"well")),8,Color("#73594c"))
	draw_circle(_project(current.site_plan.at(current,"well")),6,Color("#77bbcc"))
	for i in current.fields.beds.size():
		draw_rect(Rect2(_project(current.site_plan.at(current,"plot"+str(i+4)))-Vector2(6,5),Vector2(12,10)),Color("#855e43"))
	for p in current.fields.wild:
		draw_circle(_project(p),4,Color("#396855"))
	for i in current.fields.trees.size():
		var t:Dictionary=current.fields.trees[i]
		var fruit := _project(current.site_plan.at(current,"tree"+str(i))) - Vector2(0,6)
		draw_circle(fruit,6,Color("#50804a"))
		draw_circle(fruit,3,Color("#ef7461") if t.fruit == 0 else Color("#ffbf87"))
	for i in 2:
		var forest := _project(current.site_plan.at(current,"forest"+str(i)))
		_pine(int(forest.x),int(forest.y))
	for id in ["coop","cow","grazing","rabbit","pig"]:
		var pin: int = {"coop":7,"cow":10,"grazing":11,"rabbit":12,"pig":13}[id]
		var at := _project(points[pin][1])
		if current.housing_built(id):
			_roof(int(at.x),int(at.y)-10,id!="grazing")
		else:
			draw_rect(Rect2(at-Vector2(21,13),Vector2(42,20)),Color("#879650"),false,2.0)
