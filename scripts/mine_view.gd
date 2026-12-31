extends Control
## Pixel mine and encounter presentation, drawn in the farm's 640 x 360 viewport.
const INK := Color("#101625")
const PANEL := Color("#1c2738")
const RULE := Color("#394856")
const TEXT := Color("#f9efda")
const FAINT := Color("#afc1ce")
const MINT := Color("#88ebcf")
const GOLD := Color("#f7c16b")
const PINK := Color("#ff9583")
const BLUE := Color("#9db8ef")
const Minhwa = preload("res://scripts/minhwa_art.gd")
const Vitals = preload("res://scripts/player_vitals.gd")
const Mine = preload("res://scripts/expedition.gd")
const HERO := [
	".....kkkkkk.....",
	"....kggggggk....",
	"....klyygggk....",
	"..kkyyhhyyyykk..",
	".kyyyyhhyyyyyyk.",
	"..kkbbbbbbbbkk..",
	"....kbssssbk....",
	"....kessssek....",
	"....ksswwssk....",
	".....kssssk.....",
	"....kytaatyk....",
	"...kyytmmtyyk...",
	"...kssmaamssk...",
	"....kkttttkk....",
	".....kakkak.....",
	"....kbbkkbbk....",
]
const FOE := [
	".......oo.......",
	"....o.o11o.o....",
	"...o1o1221o1o...",
	"...o21222212o...",
	"..o3333333333o..",
	"..o3444444443o..",
	".o344114411443o.",
	".o333224422333o.",
	"..o3333333333o..",
	".oo4o332233o4oo.",
	"o33o43211234o33o",
	"o34o43322334o43o",
	"o44oo433334oo44o",
	".oo.o44oo44o.oo.",
	"...o334oo433o...",
	"...oooo..oooo...",
]
const GEM := [
	".....o..",
	"....o1o.",
	".o.o112o",
	"o1oo123o",
	"o12o223o",
	".o2o23o.",
	"..o33o..",
	"...oo...",
]
const HERO_COLORS := {
	"k":INK, "b":Color("#764630"), "g":Color("#bd7035"), "y":GOLD, "h":TEXT, "l":Color("#ffe0a3"),
	"s":Color("#efb186"), "w":Color("#c4785d"), "e":INK, "t":Color("#3d8490"), "a":Color("#2b506a"), "m":MINT
}
var _font := SystemFont.new()

func _box(x: int, y: int, w: int, h: int, tint: Color) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(x, y, w, h), tint)

