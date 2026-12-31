extends Control
## Original ink-painted mine and optional turn-based encounter. Logical movement stays grid-based.
const INK := Color("#172423")
const PANEL := Color("#263b38")
const RULE := Color("#64786a")
const TEXT := Color("#f9efda")
const FAINT := Color("#afc1ce")
const MINT := Color("#88ebcf")
const GOLD := Color("#f7c16b")
const PINK := Color("#ff9583")
const BLUE := Color("#9db8ef")
const Minhwa = preload("res://scripts/minhwa_art.gd")
const RuralActor = preload("res://scripts/rural_actor.gd")
const Arms = preload("res://scripts/combat_arms.gd")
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

func _ore(symbol: String,box: Rect2) -> void:
	if not Minhwa.sprite(self,"mine_props",int(ORE_INDEX[symbol]),box):
		_sprite(GEM,roundi(box.position.x),roundi(box.position.y),maxi(1,floori(box.size.x/8.0)),_gem_palette(ORE[symbol]))

func _gem_palette(color: Color) -> Dictionary:
	return {"o":INK, "1":color.lightened(0.5), "2":color, "3":color.darkened(0.33), "4":Color("#2a3044")}

signal returned
const SIZE := 24
const ORIGIN := Vector2i(18,39)
const WINDOW := Vector2i(17,9)
var _away:=false
var _pulse:=0.0
var _bolt:=false
var _seal_open:=false
var _swing_skill:=false
var _finish:=0.0
var _core_won:=false
const FINISH_TIME:=0.84
const ENDING:=["나뭇가지 사이로 햇살 한 줌이 스며듭니다.","맑은 물이 다시 솔내마을 쪽으로 흘러갑니다.","바위틈의 방울이 맑게 울리고 불씨가 잦아듭니다."]
const SEAL_YES:=Rect2(131,233,191,38)
const SEAL_NO:=Rect2(335,233,174,38)
var _hit_at:=Vector2.ZERO
const ToolbeltView = preload("res://scripts/toolbelt_view.gd")
const FLOORS := ["붉은 암반", "푸른 심층", "수정 동굴"]
const ROCK := [Color("#855849"), Color("#526782"), Color("#675584")]
const ORE := {"C":Color("#fa9e60"), "I":Color("#a7cae3"), "Q":Color("#b999f7"), "P":MINT}
const ORE_INDEX := {"C":0,"I":1,"Q":2,"P":3}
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
var _hero_visual := Vector2.ZERO
var _hero_face := Vector2.DOWN
var _visual_floor := -1
var _hero_walking := false
var _swing := 0.0
var _enemy_flash := 0.0
var _heavy_fx := 0.0
var _cut_wave := false
const AURA := [Color("#d8aaff"),Color("#85ecfb"),Color("#ffb365")]

func set_toolbelt(toolbelt, path: String = ToolbeltView.Belt.DEFAULT_PATH) -> void:
	_belt = toolbelt
	if _belt_view == null:
		_belt_view = ToolbeltView.new()
		add_child(_belt_view)
	_belt_view.setup(_belt, path)
	_sync_belt()

func _sync_belt() -> void:
	if _belt_view != null:
		_belt_view.visible = visible and _mine != null and not _mine.fighting and not _seal_open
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

func _camera()->Vector2:
	var actor:=_hero_visual
	if _visual_floor!=_mine.floor_index or actor.distance_to(_cell_center())>SIZE*1.9: actor=_cell_center()
	return (actor-Vector2(ORIGIN)-Vector2(WINDOW*SIZE)*0.5).round().clamp(Vector2.ZERO,Vector2((Vector2i(Mine.WIDTH,Mine.HEIGHT)-WINDOW)*SIZE))

func _reset_fx() -> void:
	_finish=0.0
	_heavy_fx=0.0
	_cut_wave=false
	_pulse=0.0
	_impacts.clear()
	_hero_flash = 0.0
	_swing = 0.0
	_enemy_flash = 0.0

func _draw_impacts() -> void:
	for hit in _impacts:
		var t: float = hit.age
		if t < 0.0:
			continue
		var center: Vector2 = hit.center
		if not _mine.fighting:
			center-=_camera()
			if not Rect2(16,39,414,216).has_point(center): continue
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
		var left := clampi(roundi(center.x) - 56,18,313)
		_text(hit.label,left+1,baseline+1,112,13,Color(INK,alpha),HORIZONTAL_ALIGNMENT_CENTER)
		_text(hit.label,left,baseline,112,13,shade,HORIZONTAL_ALIGNMENT_CENTER)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	_hero_visual = _cell_center()
	_hero_face = Vector2.DOWN
	_visual_floor = _mine.floor_index
	show()
	_sync_belt()
	set_process(true)
	queue_redraw()
	return true

