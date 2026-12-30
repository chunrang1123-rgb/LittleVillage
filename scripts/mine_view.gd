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
const SIZE := 28
const ORIGIN := Vector2i(12,42)
const FLOORS := ["붉은 암반", "푸른 심층", "수정 동굴"]
const ROCK := [Color("#855849"), Color("#526782"), Color("#675584")]
const ORE := {"C":Color("#fa9e60"), "I":Color("#a7cae3"), "Q":Color("#b999f7"), "P":MINT}
const MATERIALS := {"C":["copper", "구리"], "I":["iron", "철"], "Q":["quartz", "석영"], "P":["prism", "무지개 결정"]}
const ACTIONS := ["attack","guard","heal","flee"]
const BUTTONS := ["1  공격", "2  방어", "3  회복", "4  후퇴"]
const DIRECTIONS := {KEY_W:Vector2i.UP, KEY_A:Vector2i.LEFT, KEY_S:Vector2i.DOWN, KEY_D:Vector2i.RIGHT,
	KEY_UP:Vector2i.UP, KEY_LEFT:Vector2i.LEFT, KEY_DOWN:Vector2i.DOWN, KEY_RIGHT:Vector2i.RIGHT}
var _farm
var _mine
var _held_key := 0
var _wait := 0.0
var _phase := 0.0
var _glint := 0
var _pointer := Vector2(-1, -1)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true
	close_mine()

func open_mine(farm) -> void:
	if visible:
		return
	_farm = farm
	_mine = farm.mine
	_mine.begin(farm)
	_held_key = 0
	_phase = 0.0
	show()
	set_process(true)
	queue_redraw()

func close_mine() -> void:
	hide()
	set_process(false)
	_held_key = 0
	_mine = null
	_farm = null

func _leave() -> void:
	_mine.exited = true
	close_mine()
	returned.emit()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseMotion:
		_pointer = get_local_mouse_position()
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _mine.fighting:
			for i in range(4):
				if _button_rect(i).has_point(get_local_mouse_position()):
					_fight(ACTIONS[i])
					return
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
	elif key == KEY_ESCAPE:
		_leave()
	elif key == KEY_E:
		_held_key = 0
		_mine.act(_farm)
		_after_action()
	elif DIRECTIONS.has(key):
		_held_key = key
		_wait = 0.29
		_mine.move(DIRECTIONS[key])
		queue_redraw()

func _fight(action: String) -> void:
	_held_key = 0
	_mine.battle(_farm, action)
	_after_action()

func _after_action() -> void:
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
	_phase = fmod(_phase + delta, 30.0)
	var frame := floori(_phase * 6)
	if frame != _glint:
		_glint = frame
		queue_redraw()
	if _held_key != 0 and not _mine.fighting:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 0.13
			_mine.move(DIRECTIONS[_held_key])
			queue_redraw()

