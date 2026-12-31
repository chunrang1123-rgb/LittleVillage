extends Control
## Building-based livestock management; presentation only. GameState owns all
## construction, purchases, feeding, production and reward transactions.
signal closed
signal changed(message: String)

const GameState = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const FarmBook = preload("res://scripts/farm_book.gd")
const FRAME := Rect2(18, 12, 604, 336)
const INK := Color("#372f28")
const MUTED := Color("#645b47")
const JADE := Color("#35684f")
const DARK := Color("#28483e")
const IVORY := Color("#fff5dd")
const PAPER := Color("#efe2c6")
const EDGE := Color("#c9b78e")
const GOLD := Color("#976429")
const ROWS := 4
const ANIMAL_ART := {7:0,12:1,13:2,14:3,15:4,16:5,17:6,18:7,32:8,33:9}
const HOUSE_DESCRIPTION := {
	"coop":"토종닭·오리·오골계·꿩이 함께 머무는 가금사",
	"cow":"젖소 여러 마리를 돌보는 외양간",
	"grazing":"양·흑염소·알파카가 함께 지내는 축사",
	"rabbit":"앙고라토끼를 기르는 작은 토끼사",
	"pig":"흑돼지를 돌보는 돈사",
}

var farm
var house_id := ""
var _heading: Label
var _subtitle: Label
var _resources: Label
var _occupancy: Label
var _capacity_note: Label
var _notice: Label
var _build: Button
var _close_button: Button
var _rows: Array[Dictionary] = []
var _targets: Array = []
var _font := SystemFont.new()
var _skins: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true
	var t := Theme.new()
	t.default_font = _font
	t.default_font_size = 12
	theme = t
	_heading = _label(Rect2(40,20,424,27), 19, IVORY)
	_subtitle = _label(Rect2(41,46,428,17), 11, Color("#e9d9b3"))
	_close_button = _button(Rect2(501,26,101,28), "닫기 · Esc", _close)
	_resources = _label(Rect2(36,68,566,19), 12, MUTED)
	_occupancy = _label(Rect2(36,90,218,23), 15, INK)
	_capacity_note = _label(Rect2(36,111,374,17), 10, MUTED)
	_build = _button(Rect2(446,95,156,29), "축사 건설", _build_or_upgrade)
	for i in range(ROWS):
		var y := 136.0 + i*42.0
		var row := {
			"name": _label(Rect2(79,y+2,98,18),12,INK),
			"product": _label(Rect2(79,y+20,98,16),10,MUTED),
			"states": _label(Rect2(183,y+2,150,18),12,INK),
			"timer": _label(Rect2(183,y+20,150,16),10,MUTED),
			"buy": _button(Rect2(336,y+7,100,27),"입식",_action.bind(i,"buy")),
			"feed": _button(Rect2(441,y+7,76,27),"먹이",_action.bind(i,"feed")),
			"collect": _button(Rect2(522,y+7,76,27),"수확",_action.bind(i,"collect")),
		}
		_rows.append(row)
	_notice = _label(Rect2(36,308,565,18),12,GOLD)
	_label(Rect2(36,328,566,14),10,MUTED).text = "Tab/방향키로 선택 · Enter 실행 · 축사 관리 중 시간은 멈춥니다."
	hide()