func close_mine() -> void:
	_seal_open=false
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
			if _finish>0: _reset_fx()
			var click: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
			if _seal_open:
				if SEAL_YES.has_point(click): _seal_choice(true)
				elif SEAL_NO.has_point(click): _seal_choice(false)
			elif _mine.fighting:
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
	if _finish>0: _reset_fx()
	if _seal_open:
		if key in [KEY_E,KEY_ENTER,KEY_KP_ENTER]: _seal_choice(true)
		elif key==KEY_ESCAPE: _seal_choice(false)
	elif key==KEY_K and not _editing():
		_held_key=0
		if _mine.cooldown<=0 and _swing<=0:
			_mine.message=_farm.cycle_weapon()
			queue_redraw()
	elif _mine.fighting:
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
	elif key in [KEY_SPACE,KEY_Q]:
		_strike(key==KEY_Q)
	elif key == KEY_R and _belt != null:
		_use_tool()
	elif DIRECTIONS.has(key):
		_held_key = key
		_wait = 0.29
		_move(DIRECTIONS[key])

func _strike(skill:bool)->void:
	var hit:Dictionary=_mine.strike(_farm,skill)
	if not hit.is_empty():
		_bolt=skill
		_pulse=0.31
		_hit_at=Vector2(ORIGIN+hit.pos*SIZE)+Vector2.ONE*12
		if hit.pos!=_mine.pos: _hero_face=Vector2(hit.pos-_mine.pos).normalized()
		_impact(_hit_at,BLUE if skill else GOLD,"−%d"%hit.damage)
		if hit.killed:
			_impact(_hit_at,MINT,MATERIALS[hit.drop][1]+" +1",0.20)
	queue_redraw()

func _move(direction: Vector2i) -> void:
	var before: int = _mine.hp
	var prior: Vector2i = _mine.pos
	_mine.move(direction)
	if _mine.pos != prior: _hero_face = Vector2(direction)
	if _mine.hp < before and not _mine.exited:
		_impact(_cell_center(),PINK,"체력 −%d" % (before - _mine.hp))
	_after_action()

func _quick_food() -> void:
	_held_key = 0
	var preferred := ["rice_ball", "carrot", "milk"]
	for food_id in _farm.food_catalog():
		# A tea made from a rare herb is reserved for manual use.
		if food_id!="cook_ginseng_tea" and not preferred.has(food_id):
			preferred.append(food_id)
	for id in preferred:
		if _farm.item_count(id) <= 0:
			continue
		var food: Dictionary = _farm.food_catalog()[id]
		var v = _farm.vitals
		if (v.stamina < v.max_stamina and int(food.stamina) > 0) or (v.health < v.max_health and int(food.health) > 0) or (v.mana < v.max_mana and int(food.mana) > 0):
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

# A sealed altar is safe to cross. All player paths (E, empty hand and
# mouse) stop here before requesting the actual encounter from Expedition.
func _seal_choice(accept:bool)->void:
	if not _seal_open: return
	_seal_open=false
	if accept and _mine.tile(_mine.pos)=="G":
		_mine.act(_farm)
		_reset_fx()
	else:
		_mine.message="돌에 얹었던 손을 거두었어요. 다음에 다시 살펴보세요."
	_after_action()

func _act() -> void:
	_held_key = 0
	var cell: String = _mine.tile(_mine.pos)
	if cell=="G":
		_seal_open=true
		_reset_fx()
		_after_action()
		return
	var is_vein := cell in ["C","I","Q"]
	var before: int = _farm.item_count(MATERIALS[cell][0]) if is_vein else 0
	_mine.act(_farm)
	if is_vein:
		var count: int = _farm.item_count(MATERIALS[cell][0]) - before
		if count > 0:
			_impact(_cell_center(),ORE[cell],"%s +%d" % [MATERIALS[cell][1],count])
	elif cell in ["S","D"]:
		_reset_fx()
	_after_action()