func _draw() -> void:
	if not visible or _mine == null:
		return
	_box(0,0,640,360, INK)
	_box(0,0,640,34, PANEL)
	_box(0,33,640,1, RULE)
	_sprite(GEM, 15,8,2,_gem_palette(ORE[["C","I","Q"][_mine.floor_index]]))
	_text("지하 %d층    %s" % [_mine.floor_index + 1, FLOORS[_mine.floor_index]],40,23,207,15,TEXT)
	_text("수호자와 대결 중" if _mine.fighting else "광맥은 다음 날 다시 생겨요",249,22,183,11,FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("체력  %d / 30" % _mine.hp,446,22,91,11,TEXT)
	_bar(534,13,92,8,_mine.hp,30,MINT if _mine.hp > 9 else PINK)
	if _mine.fighting:
		_arena()
	else:
		_dungeon()
	_sidebar()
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
		return "다음 행동   %s      ·      숫자 키 또는 클릭으로 선택      ·      Esc  후퇴" % _mine.intent()
	var tile: String = _mine.tile(_mine.pos)
	if ORE.has(tile):
		return "E   %s 채굴     ·     Esc   농장 귀환" % MATERIALS[tile][1]
	match tile:
		"S": return "E   농장 귀환" if _mine.floor_index == 0 else "E   위층으로 이동     ·     Esc   농장 귀환"
		"D": return "E   아래층으로 이동     ·     Esc   농장 귀환"
		"G": return "E   수호자에게 도전   ·   전투는 선택입니다. 이동해서 지나갈 수 있어요."
	return "방향키 / WASD   이동     ·     대상 위에서 E   작업     ·     Esc   농장 귀환"

func _sidebar() -> void:
	_box(442,42,186,252,PANEL)
	_box(442,42,186,2,RULE)
	_text("광물 보관함",454,64,153,14,TEXT)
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
		_text("우유부터 1개 사용",454,242,161,11,FAINT)
		_text("방어 시 피해 8 감소",454,265,161,11,GOLD)
		_text("다음 공격 강화",454,282,161,11,GOLD)
	else:
		_text("탐험 안내",454,184,158,13,MINT)
		_text("WASD / 방향키    이동",454,204,161,11,TEXT)
		_text("E   광물·사다리 위에서",454,222,161,11,TEXT)
		_text("Esc   농장으로 돌아가기",454,240,161,11,TEXT)
		_text("수호자 전투는 선택",454,264,161,11,PINK)
		_text("승리하면 무지개 결정 획득",454,281,161,11,FAINT)

func _dungeon() -> void:
	var stone: Color = ROCK[_mine.floor_index]
	var track := stone.darkened(0.54)
	var edge := stone.darkened(0.28)
	var deep := stone.darkened(0.66)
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
				_box(left+1,top+2,27,24,edge)
				_box(left+1,top+1,27,26-face,cap)
				_box(left+2,top+1,24,2,stone.lightened(0.17))
				_box(left+4+seed_value%8,top+5,4+seed_value%6,2,stone.lightened(0.12))
				_box(left+seed_value%15+5,top+25-face,2,face+1,deep)
				_box(left+21,top+10,6,2,edge)
				_box(left+19,top+12,2,3,edge)
				continue
			_box(left,top,SIZE,SIZE,track if seed_value % 3 else track.lightened(0.028))
			if _mine.tile(p + Vector2i.UP) == "#":
				_box(left,top,SIZE,4,deep)
			if _mine.tile(p + Vector2i.LEFT) == "#":
				_box(left,top,3,SIZE,deep)
			_box(left+seed_value%16+2,top+seed_value%18+6,4,2,edge)
			_box(left+seed_value%17+9,top+seed_value%21+4,2,1,edge)
			if _mine.pos == p:
				_box(left,top,28,28,Color("#9059342e"))
				draw_rect(Rect2(left+1,top+1,26,26),GOLD,false,2)
				_sprite(HERO,left+6,top+5,1,HERO_COLORS)
				_box(left+12,top+22,4,2,GOLD)
			elif ORE.has(tile):
				var key_color: Color = ORE[tile]
				_box(left+4,top+21,20,3,deep)
				_sprite(GEM,left+2,top+1,3,_gem_palette(key_color))
				if (_glint + seed_value) % 12 <= 2:
					_spark(left+20,top+6,TEXT)
			elif tile == "G":
				_box(left+4,top+21,20,3,deep)
				_sprite(FOE,left+6,top+6+((_glint>>2)%2),1,_gem_palette(PINK))
				_box(left+13,top+1,2,3,PINK)
				_box(left+13,top+5,2,1,PINK)
			elif tile in ["D","S"]:
				var tint := MINT if tile == "S" else GOLD
				_box(left+3,top+3,22,22,INK)
				for line in [5,21]:
					_box(left+line,top+4,2,20,Color("#9e7c53"))
				for i in range(3):
					var y := 10+i*2 if tile == "S" else 16-i*2
					_box(left+13-i*2,top+y,2+i*4,2,tint)
				_box(left+13,top+11,2,6,tint)

func _spark(x: int, y: int, tint: Color) -> void:
	_box(x-2,y,5,1,tint)
	_box(x,y-2,1,5,tint)

func _button_rect(i: int) -> Rect2:
	return Rect2(20 + 102 * i,251,97,34)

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
	_sprite(HERO,80,130 + ((_glint>>2)%2),4,HERO_COLORS)
	# Pickaxe in the explorer's right hand.
	for i in range(16):
		_box(131+i*2,177-i*2,5,4,Color("#c59556"))
	_box(151,140,18,6,Color("#8ca2ae"))
	_box(154,140,13,2,TEXT)
	_box(168,144,6,7,Color("#8ca2ae"))
	_box(172,149,4,6,Color("#8ca2ae"))
	_sprite(FOE,294,112 + ((_glint>>1)%3),5,_gem_palette(accent))
	_text("공격력 13  ·  강화됨" if _mine.empowered else "공격력 7",24,231,175,12,GOLD if _mine.empowered else TEXT)
	_text("상대 예고    %s" % _mine.intent(),199,231,219,12,PINK,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(4):
		var box := _button_rect(i)
		var hover := box.has_point(_pointer)
		draw_rect(box,Color("#445969") if hover else Color("#2c3d4d"))
		draw_rect(box,GOLD if hover else RULE,false,1)
		_text(BUTTONS[i],int(box.position.x),273,97,13,GOLD if hover else TEXT,HORIZONTAL_ALIGNMENT_CENTER)
