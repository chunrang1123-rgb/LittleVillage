extends Control
## The farm owns construction and rest. This panel previews the house and confirms spending.
signal closed
signal sleep_requested
signal changed(note: String)

const Art = preload("res://scripts/minhwa_art.gd")
const RestTimer = preload("res://scripts/rest_timer.gd")
const FRAME := Rect2(19, 13, 602, 334)
const REST_PANEL := Rect2(36, 226, 184, 68)
const MATERIALS_PANEL := Rect2(228, 226, 376, 68)
const INK := Color("#3e3429")
const MUTED := Color("#685b48")
const JADE := Color("#35634f")
const DEEP_JADE := Color("#274840")
const PALE_JADE := Color("#e6eddb")
const IVORY := Color("#fff6e2")
const PAPER := Color("#efe2c7")
const EDGE := Color("#cab691")
const BRONZE := Color("#946735")
const RUST := Color("#8c452f")
const Wings=preload("res://scripts/home_wings.gd")
const Villa=preload("res://scripts/villa.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const Rooms=preload("res://scripts/home_rooms.gd")
const HOME_NAMES:=Wings.NAMES
const EXTRAS:=["2층과 부엌","온돌 찜질","가족 차회"]
var _rooms:=Rooms.new()
var _facade:Texture2D
var _facade_style:=Vector3i.ZERO
var _finish_label:Label
var _titles: Array[Label]=[]
var _details: Array[Label]=[]
var _base:=0
var _visit_button:Button
var _furnish_button:Button
const DESCRIPTIONS := ["TV와 조리대", "아랫방과 아침상", "지하 저장고"]
const ART_SIZES := [Vector2(114, 65), Vector2(142, 77), Vector2(164, 84)]
const MATERIAL_KEYS := ["wood", "coins", "iron"]
const MATERIAL_NAMES := ["목재", "돈", "철"]
const MATERIAL_UNITS := ["개", "원", "개"]

var _farm: RefCounted
var _pending_level := 0
var _stage_status: Array[Label] = []
var _material_names: Array[Label] = []
var _material_amounts: Array[Label] = []
var _material_boxes: Array[Rect2] = []
var _close_button: Button
var _upgrade_button: Button
var _confirm_button: Button
var _cancel_button: Button
var _rest: Label
var _materials_title: Label
var _materials_legend: Label
var _maxed: Label
var _notice: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var body_font := SystemFont.new()
	body_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo"])
	var title_font := SystemFont.new()
	title_font.font_names = PackedStringArray(["Noto Serif CJK KR", "Batang", "AppleMyungjo", "Malgun Gothic"])
	title_font.font_weight = 700
	theme = Theme.new()
	theme.default_font = body_font
	theme.default_font_size = 12
	_label(Rect2(45, 21, 180, 31), "우리 집", 23, IVORY).add_theme_font_override("font", title_font)
	_finish_label=_label(Rect2(128,23,99,27),"",12,IVORY)
	_close_button = _button(Rect2(514, 23, 90, 27), "닫기 · Esc", close_view)
	for i in 3:
		var card := _card_bounds(i)
		_stage_status.append(_label(Rect2(card.position + Vector2(8, 6), Vector2(77, 18)), "", 10, JADE, HORIZONTAL_ALIGNMENT_CENTER))
		var name_label := _label(Rect2(card.position + Vector2(0, 104), Vector2(card.size.x, 22)), HOME_NAMES[i], 16, INK, HORIZONTAL_ALIGNMENT_CENTER)
		name_label.add_theme_font_override("font", title_font)
		_titles.append(name_label)
		_details.append(_label(Rect2(card.position + Vector2(0, 125), Vector2(card.size.x, 17)), DESCRIPTIONS[i], 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	_label(Rect2(47, 230, 168, 18), "집 앞에서 10분 휴식 · C", 11, MUTED)
	_rest = _label(Rect2(47, 248, 169, 22), "", 14, DEEP_JADE)
	_label(Rect2(47, 272, 168, 16), "체력 +2 · 마나 +3", 11, MUTED)
	_materials_title = _label(Rect2(240, 229, 155, 18), "증축 재료", 12, INK)
	_materials_legend = _label(Rect2(506, 229, 86, 18), "보유 / 필요", 10, MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	for label in MATERIAL_NAMES:
		_material_names.append(_label(Rect2(0, 251, 60, 16), label, 11, MUTED))
		_material_amounts.append(_label(Rect2(0, 265, 60, 18), "", 12, INK))
	_maxed = _label(Rect2(240, 239, 344, 32), "집을 모두 늘렸어요.", 15, JADE)
	_notice = _label(Rect2(36, 306, 351, 26), "", 12, INK)
	# The original click lands on Cancel when confirmation appears.
	_upgrade_button = _button(Rect2(490, 306, 114, 28), "증축하기", _offer_upgrade)
	_confirm_button = _button(Rect2(392, 306, 92, 28), "증축 확인", _confirm_upgrade)
	_cancel_button = _button(Rect2(490, 306, 114, 28), "취소", _cancel_confirmation, true)
	_visit_button=_button(Rect2(363,23,143,27),"집 안에 들어가기 · R",_visit)
	_furnish_button=_button(Rect2(234,23,121,27),"집 꾸미기 · I",_decorate)
	add_child(_rooms)
	_rooms.returned.connect(_room_return)
	_rooms.stepped_out.connect(close_view)
	_rooms.bedtime.connect(_retire)
	hide()

func walk_in(state:RefCounted)->void:
	open_home(state)
	var focused:=get_viewport().gui_get_focus_owner()
	if focused and is_ancestor_of(focused):focused.release_focus()
	_rooms.visit(state,true)

func _retire()->void:
	close_view()
	sleep_requested.emit()

func _room_return()->void:
	_notice.text = ""
	_refresh()
	_initial_focus()

func _decorate()->void:
	if _farm==null or not _farm.frontier or _pending_level!=0:return
	_visit()
	_rooms.handle(KEY_I)

func _visit()->void:
	if _farm==null or _pending_level!=0:return
	var focused:=get_viewport().gui_get_focus_owner()
	if focused and is_ancestor_of(focused):focused.release_focus()
	_rooms.visit(_farm)

func _tier()->int:return Wings.level(_farm)
func _quote()->Dictionary:
	var current:Dictionary=_farm.home_offer()
	if not _farm.frontier or _farm.home_level<3:return current
	var extra:Dictionary=_farm.improvements.row(_farm,"house")
	current.maxed=extra.maxed
	current.to_label=extra.name
	current.can_upgrade=not extra.maxed and extra.reason==""
	current.coins=extra.price
	current.wood=extra.needs.get("wood",0)
	current.iron=extra.needs.get("iron",0)
	current.reason=extra.reason
	return current

func open_home(state: RefCounted) -> void:
	if state == null: return
	_rooms.leave()
	_farm = state
	_pending_level = 0
	_notice.text = ""
	show()
	_refresh()
	_initial_focus()

func close_view() -> void:
	if not visible: return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()
	_pending_level = 0
	_rooms.leave()
	_farm = null
	hide()
	closed.emit()

func _offer_upgrade() -> void:
	if not is_visible_in_tree() or _farm == null or _pending_level != 0: return
	var offer: Dictionary = _quote()
	if not offer.can_upgrade:
		_refresh()
		_initial_focus()
		return
	_pending_level = _tier()
	_refresh()
	_cancel_button.grab_focus()

func _cancel_confirmation() -> void:
	if _pending_level == 0: return
	_pending_level = 0
	_notice.text = ""
	_refresh()
	_initial_focus()

func _confirm_upgrade() -> void:
	if not is_visible_in_tree() or _farm == null or _pending_level == 0: return
	var previous_level := _pending_level
	_pending_level = 0
	if _tier() != previous_level:
		_notice.text = "집의 모습이 바뀌었어요. 다시 살펴봐 주세요."
		_refresh()
		_initial_focus()
		return
	var note:String=_farm.upgrade_home() if previous_level<3 else _farm.improvements.buy(_farm,"house")
	if _tier() > previous_level:
		if previous_level<3:
			var current: Dictionary = _farm.home_offer()
			note = "%s 완공 · 10분 휴식 시 기력 +%d" % [current.from_label, RestTimer.home_stamina(current.rest_bonus)+(_farm.interior.comfort() if _farm.frontier else 0)]
		else:
			note="%s 완공  ·  R로 새 방을 둘러보세요."%HOME_NAMES[_tier()-1]
	_notice.text = note
	_refresh()
	_close_button.grab_focus()
	if _tier() > previous_level:
		changed.emit(note)

func _initial_focus() -> void:
	if _upgrade_button.visible and not _upgrade_button.disabled:
		_upgrade_button.grab_focus()
	else:
		_close_button.grab_focus()

func _refresh() -> void:
	var offer: Dictionary = _quote()
	var level: int = _tier()
	_finish_label.text=_farm.interior.FINISH[_farm.interior.finish] if _farm.frontier else ""
	_base=clampi(level-2,0,3) if _farm.frontier else 0
	_visit_button.visible=_farm.frontier and _pending_level==0
	_furnish_button.visible=_visit_button.visible
	for i in range(_stage_status.size()):
		var idx:=i+_base
		_titles[i].text=HOME_NAMES[idx]
		_details[i].text=DESCRIPTIONS[idx] if idx<3 else EXTRAS[idx-3]+["  ·  3년 차","  ·  5년 차","  ·  10년 차"][idx-3]
		var status := _stage_status[i]
		status.visible = idx + 1 == level or idx == level
		status.text = "지금 사는 집" if idx + 1 == level else "다음 모습"
		status.add_theme_color_override("font_color", DEEP_JADE if idx + 1 == level else BRONZE)
	var extra:int=_farm.interior.comfort() if _farm.frontier else 0
	_rest.text = "기력 +%d" % (RestTimer.home_stamina(offer.rest_bonus)+extra)
	if not offer.maxed and level<3:
		_rest.text += "  →  +%d" % (RestTimer.home_stamina(offer.next_rest_bonus)+extra)
	_refresh_materials(offer)
	var confirming := _pending_level != 0
	_upgrade_button.visible = not offer.maxed and not confirming
	_upgrade_button.disabled = not offer.can_upgrade
	_confirm_button.visible = confirming
	_cancel_button.visible = confirming
	if confirming:
		_notice.text = "%s 증축을 시작할까요? 위의 재료를 사용해요." % str(offer.to_label)
	elif _notice.text.is_empty() and not offer.maxed and not offer.can_upgrade:
		_notice.text = offer.get("reason","모자란 재료가 있어요.")
	queue_redraw()

func _refresh_materials(offer: Dictionary) -> void:
	_materials_title.visible = not offer.maxed
	_materials_legend.visible = not offer.maxed
	_maxed.visible = offer.maxed
	_material_boxes.clear()
	var stock := [int(_farm.item_count("wood")), int(_farm.coins), int(_farm.item_count("iron"))]
	var slots := 0
	for key in MATERIAL_KEYS:
		if int(offer[key]) > 0: slots += 1
	var x := 240.0
	for i in range(MATERIAL_KEYS.size()):
		var need := int(offer[MATERIAL_KEYS[i]])
		var shown: bool = not offer.maxed and need > 0
		_material_names[i].visible = shown
		_material_amounts[i].visible = shown
		if not shown: continue
		var width := 352.0 / maxf(1.0, slots)
		if slots==3:width=164.0 if i==1 else 94.0
		_material_boxes.append(Rect2(x, 248, width - 6, 38))
		_material_names[i].position.x = x + 8.0
		_material_amounts[i].position.x = x + 8.0
		_material_amounts[i].size.x = width - 20.0
		_material_amounts[i].text = "%d / %d%s" % [stock[i], need, MATERIAL_UNITS[i]]
		_material_amounts[i].add_theme_color_override("font_color", JADE if stock[i] >= need else RUST)
		x+=width

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey: return
	get_viewport().set_input_as_handled()
	if not event.pressed:
		if _rooms.visible:_rooms.release(event.physical_keycode if event.physical_keycode else event.keycode)
		return
	if event.echo and not (_rooms.visible and _rooms.editor.visible and _rooms.editor.moving>=0 and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP]):return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if _rooms.visible:
		_rooms.handle(key)
		return
	match key:
		KEY_I:
			if _furnish_button.visible:_decorate()
		KEY_R:
			if _visit_button.visible:_visit()
		KEY_ESCAPE:
			if _pending_level != 0:
				_cancel_confirmation()
			else:
				close_view()
		KEY_TAB, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT:
			var direction := -1 if key in [KEY_LEFT, KEY_UP] or (key == KEY_TAB and event.shift_pressed) else 1
			_move_focus(direction)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused != null and is_ancestor_of(focused) and not focused.disabled:
				focused.pressed.emit()

func _unhandled_input(_event: InputEvent) -> void:
	if is_visible_in_tree(): get_viewport().set_input_as_handled()

func _move_focus(direction: int) -> void:
	var buttons: Array[Button] = []
	for button in [_close_button, _upgrade_button, _confirm_button, _cancel_button]:
		if button.visible and not button.disabled: buttons.append(button)
	var index := buttons.find(get_viewport().gui_get_focus_owner())
	buttons[posmod(index + direction, buttons.size())].grab_focus()

func _label(bounds: Rect2, text: String, pixels: int, tint: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.text = text
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", pixels)
	label.add_theme_color_override("font_color", tint)
	add_child(label)
	return label

func _button(bounds: Rect2, text: String, callback: Callable, secondary := false) -> Button:
	var button := Button.new()
	button.position = bounds.position
	button.size = bounds.size
	button.text = text
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, INK if secondary else IVORY)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", _style(IVORY if secondary else JADE, EDGE if secondary else DEEP_JADE))
	button.add_theme_stylebox_override("hover", _style(PAPER if secondary else Color("#48735d"), EDGE if secondary else DEEP_JADE))
	button.add_theme_stylebox_override("pressed", _style(EDGE if secondary else DEEP_JADE, DEEP_JADE))
	button.add_theme_stylebox_override("disabled", _style(Color("#e8ddc6"), EDGE))
	button.add_theme_stylebox_override("focus", _style(Color.TRANSPARENT, Color("#d2a451"), 5, 2))
	button.pressed.connect(callback)
	add_child(button)
	return button

func _style(fill: Color, edge: Color, radius := 5, width := 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	return style

func _card_bounds(index: int) -> Rect2:
	return Rect2(36 + 192 * index, 67, 184, 150)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.10, 0.08, 0.72))
	draw_style_box(_style(Color("#171f1ac2"), Color.TRANSPARENT, 10), Rect2(FRAME.position + Vector2(0, 4), FRAME.size))
	draw_style_box(_style(PAPER, Color("#a48c62"), 9, 2), FRAME)
	draw_style_box(_style(DEEP_JADE, DEEP_JADE, 6), Rect2(21, 15, 598, 43))
	draw_rect(Rect2(35, 27, 3, 19), Color("#d5ad68"))
	if _farm == null: return
	for i in 3:
		_draw_card(i)
	draw_style_box(_style(PALE_JADE, Color("#a2b09a")), REST_PANEL)
	draw_style_box(_style(IVORY, EDGE), MATERIALS_PANEL)
	for box in _material_boxes:
		draw_style_box(_style(Color("#f3e7ce"), EDGE, 4), box)
	draw_line(Vector2(36, 300), Vector2(604, 300), EDGE)

func _remodeled_house(bounds:Rect2)->void:
	var season:int=_farm._season_index()
	var night:bool=Sun.darkness(_farm.day,_farm.minute_of_day)>0.22
	var style:=Vector3i(_farm.interior.finish,season,int(night))
	if style!=_facade_style or _facade==null:
		_facade=ImageTexture.create_from_image(Villa.bake(style.x,season,night))
		_facade_style=style
	draw_texture_rect(_facade,bounds,false)

func _draw_card(index: int) -> void:
	var level: int = _tier()
	var idx:=index+_base
	var current := idx + 1 == level
	var next := idx == level
	var card := _card_bounds(index)
	var rim := JADE if current else (BRONZE if next else EDGE)
	draw_style_box(_style(IVORY, rim, 6, 2 if current else 1), card)
	draw_circle(Vector2(card.get_center().x, 135), 32.0 + 5.0 * index, Color("#ebdfbc"), true, -1, true)
	draw_line(Vector2(card.position.x + 12, 169), Vector2(card.end.x - 12, 169), Color("#d8c89e"))
	var art_size: Vector2 = ART_SIZES[mini(2,idx)]
	var bounds := Rect2(card.get_center().x - art_size.x * 0.5, 168 - art_size.y, art_size.x, art_size.y)
	if _farm.frontier and _farm.interior.finish>0 and (current or next):
		_remodeled_house(bounds)
	else:Wings.facade(self,idx+1,bounds)
	if current or next:
		var badge := Rect2(card.position + Vector2(8, 6), Vector2(77, 18))
		draw_style_box(_style(PALE_JADE if current else PAPER, Color.TRANSPARENT, 4), badge)