func _fight(action: String) -> void:
	_held_key = 0
	var enemy_hp: int = _mine.enemy_hp
	var hp: int = _mine.hp
	var turn: int = _mine.turn
	var heavy: bool = _mine.heavy_attack()
	var heal_amount := 0
	var prior_prism: int = _farm.item_count("prism")
	var core:String=Mine.CORE_IDS[_mine.floor_index]
	var prior_core:int=_farm.item_count(core)
	if action == "heal":
		var food: String = _mine.healing_food(_farm)
		if not food.is_empty():
			heal_amount = mini(_farm.vitals.max_health - hp, int(_farm.food_catalog()[food].health))
	_mine.battle(_farm, action)
	if not _mine.fighting:
		_reset_fx()
		if _farm.item_count("prism") > prior_prism and not _mine.exited:
			# Resolve rewards first, then let the last attack land. A new
			# command can interrupt this flourish without replaying the reward.
			_swing=0.4
			_swing_skill=action=="skill"
			_finish=FINISH_TIME
			_core_won=_farm.item_count(core)>prior_core
			_enemy_flash=0.25
			_impact(_cell_center(),MINT,"무지개 결정 +%d" % (_farm.item_count("prism")-prior_prism),FINISH_TIME)
	elif _mine.turn != turn:
		_heavy_fx = 0.54 if heavy else 0.0
		_cut_wave = heavy and action == "skill" and _mine.floor_index == 1
		var recovered := 0
		if action == "heal":
			recovered = heal_amount
			_impact(Vector2(113,134),MINT,"+%d" % recovered)
		elif action == "guard":
			_impact(Vector2(113,134),GOLD,"방어")
		elif enemy_hp > _mine.enemy_hp:
			_enemy_flash = 0.15
			_swing = 0.40
			_swing_skill = action=="skill"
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
		_away=true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_away=false

func _process(delta: float) -> void:
	if not visible or _away or _editing():
		return
	if _seal_open:
		_phase=fmod(_phase+delta,30.0)
		queue_redraw()
		return
	_finish=maxf(0.0,_finish-delta)
	_pulse=maxf(0.0,_pulse-delta)
	var before:int=_mine.hp
	_mine.advance_field(delta)
	if _mine.exited:
		_leave()
		return
	if before>_mine.hp:
		_hero_flash=0.24
		_impact(_cell_center(),PINK,"체력 −%d"%(before-_mine.hp))
	if not _impacts.is_empty():
		for i in range(_impacts.size() - 1,-1,-1):
			_impacts[i].age += delta
			if _impacts[i].age >= 0.68:
				_impacts.remove_at(i)
	_enemy_flash = maxf(0.0, _enemy_flash - delta)
	_hero_flash = maxf(0.0, _hero_flash - delta)
	_heavy_fx = maxf(0.0, _heavy_fx - delta)
	_swing = maxf(0.0,_swing-delta)
	if not _mine.fighting:
		var goal := _cell_center()
		if _visual_floor != _mine.floor_index: _reset_fx()
		if _visual_floor != _mine.floor_index or _hero_visual.distance_to(goal)>float(SIZE)*1.9:
			_hero_visual = goal
			_visual_floor = _mine.floor_index
		_hero_walking = _hero_visual.distance_to(goal)>0.3
		_hero_visual = _hero_visual.move_toward(goal,maxf(0.0,delta)*190.0)
		if _hero_walking: queue_redraw()
		queue_redraw()
	_phase = fmod(_phase + delta, 30.0)
	var frame := floori(_phase * 6)
	if frame != _glint or _mine.fighting:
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
	if not _mine.fighting:
		_dungeon()
		# Overscan lets the camera glide in sub-tile steps while keeping
		# the toolbelt, header and map independent from the world transform.
		_box(0,0,640,39,INK)
		_box(0,39,18,216,INK)
		_box(426,39,214,216,INK)
		_box(0,255,640,105,INK)
	_box(0,0,640,34, PANEL)
	_box(0,33,640,1, RULE)
	_ore(["C","I","Q"][_mine.floor_index],Rect2(13,5,23,23))
	_text("지하 %d층 · %s" % [_mine.floor_index + 1, FLOORS[_mine.floor_index]],40,14,185,12,TEXT)
	_text(_farm.time_text(),40,28,185,11,FAINT)
	_text("기력 %d / %d" % [_farm.vitals.stamina,_farm.vitals.max_stamina],239,14,123,10,GOLD)
	_bar(239,20,122,8,_farm.vitals.stamina,_farm.vitals.max_stamina,GOLD)
	_text("체력 %d / %d" % [_farm.vitals.health,_farm.vitals.max_health],372,14,122,10,PINK)
	_bar(372,20,122,8,_farm.vitals.health,_farm.vitals.max_health,PINK)
	_text("마나 %d / %d" % [_farm.vitals.mana,_farm.vitals.max_mana],505,14,122,10,BLUE)
	_bar(505,20,122,8,_farm.vitals.mana,_farm.vitals.max_mana,BLUE)
	if _mine.fighting or _finish>0:
		_arena()
	_sidebar()
	_draw_impacts()
	_box(12,302,616,49,PANEL)
	_box(12,302,3,49,GOLD)
	_text(_mine.message,24,321,596,12,TEXT)
	_text(_hint(),24,341,596,12,GOLD)
	if _seal_open: _seal_panel()