func _text(value: String, x: int, baseline: int, width: int, size_px := 12, tint := TEXT, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	while size_px > 9 and _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x > width:
		size_px -= 1
	draw_string(_font, Vector2(x, baseline), value, align, width, size_px, tint)

func _sprite(rows: Array, px: int, py: int, scale_px: int, palette: Dictionary) -> void:
	for y in range(rows.size()):
		var line: String = rows[y]
		var x := 0
		while x < line.length():
			var c := line[x]
			var start := x
			x += 1
			while x < line.length() and line[x] == c:
				x += 1
			if c != ".":
				_box(px + start * scale_px, py + y * scale_px, (x - start) * scale_px, scale_px, palette[c])

func _gem_palette(color: Color) -> Dictionary:
	return {"o":INK, "1":color.lightened(0.5), "2":color, "3":color.darkened(0.33), "4":Color("#2a3044")}

signal returned
const SIZE := 24
const ORIGIN := Vector2i(42,39)
const ToolbeltView = preload("res://scripts/toolbelt_view.gd")
const FLOORS := ["붉은 암반", "푸른 심층", "수정 동굴"]
const ROCK := [Color("#855849"), Color("#526782"), Color("#675584")]
const ORE := {"C":Color("#fa9e60"), "I":Color("#a7cae3"), "Q":Color("#b999f7"), "P":MINT}
const MATERIALS := {"C":["copper", "구리"], "I":["iron", "철"], "Q":["quartz", "석영"], "P":["prism", "무지개 결정"]}
const ACTIONS := ["attack","guard","heal","flee","skill"]
const BUTTONS := ["1 공격", "2 방어", "3 회복", "4 후퇴", "5 기술"]
const DIRECTIONS := {KEY_W:Vector2i.UP, KEY_A:Vector2i.LEFT, KEY_S:Vector2i.DOWN, KEY_D:Vector2i.RIGHT,
	KEY_UP:Vector2i.UP, KEY_LEFT:Vector2i.LEFT, KEY_DOWN:Vector2i.DOWN, KEY_RIGHT:Vector2i.RIGHT}
var _farm
var _mine
var _held_key := 0
var _wait := 0.0
var _phase := 0.0
var _glint := 0
var _pointer := Vector2(-1, -1)
var _belt
var _belt_view
var _impacts: Array[Dictionary] = []
var _hero_flash := 0.0
var _enemy_flash := 0.0

func set_toolbelt(toolbelt, path: String = ToolbeltView.Belt.DEFAULT_PATH) -> void:
	_belt = toolbelt
	if _belt_view == null:
		_belt_view = ToolbeltView.new()
		add_child(_belt_view)
	_belt_view.setup(_belt, path)
	_sync_belt()

func _sync_belt() -> void:
	if _belt_view != null:
		_belt_view.visible = visible and _mine != null and not _mine.fighting
		if _belt_view.visible:
			_belt_view.refresh()
		else:
			_belt_view.close_editor()

func _editing() -> bool:
	return _belt_view != null and _belt_view.editor_open

func _impact(center: Vector2, tint: Color, label: String, delay := 0.0) -> void:
	# Offset the counterattack so it reads as a response to the player's hit.
	_impacts.append({"center":center, "color":tint, "label":label, "age":-delay})
	if _impacts.size() > 6:
		_impacts.pop_front()

func _cell_center() -> Vector2:
	return Vector2(ORIGIN + _mine.pos * SIZE) + Vector2.ONE * (SIZE / 2.0)

func _reset_fx() -> void:
	_impacts.clear()
	_hero_flash = 0.0
	_enemy_flash = 0.0

func _draw_impacts() -> void:
	for hit in _impacts:
		var t: float = hit.age
		if t < 0.0:
			continue
		var center: Vector2 = hit.center
		var shade: Color = hit.color
		var alpha := clampf((0.68 - t) / 0.26, 0.0, 1.0)
		shade.a = alpha
		if t < 0.09:
			var pulse := 11.0 * (1.0 - t / 0.09)
			draw_rect(Rect2(center - Vector2.ONE * pulse, Vector2.ONE * pulse * 2.0), Color(shade, 0.35))
		if t < 0.4:
			# Radial chips accelerate downwards, falling and fading individually.
			for i in range(10):
				var theta := (i + 0.35) * TAU / 10.0
				var speed := 38.0 + float(i % 3) * 17.0
				var offset := Vector2.from_angle(theta) * (3.0 + speed * t) + Vector2(0, -28 * t + 95 * t * t)
				var chip := (center + offset).round()
				var px := 3 if t < 0.17 else 2
				draw_rect(Rect2(chip,Vector2.ONE * px), Color(shade.lightened((i%3)*0.18),1.0 - t / 0.4))
		var baseline := maxi(48, roundi(center.y - 10.0 - 28.0 * t))
		var left := roundi(center.x) - 56
		_text(hit.label,left+1,baseline+1,112,13,Color(INK,alpha),HORIZONTAL_ALIGNMENT_CENTER)
		_text(hit.label,left,baseline,112,13,shade,HORIZONTAL_ALIGNMENT_CENTER)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true
	close_mine()

func open_mine(farm) -> bool:
	if visible:
		return false
	_farm = farm
	_mine = farm.mine
	_mine.begin(farm)
	if _mine.exited:
		_mine = null
		_farm = null
		return false
	_held_key = 0
	_phase = 0.0
	show()
	_sync_belt()
	set_process(true)
	queue_redraw()
	return true

func close_mine() -> void:
	hide()
	_reset_fx()
	_sync_belt()
	set_process(false)
	_held_key = 0
	_mine = null
	_farm = null

func force_exit() -> void:
	if visible and _mine != null:
		_leave()

func _leave() -> void:
	_mine.end()
	close_mine()
	returned.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var click: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			if _mine.fighting:
				for i in range(ACTIONS.size()):
					if _button_rect(i).has_point(click):
						_fight(ACTIONS[i])
						break
			elif _belt_view != null:
				_held_key = 0
				if not _belt_view.handle_click(click) and not _editing() and Rect2(12,39,420,216).has_point(click):
					_use_tool()
		return
	if not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	var key := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	if not event.pressed:
		if key == _held_key:
			_held_key = 0
		return
	if _mine.fighting:
		match key:
			KEY_1, KEY_KP_1: _fight("attack")
			KEY_2, KEY_KP_2: _fight("guard")
			KEY_3, KEY_KP_3: _fight("heal")
			KEY_4, KEY_KP_4, KEY_ESCAPE: _fight("flee")
			KEY_5, KEY_KP_5: _fight("skill")
	elif _belt_view != null and (_belt_view.handle_key(key) or _editing()):
		_held_key = 0
		queue_redraw()
	elif key == KEY_ESCAPE:
		_leave()
	elif key == KEY_H:
		_quick_food()
	elif key == KEY_E:
		_act()
	elif key == KEY_R and _belt != null:
		_use_tool()
	elif DIRECTIONS.has(key):
		_held_key = key
		_wait = 0.29
		_move(DIRECTIONS[key])

func _move(direction: Vector2i) -> void:
	var before: int = _mine.hp
	_mine.move(direction)
	if _mine.hp < before and not _mine.exited:
		_impact(_cell_center(),PINK,"체력 −%d" % (before - _mine.hp))
	_after_action()

func _quick_food() -> void:
	_held_key = 0
	var preferred := ["rice_ball", "carrot", "milk"]
	for food_id in _farm.food_catalog():
		if not preferred.has(food_id):
			preferred.append(food_id)
	for id in preferred:
		if _farm.item_count(id) <= 0:
			continue
		var food: Dictionary = _farm.food_catalog()[id]
		var v = _farm.vitals
		if (v.stamina < Vitals.MAX_STAMINA and int(food.stamina) > 0) or (v.health < Vitals.MAX_HEALTH and int(food.health) > 0) or (v.mana < Vitals.MAX_MANA and int(food.mana) > 0):
			_mine.message = _farm.eat_food(id)
			queue_redraw()
			return
	_mine.message = "회복할 필요가 없거나 보유한 음식이 없습니다."
	queue_redraw()

func _use_tool() -> void:
	_held_key = 0
	var tool: String = _belt.selected_tool()
	var cell: String = _mine.tile(_mine.pos)
	if tool == "hand" or (tool == "pickaxe" and cell in ["C", "I", "Q"]):
		_act()
		return
	_mine.message = "광맥 위에서 곡괭이를 사용하세요." if tool == "pickaxe" else "채굴은 곡괭이로, 그 외 작업은 빈손이나 E로 할 수 있어요."
	queue_redraw()

func _act() -> void:
	_held_key = 0
	var cell: String = _mine.tile(_mine.pos)
	var is_vein := cell in ["C","I","Q"]
	var before: int = _farm.item_count(MATERIALS[cell][0]) if is_vein else 0
	_mine.act(_farm)
	if is_vein:
		var count: int = _farm.item_count(MATERIALS[cell][0]) - before
		if count > 0:
			_impact(_cell_center(),ORE[cell],"%s +%d" % [MATERIALS[cell][1],count])
	elif _mine.fighting or cell in ["S","D"]:
		_reset_fx()
	_after_action()

func _fight(action: String) -> void:
	_held_key = 0
	var enemy_hp: int = _mine.enemy_hp
	var hp: int = _mine.hp
	var turn: int = _mine.turn
	var heal_amount := 0
	if action == "heal":
		var food: String = _mine.healing_food(_farm)
		if not food.is_empty():
			heal_amount = mini(Vitals.MAX_HEALTH - hp, int(_farm.food_catalog()[food].health))
	_mine.battle(_farm, action)
	if not _mine.fighting:
		_reset_fx()
		if action in ["attack","skill"] and not _mine.exited:
			_impact(_cell_center(),MINT,"무지개 결정 +1")
	elif _mine.turn != turn:
		var recovered := 0
		if action == "heal":
			recovered = heal_amount
			_impact(Vector2(113,134),MINT,"+%d" % recovered)
		elif action == "guard":
			_impact(Vector2(113,134),GOLD,"방어")
		elif enemy_hp > _mine.enemy_hp:
			_enemy_flash = 0.15
			_impact(Vector2(331,139),BLUE if action == "skill" else PINK,"−%d" % (enemy_hp - _mine.enemy_hp))
		var damage: int = hp + recovered - _mine.hp
		if damage > 0:
			_hero_flash = 0.31
			_impact(Vector2(133,166),PINK,"−%d" % damage,0.16)
	_after_action()

func _after_action() -> void:
	_sync_belt()
	if _mine.exited:
		_leave()
	else:
		queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held_key = 0

func _process(delta: float) -> void:
	if not visible:
		return
	if not _impacts.is_empty():
		for i in range(_impacts.size() - 1,-1,-1):
			_impacts[i].age += delta
			if _impacts[i].age >= 0.68:
				_impacts.remove_at(i)
		_enemy_flash = maxf(0.0, _enemy_flash - delta)
		_hero_flash = maxf(0.0, _hero_flash - delta)
		queue_redraw()
	_phase = fmod(_phase + delta, 30.0)
	var frame := floori(_phase * 6)
	if frame != _glint:
		_glint = frame
		queue_redraw()
	if _held_key != 0 and not _mine.fighting and not _editing():
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.13
			_move(DIRECTIONS[_held_key])

func _draw() -> void:
	if not visible or _mine == null:
		return
	_box(0,0,640,360, INK)
	_box(0,0,640,34, PANEL)
	_box(0,33,640,1, RULE)
	_sprite(GEM, 15,8,2,_gem_palette(ORE[["C","I","Q"][_mine.floor_index]]))
	_text("지하 %d층 · %s" % [_mine.floor_index + 1, FLOORS[_mine.floor_index]],40,14,185,12,TEXT)
	_text(_farm.time_text(),40,28,185,11,FAINT)
	_text("스태미나 %d / %d" % [_farm.vitals.stamina,Vitals.MAX_STAMINA],239,14,123,10,GOLD)
	_bar(239,20,122,8,_farm.vitals.stamina,Vitals.MAX_STAMINA,GOLD)
	_text("체력 %d / %d" % [_farm.vitals.health,Vitals.MAX_HEALTH],372,14,122,10,PINK)
	_bar(372,20,122,8,_farm.vitals.health,Vitals.MAX_HEALTH,PINK)
	_text("마나 %d / %d" % [_farm.vitals.mana,Vitals.MAX_MANA],505,14,122,10,BLUE)
	_bar(505,20,122,8,_farm.vitals.mana,Vitals.MAX_MANA,BLUE)
	if _mine.fighting:
		_arena()
	else:
		_dungeon()
	_sidebar()
	_draw_impacts()
	_box(12,302,616,49,PANEL)
	_box(12,302,3,49,GOLD)
	_text(_mine.message,24,321,596,12,TEXT)
	_text(_hint(),24,341,596,12,GOLD)

func _bar(x: int, y: int, w: int, h: int, current: int, maximum: int, tint: Color) -> void:
	_box(x,y,w,h,INK)
	var length := roundi((w - 2) * clampf(float(current) / maxf(maximum,1),0.0,1.0))
	_box(x+1,y+1,length,h-2,tint)
	_box(x+1,y+1,length,1,tint.lightened(0.28))

func _hint() -> String:
	if _mine.fighting:
		return "다음 행동 %s · 1~5 또는 클릭 · 기술 마나 8 · Esc 후퇴" % _mine.intent()
	var tile: String = _mine.tile(_mine.pos)
	if ORE.has(tile):
		return "E %s 채굴 · R 도구 사용 · H 음식 · Esc 귀환" % MATERIALS[tile][1]
	match tile:
		"S": return "E   농장 귀환" if _mine.floor_index == 0 else "E   위층으로 이동     ·     Esc   농장 귀환"
		"D": return "E   아래층으로 이동     ·     Esc   농장 귀환"
		"G": return "E   수호자에게 도전   ·   전투는 선택입니다. 이동해서 지나갈 수 있어요."
		"T": return "함정 발판 · 다시 밟으면 체력 4 감소 · 돌아가는 길이 있습니다."
	return "WASD   이동   ·   E   작업   ·   R / 지도 클릭   도구 사용   ·   Tab   전환   ·   B   편집"

func _sidebar() -> void:
	_box(442,42,186,252 if _mine.fighting else 213,PANEL)
	_box(442,42,186,2,RULE)
	_text("광물 · 탐험 Lv.%d" % _farm.progress.level("explore"),454,64,153,14,TEXT)
	var y := 85
	for symbol in MATERIALS:
		var item: Array = MATERIALS[symbol]
		_sprite(GEM,454,y-13,2,_gem_palette(ORE[symbol]))
		_text(item[1],478,y,63,12,ORE[symbol])
		_text(str(_farm.item_count(item[0])),539,y,76,12,TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 22
	_box(454,162,162,1,RULE)
	if _mine.fighting:
		_text("회복 물품",454,184,158,13,MINT)
		_text("우유  %d     당근  %d" % [_farm.item_count("milk"),_farm.item_count("carrot")],454,206,161,12,TEXT)
		_text("우유 +16 / 당근 +10",454,225,161,11,FAINT)
		_text("우유 > 당근 > 다른 음식",454,242,161,11,FAINT)
		_text("방어 시 피해 8 감소",454,265,161,11,GOLD)
		_text("기술: 마나 8 · 피해 +4",454,282,161,11,BLUE)
	else:
		_text("E   채굴 · 계단 · 전투",454,180,161,11,TEXT)
		_text("R 도구 사용 · H 음식",454,197,161,11,MINT)
		_text("1~0   선택   Tab   전환   B   편집",454,214,163,11,FAINT)
		_text("주황 발판: 함정 피해 4",454,231,161,11,PINK)
		_text("Esc   농장 귀환",454,248,161,11,GOLD)

func _dungeon() -> void:
	var stone: Color = ROCK[_mine.floor_index]
	var track := stone.darkened(0.54)
	var edge := stone.darkened(0.28)
	var deep := stone.darkened(0.66)
	# Leave a clear bottom strip for the two-row quick tool selector.
	_box(12,39,420,216,PANEL)
	for margin in [12,402]:
		for i in range(9):
			_box(margin+2,40+i*SIZE,26,22,stone.darkened(0.42))
			_box(margin+2,40+i*SIZE,26,2,edge)
			if i % 3 == 1:
				_sprite(GEM,margin+7,43+i*SIZE,2,_gem_palette(stone.lightened(0.12)))
	for row in range(9):
		for col in range(15):
			var p := Vector2i(col,row)
			var left := ORIGIN.x + col * SIZE
			var top := ORIGIN.y + row * SIZE
			var seed_value: int = (col * 61 + row * 37 + col * row * 7) % 71
			var tile: String = _mine.tile(p)
			if tile == "#":
				# Uneven stone caps, drop faces and faults knit into a continuous wall.
				var face := 5 + seed_value % 4
				var cap := stone.lightened(0.07) if seed_value % 2 else stone
				_box(left,top,SIZE,SIZE,INK)
				_box(left+1,top+2,23,20,edge)
				_box(left+1,top+1,23,22-face,cap)
				_box(left+2,top+1,20,2,stone.lightened(0.17))
				_box(left+4+seed_value%8,top+5,4+seed_value%6,2,stone.lightened(0.12))
				_box(left+seed_value%15+5,top+21-face,2,face+1,deep)
				_box(left+17,top+10,6,2,edge)
				_box(left+15,top+12,2,3,edge)
				Minhwa.tile(self,6,Rect2(left+1,top+1,22,22),stone.lightened(0.24),48.0)
				continue
			_box(left,top,SIZE,SIZE,track if seed_value % 3 else track.lightened(0.028))
			Minhwa.tile(self,6,Rect2(left,top,SIZE,SIZE),track.lightened(0.10),72.0)
			if _mine.tile(p + Vector2i.UP) == "#":
				_box(left,top,SIZE,4,deep)
			if _mine.tile(p + Vector2i.LEFT) == "#":
				_box(left,top,3,SIZE,deep)
			_box(left+seed_value%16+2,top+seed_value%15+6,4,2,edge)
			_box(left+seed_value%13+9,top+seed_value%19+4,2,1,edge)
			if _mine.pos == p:
				_box(left,top,24,24,Color("#9059342e"))
				draw_rect(Rect2(left+1,top+1,22,22),GOLD,false,2)
				if not Minhwa.sprite(self,"characters",0,Rect2(left+2,top+1,20,20)):
					_sprite(HERO,left+4,top+3,1,HERO_COLORS)
				_box(left+10,top+20,4,2,GOLD)
			elif ORE.has(tile):
				var key_color: Color = ORE[tile]
				_box(left+2,top+20,20,3,deep)
				_sprite(GEM,left,top,3,_gem_palette(key_color))
				if (_glint + seed_value) % 12 <= 2:
					_spark(left+20,top+6,TEXT)
			elif tile == "G":
				_box(left+2,top+20,20,3,deep)
				_sprite(FOE,left+4,top+5+((_glint>>2)%2),1,_gem_palette(PINK))
				_box(left+13,top+1,2,3,PINK)
				_box(left+13,top+5,2,1,PINK)
			elif tile == "T":
				_box(left+2,top+2,20,20,Color("#674638"))
				draw_rect(Rect2(left+2,top+2,20,20),GOLD,false,1)
				# Orange warning triangle with bright tip, no dependence on text.
				for n in range(7):
					_box(left+12-n,top+5+n,1+n*2,1,GOLD)
				_box(left+11,top+7,2,4,INK)
				_box(left+11,top+13,2,2,GOLD)
			elif tile in ["D","S"]:
				var tint := MINT if tile == "S" else GOLD
				_box(left+1,top+1,22,22,INK)
				for line in [3,19]:
					_box(left+line,top+2,2,20,Color("#9e7c53"))
				for i in range(3):
					var y := 8+i*2 if tile == "S" else 14-i*2
					_box(left+11-i*2,top+y,2+i*4,2,tint)
				_box(left+11,top+9,2,6,tint)

func _spark(x: int, y: int, tint: Color) -> void:
	_box(x-2,y,5,1,tint)
	_box(x,y-2,1,5,tint)

func _button_rect(i: int) -> Rect2:
	return Rect2(20 + 81 * i,251,76,34)

func _arena() -> void:
	var stone: Color = ROCK[_mine.floor_index]
	var accent: Color = ORE[["C","I","Q"][_mine.floor_index]]
	_box(12,42,420,252,PANEL)
	_box(12,42,420,2,accent)
	_text("탐험가",24,65,123,13,TEXT)
	_text("%d / 30" % _mine.hp,106,65,63,11,MINT,HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(24,74,145,7,_mine.hp,30,MINT)
	_text("%d 턴" % _mine.turn,174,74,96,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_text(_mine.enemy_name(),273,65,97,13,TEXT)
	_text("%d / %d" % [_mine.enemy_hp,_mine.enemy_max()],368,65,52,11,PINK,HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(273,74,147,7,_mine.enemy_hp,_mine.enemy_max(),PINK)
	# Layered cavern silhouettes, a mineral shelf and floating motes.
	_box(20,94,404,114,stone.darkened(0.69))
	Minhwa.tile(self,6,Rect2(20,94,404,114),stone.darkened(0.36),112.0)
	for i in range(18):
		var left := 20 + i * 22
		var height := 8+(i*13+i*i*3)%30
		_box(left,94,20,height,stone.darkened(0.48))
		_box(left+4,94,12,height+9,stone.darkened(0.48))
		_box(left+8,94,4,height+14,stone.darkened(0.48))
		_box(left,183-height%11,23,25+height%11,stone.darkened(0.38))
		_box(left,183-height%11,23,3,stone.darkened(0.21))
		if (i+_glint)%13 <= 2:
			_spark(left+9,108+(i*11)%64,accent.lightened(0.45))
	for i in [30,166,255,390]:
		_sprite(GEM,i,164,2,_gem_palette(stone.lightened(0.25)))
	_box(62,192,98,6,INK)
	_box(285,192,97,6,INK)
	var hurt := _hero_flash > 0.0 and _hero_flash <= 0.15
	var hero_palette := HERO_COLORS.duplicate()
	if hurt:
		for key in hero_palette:
			hero_palette[key] = hero_palette[key].lerp(PINK, _hero_flash * 4.0)
	var hero_x := 80 - (roundi(_hero_flash * 30) if hurt else 0)
	if not Minhwa.sprite(self,"characters",4,Rect2(hero_x,111,76,84),Color.WHITE.lerp(PINK,0.3) if hurt else Color.WHITE):
		_sprite(HERO,hero_x,130 + ((_glint>>2)%2),4,hero_palette)
	# Pickaxe in the explorer's right hand.
	for i in range(16):
		_box(131+i*2,177-i*2,5,4,Color("#c59556"))
	_box(151,140,18,6,Color("#8ca2ae"))
	_box(154,140,13,2,TEXT)
	_box(168,144,6,7,Color("#8ca2ae"))
	_box(172,149,4,6,Color("#8ca2ae"))
	_sprite(FOE,294 + roundi(40 * _enemy_flash),112 + ((_glint>>1)%3),5,_gem_palette(accent.lerp(TEXT, _enemy_flash * 5.0)))
	_text("공격력 %d%s" % [_mine.attack_power(_farm), " · 강화됨" if _mine.empowered else ""],24,231,175,12,GOLD if _mine.empowered else TEXT)
	_text("상대 예고    %s" % _mine.intent(),199,231,219,12,PINK,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(ACTIONS.size()):
		var box := _button_rect(i)
		var hover := box.has_point(_pointer)
		draw_rect(box,Color("#445969") if hover else Color("#2c3d4d"))
		draw_rect(box,GOLD if hover else RULE,false,1)
		_text(BUTTONS[i],int(box.position.x),273,76,12,BLUE if ACTIONS[i] == "skill" else (GOLD if hover else TEXT),HORIZONTAL_ALIGNMENT_CENTER)