func _label(bounds: Rect2, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func _style(bg: Color, border: Color, radius: int = 5, width: int = 1) -> StyleBoxFlat:
	var key := "%s/%s/%d/%d" % [bg.to_html(),border.to_html(),radius,width]
	if not _skins.has(key):
		var style := StyleBoxFlat.new()
		style.bg_color = bg
		style.border_color = border
		style.set_border_width_all(width)
		style.set_corner_radius_all(radius)
		style.content_margin_top = 2.0
		style.content_margin_bottom = 2.0
		style.content_margin_left = 3.0
		style.content_margin_right = 3.0
		_skins[key] = style
	return _skins[key] as StyleBoxFlat

func _button(bounds: Rect2, caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.position = bounds.position
	b.size = bounds.size
	b.text = caption
	b.clip_text = true
	b.add_theme_font_size_override("font_size",11)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		b.add_theme_color_override(state,IVORY)
	b.add_theme_color_override("font_disabled_color",Color("#7b705a"))
	b.add_theme_stylebox_override("normal",_style(JADE,Color("#31563e")))
	b.add_theme_stylebox_override("hover",_style(Color("#548369"),DARK))
	b.add_theme_stylebox_override("pressed",_style(DARK,DARK))
	b.add_theme_stylebox_override("disabled",_style(Color("#e3d6b9"),EDGE))
	b.add_theme_stylebox_override("focus",_style(Color(0,0,0,0),Color("#b76b37"),5,2))
	b.pressed.connect(callback)
	add_child(b)
	return b

func open_house(state, id: String) -> void:
	if state == null or not state.Housing.SPECS.has(id): return
	farm = state
	house_id = id
	_targets = state.Housing.SPECS[id].targets.duplicate()
	_notice.text = "동물을 등록하려면 사육 가능한 빈자리가 있어야 합니다."
	show()
	_refresh(false)
	_initial_focus()

func close_view() -> void:
	_close()

func _close() -> void:
	if not visible: return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused): focused.release_focus()
	hide()
	closed.emit()

func _initial_focus() -> void:
	# In an occupied house, focus the first useful feeding/collection action;
	# a purchase or building expansion is never implicitly confirmed by entry.
	if farm != null and not farm.housing_built(house_id) and not _build.disabled:
		_build.grab_focus()
		return
	for row in _rows:
		for action in ["collect","feed"]:
			var b: Button = row[action]
			if b.visible and not b.disabled:
				b.grab_focus()
				return
	_close_button.grab_focus()

func _counts(target: int) -> Dictionary:
	var c := {"hungry":0,"processing":0,"ready":0,"timer":0.0}
	for member in farm.animal_members(target):
		match int(member.state):
			GameState.CowState.HUNGRY: c.hungry += 1
			GameState.CowState.PROCESSING:
				c.processing += 1
				if c.timer == 0.0 or float(member.timer) < c.timer: c.timer = float(member.timer)
			GameState.CowState.READY: c.ready += 1
	return c

func _animal_spec(target: int) -> Dictionary:
	return {"product":"milk","feed":1,"seconds":GameState.COW_SECONDS} if target == 7 else GameState.LIVESTOCK[target]

func _refresh(keep_focus := true) -> void:
	if farm == null: return
	var spec: Dictionary = farm.Housing.SPECS[house_id]
	var built: bool = farm.housing_built(house_id)
	var capacity: int = farm.housing_capacity(house_id)
	var count: int = farm.housing_count(house_id)
	var level: int = farm.housing_level(house_id)
	var wood: int = farm.item_count("wood")
	var feed: int = farm.item_count("feed")
	_heading.text = "%s 관리" % str(spec.label)
	_subtitle.text = str(HOUSE_DESCRIPTION.get(house_id,"함께 돌보는 축사"))
	_resources.text = "보유  %d원   ·   목재 %d개   ·   사료 %d개   ·   기력 %d" % [farm.coins,wood,feed,farm.vitals.stamina]
	_occupancy.text = "Lv.%d   %d / %d마리" % [level,count,capacity] if built else "건설 예정지"
	_capacity_note.text = ("여유 %d마리 · 수용 공간 공유 · 사료는 한 마리당 기준" % (capacity-count)) if built else ("건설하면 %d마리를 함께 기를 수 있어요." % int(spec.capacity))
	if not built:
		_build.text = "건설 · 목재 %d개" % int(spec.wood)
		_build.disabled = wood < int(spec.wood)
	elif level < 2:
		_build.text = "확장 · 목재 %d개" % int(spec.upgrade_wood)
		_build.disabled = wood < int(spec.upgrade_wood)
	else:
		_build.text = "최대 확장 완료"
		_build.disabled = true
	_build.tooltip_text = "건설 또는 확장 비용은 임업으로 얻은 목재로 지불합니다."
	for i in range(ROWS):
		var row: Dictionary = _rows[i]
		var show_row := i < _targets.size()
		for node in row.values(): node.visible = show_row
		if not show_row: continue
		var target: int = int(_targets[i])
		var animal: Dictionary = _animal_spec(target)
		var n: int = farm.animal_count(target)
		var c := _counts(target)
		var name: String = str(FarmBook.ANIMALS.get(target,"가축"))
		var product: String = str(FarmBook.ITEMS.get(animal.product,animal.product))
		var price: int = farm.housing_price(target)
		var feed_need: int = int(animal.feed)*int(c.hungry)
		row.name.text = "%s %d마리" % [name,n]
		row.product.text = "%s · 사료%d" % [product,int(animal.feed)]
		row.product.tooltip_text = "%s 생산 · 한 마리당 사료 %d개 사용" % [product,int(animal.feed)]
		row.states.text = ("배고픔 %d · 생산 %d · 완료 %d" % [c.hungry,c.processing,c.ready]) if n > 0 else "아직 입식하지 않았어요"
		row.timer.text = ("다음 생산 %d초 후" % ceili(GameState.production_real_seconds(c.timer))) if c.processing > 0 else ("생산품 수집 가능" if c.ready > 0 else ("먹이를 주면 생산 시작" if n > 0 else "빈자리에서 사육 가능"))
		row.buy.text = "입식 %d원" % price
		row.buy.disabled = not built or count >= capacity or farm.coins < price
		row.buy.tooltip_text = "%s 한 마리를 입식합니다. 가격 %d원." % [name,price]
		row.feed.text = "먹이 %d개" % feed_need if c.hungry > 0 else "먹이"
		row.feed.disabled = not built or c.hungry == 0 or feed < feed_need
		row.feed.tooltip_text = "%s %d마리에게 필요한 사료 %d개를 한꺼번에 줍니다." % [name,c.hungry,feed_need]
		row.collect.text = "수확 %d" % c.ready if c.ready > 0 else "수확"
		row.collect.disabled = not built or c.ready == 0
		row.collect.tooltip_text = "%s 생산이 완료된 %d마리의 생산품과 분뇨를 수집합니다." % [name,c.ready]
	queue_redraw()
	if keep_focus:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == null or (focused is Button and (focused.disabled or not focused.visible)):
			_initial_focus()

func _show_result(result: String) -> void:
	_notice.text = result
	_notice.tooltip_text = result
	_refresh()
	changed.emit(result)

func _build_or_upgrade() -> void:
	if not visible or farm == null or _build.disabled: return
	var result: String = farm.housing_upgrade(house_id) if farm.housing_built(house_id) else farm.housing_build(house_id)
	_show_result(result)

func _action(i: int, action: String) -> void:
	if not visible or farm == null or i < 0 or i >= _targets.size(): return
	var button: Button = _rows[i].get(action)
	if button == null or button.disabled: return
	var target: int = int(_targets[i])
	var result: String
	match action:
		"buy": result = farm.housing_buy(target)
		"feed": result = farm.housing_feed(target)
		"collect": result = farm.housing_collect(target)
		_: return
	_show_result(result)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if key == KEY_ESCAPE:
			_close()
			get_viewport().set_input_as_handled()

func _unhandled_input(_event: InputEvent) -> void:
	# GUI navigation has already had its chance. Suppress unused keys/clicks.
	if visible: get_viewport().set_input_as_handled()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color(0.04,0.085,0.06,0.74))
	draw_style_box(_style(PAPER,Color("#a08861"),8,2),FRAME)
	draw_style_box(_style(DARK,DARK,5),Rect2(20,14,600,50))
	draw_rect(Rect2(31,24,4,30),Color("#b76b40"))
	draw_line(Vector2(36,87),Vector2(602,87),EDGE,1.0)
	draw_line(Vector2(36,130),Vector2(602,130),EDGE,1.0)
	draw_line(Vector2(36,306),Vector2(602,306),EDGE,1.0)
	if farm == null: return
	var capacity: int = farm.housing_capacity(house_id)
	var count: int = farm.housing_count(house_id)
	if capacity > 0:
		var segment := 170.0/float(capacity)
		for i in range(capacity):
			draw_style_box(_style(JADE if i<count else Color("#ded0ad"),EDGE,2),Rect2(257+i*segment,97,segment-2,10))
	for i in range(_targets.size()):
		var y := 136.0+i*42.0
		draw_style_box(_style(Color("#f8ecd1"),EDGE,4),Rect2(34,y,570,39))
		var target: int = int(_targets[i])
		var tint := Color.WHITE if farm.animal_count(target) > 0 else Color(0.7,0.72,0.65,0.75)
		Art.sprite(self,"animals",ANIMAL_ART[target],Rect2(40,y+1,34,35),tint)
		draw_line(Vector2(177,y+6),Vector2(177,y+32),EDGE,1.0)
	# Use unused row space for a single relevant explanation, not placeholder cards.
	if _targets.size() < 4:
		var y := 142.0+_targets.size()*42.0
		var message := "생산 완료 후 수확하면 분뇨도 함께 얻어요."
		draw_string(_font,Vector2(39,y+14),message,HORIZONTAL_ALIGNMENT_LEFT,550,11,MUTED)
		if _targets.size() < 3:
			draw_string(_font,Vector2(39,y+31),"분뇨는 퇴비로 만들어 농업에, 목재는 축사 확장에 사용합니다.",HORIZONTAL_ALIGNMENT_LEFT,550,11,MUTED)