func _bar(x: int, y: int, w: int, h: int, current: int, maximum: int, tint: Color) -> void:
	_box(x,y,w,h,INK)
	var length := roundi((w - 2) * clampf(float(current) / maxf(maximum,1),0.0,1.0))
	_box(x+1,y+1,length,h-2,tint)
	_box(x+1,y+1,length,1,tint.lightened(0.28))

func _hint() -> String:
	if _mine.fighting:
		return "%s    ·    1~5 또는 클릭    ·    Esc 후퇴" % _mine.advice(_farm)
	var tile: String = _mine.tile(_mine.pos)
	if _mine.field_zone(_mine.pos):
		return "Space %s  ·  Q %s (마나 8)  ·  K 무기 교체  ·  이동 회피  ·  E 작업  ·  Esc 귀환"%[Arms.STRIKES[_farm.weapon],Arms.SKILLS[_farm.weapon]]
	if ORE.has(tile):
		return "E %s 채굴 · R 도구 사용 · H 음식 · Esc 귀환" % MATERIALS[tile][1]
	match tile:
		"S": return "E   농장 귀환" if _mine.floor_index == 0 else "E   위층으로 이동     ·     Esc   농장 귀환"
		"D": return "E   아래층으로 이동     ·     Esc   농장 귀환"
		"G": return "E 봉인석 살피기  ·  %s 설화  ·  전투는 선택이에요. 걸어서 지나갈 수 있어요." % _mine.enemy_name()
		"T": return "함정 발판 · 다시 밟으면 체력 4 감소 · 돌아가는 길이 있습니다."
	return "WASD   이동   ·   E   작업   ·   R / 지도 클릭   도구 사용   ·   Tab   전환   ·   B   편집"

func _sidebar() -> void:
	_box(442,42,186,252 if _mine.fighting else 213,PANEL)
	_box(442,42,186,2,RULE)
	if not _mine.fighting:
		_map_panel()
		return
	var index:int=_mine.floor_index
	_text("설화 보스  ·  제%d장" % (index+1),454,63,162,12,AURA[index])
	_text(Mine.HEAVY[index],454,85,162,15,TEXT)
	for j in 3:
		_text(Mine.NOTES[index][j],454,108+j*19,162,12,FAINT)
	_box(454,162,162,1,RULE)
	if _mine.fighting:
		_text("회복 물품",454,184,158,13,MINT)
		_text("우유  %d     당근  %d" % [_farm.item_count("milk"),_farm.item_count("carrot")],454,206,161,12,TEXT)
		_text("우유 +16 / 당근 +10",454,225,161,11,FAINT)
		_text("우유 > 당근 > 다른 음식",454,242,161,11,FAINT)
		_text("방어 시 피해 8 감소",454,265,161,11,GOLD)
		_text("%s  마나 8 · 피해 +4"%Arms.SKILLS[_farm.weapon],454,282,161,11,BLUE)

func _map_panel()->void:
	const MAP:=Vector2i(457,69)
	_text("갱도 지도",453,60,79,13,GOLD)
	_text("탐험 Lv.%d"%_farm.progress.level("explore"),525,60,91,11,FAINT,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(MAP.x-1,MAP.y-1,Mine.WIDTH*5+2,Mine.HEIGHT*5+2,INK)
	for y in Mine.HEIGHT:
		for x in Mine.WIDTH:
			var point:=Vector2i(x,y)
			var tile:String=_mine.tile(point)
			if tile=="#": continue
			var pixel:=MAP+point*5
			var tint:Color=ORE.get(tile,Color("#465955"))
			if tile=="G": tint=AURA[_mine.floor_index]
			if tile=="S" or tile=="D": tint=MINT
			if tile=="T": tint=GOLD
			_box(pixel.x,pixel.y,5,5,tint)
	for m in _mine.mobs:
		if m.hp>0:
			var pixel:Vector2i=MAP+m.pos*5
			_box(pixel.x,pixel.y,5,5,Color("#ff776c"))
	draw_rect(Rect2(Vector2(MAP)+_camera()*5.0/SIZE,Vector2(WINDOW*5)),Color(TEXT,0.52),false,1)
	var here:Vector2i=MAP+_mine.pos*5
	_box(here.x-1,here.y-1,7,7,INK)
	_box(here.x,here.y,5,5,TEXT if _glint%6<3 else GOLD)
	_text("● 나",453,168,37,10,TEXT)
	_text("● 계단",496,168,49,10,MINT)
	_text("● 적",550,168,35,10,PINK)
	_text("● 덫",583,168,35,10,GOLD)
	for i in 4:
		var sym:String=["C","I","Q","P"][i]
		var x:=452+i%2*84
		var y:=174+floori(i/2.0)*21
		_ore(sym,Rect2(x,y,20,18))
		_text(str(_farm.item_count(MATERIALS[sym][0])),x+22,y+14,55,12,ORE[sym])
	_box(454,219,162,1,RULE)
	if _mine.field_zone(_mine.pos):
		_text("%s  ·  K 무기 교체"%Arms.NAMES[_farm.weapon],454,235,161,11,TEXT)
		_box(454,242,161,5,INK)
		_box(454,242,roundi(161*(1.0-_mine.cooldown/_mine.strike_delay)),5,MINT if _mine.cooldown<=0 else GOLD)
	else:
		_text("%s  ·  K 교체  ·  동남쪽 실시간 전투"%Arms.NAMES[_farm.weapon],453,234,165,10,GOLD)
		_text("H 음식   B 편집   Esc 귀환",453,248,165,10,MINT)

func _dungeon() -> void:
	var stone: Color = ROCK[_mine.floor_index]
	var track := stone.darkened(0.54)
	var edge := stone.darkened(0.28)
	var deep := stone.darkened(0.66)
	var origin:=_camera()
	var first:=Vector2i((origin/SIZE).floor())
	draw_set_transform(-origin)
	for row in range(first.y,mini(Mine.HEIGHT,first.y+WINDOW.y+1)):
		for col in range(first.x,mini(Mine.WIDTH,first.x+WINDOW.x+1)):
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
			if (p.x in [10,19] and p.y>=9) or (p.y==3 and p.x>=14 and p.x<=19):
				_track(left,top,p.y==3)
			if _mine.pos == p:
				_box(left,top,24,24,Color("#90593426"))
				draw_rect(Rect2(left+1,top+1,22,22),Color(GOLD,0.85),false,1)
			if ORE.has(tile):
				var key_color: Color = ORE[tile]
				_box(left+2,top+20,20,3,deep)
				_ore(tile,Rect2(left+1,top+1,22,22))
				if (_glint + seed_value) % 12 <= 2:
					_spark(left+20,top+6,TEXT)
			elif tile in ["L","A","R"]:
				if tile!="R":
					var warm:Color=GOLD if tile=="L" else ORE[["C","I","Q"][_mine.floor_index]]
					for radius in [32,23,15]:
						draw_circle(Vector2(left+12,top+12),radius,Color(warm,0.08+0.02*sin(_phase*5)))
				Minhwa.sprite(self,"mine_props",{"L":11,"A":15,"R":14}[tile],Rect2(left+2,top,21,23))
			elif tile == "G":
				_box(left+2,top+20,20,3,deep)
				_seal_mark(Vector2(left+12,top+12),10.0)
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
				if not Minhwa.sprite(self,"mine_props",12 if tile=="S" else 13,Rect2(left+2,top+1,20,22)):
					for line in [3,19]:
						_box(left+line,top+2,2,20,Color("#9e7c53"))
				for i in range(3):
					var y := 8+i*2 if tile == "S" else 14-i*2
					_box(left+11-i*2,top+y,2+i*4,2,tint)
				_box(left+11,top+9,2,6,tint)

	for m in _mine.mobs:
		if m.hp>0: _roamer(m)
	# Keep selected grid cell authoritative, interpolate only the painted sprite on short steps.
	var pos := _hero_visual
	if pos.distance_to(_cell_center())>float(SIZE)*1.9 or _visual_floor!=_mine.floor_index: pos=_cell_center()
	var feet := pos+Vector2(0,10)
	draw_circle(feet,6,Color(INK,0.40))
	var frame := RuralActor.sprite_frame(_hero_face,_hero_walking,_phase*17)
	if not Minhwa.sprite(self,"characters",frame,Rect2(feet-Vector2(13,25),Vector2(26,25)),PINK if _hero_flash>0.05 else Color.WHITE,true,_hero_face.x==0 and frame%4==2):
		_sprite(HERO,roundi(feet.x)-8,roundi(feet.y)-17,1,HERO_COLORS)

	if _pulse>0:
		Arms.draw_attack(self,_farm.weapon,pos,_hit_at,1.0-_pulse/0.31,_bolt,0.7)
	elif _mine.field_zone(_mine.pos):
		Arms.draw_idle(self,_farm.weapon,pos,_hero_face,0.7)
	draw_set_transform(Vector2.ZERO)

func _track(x:int,y:int,across:bool)->void:
	for k in [4,16]:
		if across: _box(x+k,y+2,4,20,Color("#624634"))
		else: _box(x+2,y+k,20,4,Color("#624634"))
	for k in [6,16]:
		if across: _box(x,y+k,24,2,Color("#887b6d"))
		else: _box(x+k,y,2,24,Color("#887b6d"))

func _roamer(m:Dictionary)->void:
	var at:=Vector2(m.pos).lerp(Vector2(m.prev),m.travel/0.26)
	var p:Vector2=Vector2(ORIGIN)+(at*SIZE).round()
	var hot:bool=m.charge>0
	if hot:
		var aimed:=Vector2(ORIGIN+m.aim*SIZE)
		var danger:=Color("#ff533f")
		draw_rect(Rect2(aimed,Vector2.ONE*SIZE),Color(danger,0.28+0.19*sin(_phase*20)))
		draw_rect(Rect2(aimed,Vector2.ONE*SIZE),danger,false,2)
		draw_arc(aimed+Vector2(12,12),14,-PI/2,TAU*(1.0-m.charge/Mine.WARNING_TIME)-PI/2,20,TEXT,2)
		_box(int(p.x)+11,int(p.y)-9,3,6,GOLD)
		_box(int(p.x)+11,int(p.y)-2,3,2,GOLD)
	draw_circle(p+Vector2(12,18),8,Color(INK,0.55))
	var hop:=roundi(1.5*sin(_phase*5+m.index)+4*sin(m.travel/0.26*PI))
	var tint:=PINK if m.flash>0 else Color.WHITE
	if not Minhwa.sprite(self,"mine_props",(8 if hot else 4)+_mine.floor_index,Rect2(p+Vector2(-1,-2-hop),Vector2(26,25)),tint,true,m.pos.x<_mine.pos.x):
		_sprite(FOE,roundi(p.x)+4,roundi(p.y)+4-hop,1,_gem_palette(PINK))
	_box(roundi(p.x)+1,roundi(p.y)+20,22,4,INK)
	_box(roundi(p.x)+2,roundi(p.y)+21,roundi(20.0*m.hp/m.max),2,PINK)

func _spark(x: int, y: int, tint: Color) -> void:
	_box(x-2,y,5,1,tint)
	_box(x,y-2,1,5,tint)

func _button_rect(i: int) -> Rect2:
	return Rect2(20 + 81 * i,251,76,34)

func _arena() -> void:
	var stone: Color = ROCK[_mine.floor_index]
	var accent: Color = ORE[["C","I","Q"][_mine.floor_index]]
	_box(12,42,420,252 if _finish<=0 else 212,PANEL)
	_box(12,42,420,2,accent)
	_text("%s  ·  K 교체"%Arms.NAMES[_farm.weapon],24,65,80,12,TEXT)
	_text("%d / %d" % [_mine.hp,_mine.health_cap()],106,65,63,11,MINT,HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(24,74,145,7,_mine.hp,_mine.health_cap(),MINT)
	_text("봉인 해제" if _finish>0 else "%d 턴" % _mine.turn,174,74,96,14,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
	_text(_mine.enemy_name(),273,65,97,13,TEXT)
	_text("%d / %d" % [_mine.enemy_hp,_mine.enemy_max()],368,65,52,11,PINK,HORIZONTAL_ALIGNMENT_RIGHT)
	_bar(273,74,147,7,_mine.enemy_hp,_mine.enemy_max(),PINK)
	# Original hand-painted cavern backdrop with floor-specific color treatment.
	var bg := Rect2(20,90,404,124)
	var tint: Color = [Color("#e4c4a1"),Color("#b2d7dd"),Color("#d1c5ed")][_mine.floor_index]
	if not Minhwa.backdrop(self,"cavern",bg,tint,0.83):
		_box(20,90,404,124,stone.darkened(0.69))
		Minhwa.tile(self,6,bg,stone.darkened(0.22),112.0)
	draw_rect(bg,Color(INK,0.07))
	for i in range(12):
		var sparkle := Vector2(28+posmod(i*67,386),98+posmod(i*19,95))
		var opacity := 0.3+0.3*sin(_phase*2.1+i)
		draw_circle(sparkle,1.2,Color(accent,opacity))
	# Natural contact shadows, action lunge and hurt reactions. Hit rectangles
	# remain exactly the same as the previous battle interface.
	for at in [Vector2(112,200),Vector2(332,200)]:
		for k in range(3):
			var oval := PackedVector2Array()
			for j in range(24):
				var angle := float(j)*TAU/24.0
				oval.append(at+Vector2(cos(angle)*(43-k*7),sin(angle)*(7-k*1.7)))
			draw_colored_polygon(oval,Color(INK,0.18+k*0.1))
	var hurt := _hero_flash > 0.0 and _hero_flash <= 0.15
	var motion:=clampf(1.0-_swing/0.40,0,1)
	var hit_lunge:float=sin(motion*PI)*[17.0,26.0,-5.0,13.0][_farm.weapon]
	var hero_box := Rect2(68+hit_lunge-(6 if hurt else 0),103,88,95)
	var hero_tint := Color.WHITE.lerp(PINK,0.4) if hurt else Color.WHITE
	if not Minhwa.sprite(self,"characters",4 if _swing<=0.0 else 5,hero_box,hero_tint):
		_sprite(HERO,80,130,4,HERO_COLORS)
	var lunge:=sin(_heavy_fx/0.54*PI)*22.0 if _mine.floor_index==2 else 0.0
	var foe_box := Rect2(259+roundi(_enemy_flash*55)-lunge,96+sin(_phase*2.3)*1.2,147,105)
	if _mine.stumbled: foe_box=Rect2(252,116,147,85)
	if _mine.heavy_attack(): _warning()
	var foe_tint := Color.WHITE.lerp(PINK,0.5) if _enemy_flash>0 else Color.WHITE
	if _finish>0: foe_tint.a=smoothstep(0.08,0.64,_finish)
	if not Minhwa.sprite(self,"legends",_mine.floor_index,foe_box,foe_tint):
		_sprite(FOE,294 + roundi(40 * _enemy_flash),112 + ((_glint>>1)%3),5,_gem_palette(accent.lerp(TEXT, _enemy_flash * 5.0)))

	var hand:=hero_box.get_center()+Vector2(20,10)
	if _swing>0:
		Arms.draw_attack(self,_farm.weapon,hand,foe_box.get_center(),motion,_swing_skill,1.5)
	else:
		Arms.draw_idle(self,_farm.weapon,hand,Vector2.RIGHT,1.5)
	if _finish>0:
		var rise:=1.0-_finish/FINISH_TIME
		for j in 21:
			var point:=Vector2(331+sin(j*3.0+rise)*48,200-90*rise-j%5*4)
			draw_circle(point,1.4,Color(AURA[_mine.floor_index],sin(PI*rise)))
		if _core_won:
			Minhwa.sprite(self,"wildfoods",11+_mine.floor_index,Rect2(306,143-rise*20,52,52),Color(1,1,1,smoothstep(0.28,0.65,rise)))
		_text(ENDING[_mine.floor_index],23,238,399,13,GOLD,HORIZONTAL_ALIGNMENT_CENTER)
		return
	if _heavy_fx>0: _blow()
	if _mine.heavy_attack():
		_box(167,218,257,24,Color("#5a383a"))
		_box(167,218,3,24,PINK)
	_text("공격력 %d%s" % [_mine.attack_power(_farm), " · 강화됨" if _mine.empowered else ""],24,234,140,12,GOLD if _mine.empowered else TEXT)
	_text("상대 예고    %s" % _mine.intent(),176,234,241,12,PINK if _mine.heavy_attack() else MINT if _mine.stumbled else TEXT,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in range(ACTIONS.size()):
		var box := _button_rect(i)
		var hover := box.has_point(_pointer)
		var disabled: bool = ACTIONS[i]=="skill" and _farm.vitals.mana<8
		var action_color := [Color("#f0b47d"),MINT,Color("#a5d2a0"),FAINT,BLUE][i] as Color
		draw_rect(box.grow(1),Color(INK,0.72))
		draw_rect(box,Color("#486359") if hover and not disabled else Color("#304b43"))
		draw_rect(Rect2(box.position,Vector2(box.size.x,2)),Color(action_color,0.4 if disabled else 0.95))
		draw_rect(box,GOLD if hover and not disabled else RULE,false,1)
		_text(BUTTONS[i],int(box.position.x),273,76,12,Color(FAINT,0.7) if disabled else action_color,HORIZONTAL_ALIGNMENT_CENTER)

# Turn intent persists until input. The short counter animation is purely
# visual and follows the attack that was just resolved, not the next intent.
func _warning()->void:
	var tint:Color=AURA[_mine.floor_index]
	for j in 3:
		var u:=fposmod(_phase*0.8+j/3.0,1.0)
		var shade:=Color(tint,0.65*(1.0-u))
		match _mine.floor_index:
			0:
				draw_circle(Vector2(332,150),38+u*19,Color("#241131",0.28),false,4)
				draw_arc(Vector2(332,150),37+u*19,_phase+j*2,_phase+j*2+1.6,24,shade,2)
			1:
				var center:=Vector2(332,190)
				for k in range(16):
					var a:=k*PI/8.0
					var point:=center+Vector2((47+23*u)*cos(a),(5+8*u)*sin(a))
					draw_circle(point,1.8,shade)
			2:
				var q:=Vector2(260+j*10,117+u*7)
				draw_line(q,q+Vector2(-18,31),shade,3)

func _blow()->void:
	var u:=clampf((0.54-_heavy_fx)/0.48,0.0,1.0)
	var shade:=Color(AURA[_mine.floor_index],sin(u*PI))
	match _mine.floor_index:
		0:
			for j in 5:
				var at:=Vector2(278-160*u,149)+Vector2.from_angle(u*5+j*TAU/5.0)*20
				draw_circle(at,14,Color("#2b173a",shade.a*0.68))
				draw_arc(at,13,j+u*3,j+u*3+2.3,10,shade,2)
		1:
			for j in 3:
				var x:=284-u*(72 if _cut_wave else 166)+j*9
				var off:=24.0*u if _cut_wave else 0.0
				for direction in [-1,1]:
					var center:=Vector2(x,153+direction*off)
					draw_arc(center,23+j*3,PI,PI+direction*1.5,14,shade,3)
			if _cut_wave: draw_line(Vector2(194,179),Vector2(230,113),Color(TEXT,shade.a),3)
		2:
			for j in 3:
				var from:=Vector2(160+j*13,109+j*4)
				var to:=from+Vector2(-79,76)
				var a:=from.lerp(to,maxf(0.0,2*u-1.0))
				var b:=from.lerp(to,minf(1.0,2*u))
				draw_line(a,b,shade,5)
				draw_line(a,b,Color(TEXT,shade.a),1.5)

# Same glyph at the map marker and the event prompt. The actual creature
# appears for the first time only after the player opens its seal.
func _seal_mark(center:Vector2,radius:float)->void:
	var hue:Color=AURA[_mine.floor_index]
	var pulse:=sin(_phase*3.2)*0.5+0.5
	var line:=maxf(1,radius/20)
	draw_circle(center,radius*1.36,Color(hue,0.13+pulse*0.08))
	draw_circle(center,radius,INK)
	draw_circle(center,radius,hue,false,line)
	draw_circle(center,radius*0.79,Color(hue,0.45),false,line*0.6)
	for i in 4:
		var turn:=PI*0.5*i
		draw_arc(center,radius*1.14,turn+_phase*0.44,turn+_phase*0.44+0.82,9,Color(hue,pulse*0.44+0.45),line)
	var points:=PackedVector2Array()
	for k in 5: points.append(center+Vector2.from_angle(TAU*k/4)*radius*0.61)
	draw_polyline(points,hue,line)
	for k in range(_mine.floor_index+1):
		var at:=center+Vector2((k-_mine.floor_index*0.5)*0.23*radius,0)
		draw_line(at-Vector2(0,radius*0.16),at+Vector2(0,radius*0.16),TEXT,line)

func _seal_panel()->void:
	var i:int=_mine.floor_index
	var hue:Color=AURA[i]
	_box(0,0,640,360,Color("#091618cc"))
	_box(78,54,490,248,Color("#090e1299"))
	_box(74,49,492,246,INK)
	draw_rect(Rect2(75,50,490,244),Color(hue,0.75),false,1)
	draw_rect(Rect2(79,54,482,236),Color(hue,0.26),false,1)
	_seal_mark(Vector2(144,119),34)
	_text("설화 보스    ·    지하 %d층    /    %s"%[i+1,_mine.enemy_name()],207,88,320,13,hue)
	_text(Mine.SEAL[i],207,120,321,21,TEXT)
	if _mine.core_available(_farm):
		Minhwa.sprite(self,"wildfoods",11+i,Rect2(471,86,54,54))
		_text("무지개 결정 1개  ·  계절 첫 승리 보상  %s"%Mine.CORE_NAMES[i],207,149,335,12,GOLD)
	else:
		_text("무지개 결정 1개  ·  이번 계절 특별 보상 수령 완료",207,149,335,12,FAINT)
	_box(105,163,430,1,RULE)
	for n in 2:
		_text(Mine.OMENS[i][n],99,187+n*21,442,13,TEXT,HORIZONTAL_ALIGNMENT_CENTER)
	for accept in [true,false]:
		var r:Rect2=SEAL_YES if accept else SEAL_NO
		var hovered:=r.has_point(_pointer)
		var shade:Color=hue if accept else FAINT
		draw_rect(r,Color(shade,0.34 if hovered else 0.17))
		draw_rect(r,shade,false,2 if hovered else 1)
		_text("E   봉인 풀기 · 턴제 전투" if accept else "Esc   물러서기",int(r.position.x),257,int(r.size.x),14,TEXT,HORIZONTAL_ALIGNMENT_CENTER)
