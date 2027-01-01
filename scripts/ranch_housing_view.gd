extends Control
## Building-based livestock management; presentation only. GameState owns all
## construction, purchases, feeding, production and reward transactions.
signal closed
signal changed(message: String)
signal visit_requested(id: String)

const GameState = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Tools = preload("res://scripts/work_tools.gd")
const Belt = preload("res://scripts/toolbelt.gd")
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
const WALKABLE := ["cow","coop","grazing"]
const HOUSE_DESCRIPTION := {
	"coop":"나무집 아래로 이어지는 철망 운동장",
	"cow":"철골 지붕 아래 통로 양쪽으로 늘어선 여물통",
	"grazing":"한옥 처마와 꽃나무가 있는 방목장",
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
var _implements: Array[String] = []
var _notice: Label
var _build: Button
var _offer := {}
var _approve: Button
var _cancel: Button
var _visit_button: Button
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
	_heading = _label(Rect2(40,18,276,27), 19, IVORY)
	_subtitle = _label(Rect2(41,43,276,18), 11, Color("#e9d9b3"))
	_visit_button = _button(Rect2(384,25,108,29), "들어가기 · V", _request_visit)
	_visit_button.add_theme_stylebox_override("normal",_style(Color("#f4d592"),Color("#f8e7bd"),8))
	_visit_button.add_theme_stylebox_override("hover",_style(Color("#ffe8b7"),Color("#fff4dd"),8))
	_visit_button.add_theme_stylebox_override("pressed",_style(Color("#ddb976"),Color("#e9d089"),8))
	for font_color in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		_visit_button.add_theme_color_override(font_color,DARK)
	_visit_button.hide()
	_close_button = _button(Rect2(501,26,101,28), "닫기 · Esc", _close)
	_resources = _label(Rect2(36,68,566,19), 12, MUTED)
	_occupancy = _label(Rect2(36,90,218,23), 15, INK)
	_capacity_note = _label(Rect2(36,111,374,17), 10, MUTED)
	_build = _button(Rect2(446,95,156,29), "축사 건설", _build_or_upgrade)
	_cancel = _button(Rect2(446,95,70,29), "취소", _cancel_exchange)
	_approve = _button(Rect2(520,95,82,29), "교체 확정", _approve_exchange)
	_approve.hide()
	_cancel.hide()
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
	_offer = {}
	farm = state
	house_id = id
	_targets = state.Housing.SPECS[id].targets.duplicate()
	if not farm.housing_built(id):
		_notice.text = "축사를 지은 뒤 가축을 한 마리씩 구입할 수 있어요."
	elif WALKABLE.has(id):
		_notice.text = "여기서는 종류별로, 축사 안에서는 한 마리씩 돌볼 수 있어요."
	else:
		_notice.text = "먹이와 수확은 함께 해요. 사료가 모자라면 한 마리씩 줄 수 있어요."
	_notice.tooltip_text = ""
	show()
	_refresh(false)
	_initial_focus()

func close_view() -> void:
	_close()

func _request_visit() -> void:
	if not _offer.is_empty() or not is_visible_in_tree() or farm == null or not WALKABLE.has(house_id): return
	if not farm.housing_built(house_id): return
	visit_requested.emit(house_id)

func _close() -> void:
	if not visible: return
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused): focused.release_focus()
	_offer = {}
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
	_visit_button.visible = built and WALKABLE.has(house_id)
	_visit_button.disabled = not _visit_button.visible
	var illustrated := Art.texture("housing") != null or (WALKABLE.has(house_id) and Art.texture("ranch_front") != null)
	illustrated = illustrated or (level == 2 and Art.texture("ranch_extensions") != null)
	_heading.position.x = 102 if illustrated else 40
	_subtitle.position.x = _heading.position.x + 1
	_heading.text = "%s 관리" % str(spec.label)
	_subtitle.text = str(HOUSE_DESCRIPTION.get(house_id,"함께 돌보는 축사"))
	_resources.text = "보유  %d원   ·   목재 %d개   ·   사료 %d개   ·   기력 %d" % [farm.coins,wood,feed,farm.vitals.stamina]
	_occupancy.text = "Lv.%d   %d / %d마리" % [level,count,capacity] if built else "건설 예정지"
	if not built:
		_capacity_note.text = "건설하면 %d마리를 함께 기를 수 있어요." % int(spec.capacity)
		_build.text = "건설 · 목재 %d개" % int(spec.wood)
		_build.disabled = wood < int(spec.wood)
	elif level < 2:
		_capacity_note.text = "여유 %d마리 · 확장 시 총 %d마리 · 공간 공유 · 사료는 한 마리당 기준" % [capacity-count, capacity*2]
		_build.text = "확장 · 목재 %d개" % int(spec.upgrade_wood)
		_build.disabled = wood < int(spec.upgrade_wood)
	else:
		_capacity_note.text = "여유 %d마리 · 수용 공간 공유 · 사료는 한 마리당 기준" % (capacity-count)
		_build.text = "최대 확장 완료"
		_build.disabled = true
	_build.tooltip_text = "건설 또는 확장 비용은 임업으로 얻은 목재로 지불합니다."
	if farm.frontier:
		var outdoor:=house_id=="coop" and level==2
		if house_id=="coop" and (outdoor or not farm.buildings.legacy):
			_heading.text="동쪽 닭장 관리" if outdoor else "마당 닭장 관리"
			_subtitle.text="바깥 목장 · 너구리 조심" if outdoor else "마당 울타리에서 보호받는 두 자리"
		if level<2:
			var fee:int=farm.buildings.charge(house_id,built)
			var boards:int=spec.upgrade_wood if built else spec.wood
			var can_move:bool=house_id=="coop" and built and not farm.buildings.legacy
			var label:="이전" if can_move else ("확장" if built else "건설")
			_build.text="%s · %d원 + 목재 %d"%[label,fee,boards]
			_build.tooltip_text="기력 8과 표시된 비용을 사용합니다."
			_build.disabled=wood<boards or farm.coins<fee or not farm.vitals.can_spend(8) or (can_move and count<2)
			if house_id=="coop" and not farm.buildings.legacy:
				_capacity_note.text="두 마리가 되면 동쪽 목장으로 옮길 수 있어요. 8마리까지 키워요." if built else "먼저 두 자리를 만들고, 키울 새를 골라 주세요."
				if can_move:_build.tooltip_text="마당 닭장을 비우고 동쪽 목장으로 옮깁니다. 야생동물에 주의하세요."
		elif outdoor:
			var danger:bool=farm.buildings.torn
			var safe:bool=farm.buildings.reinforced
			_build.text="튼튼한 철망" if safe else ("수리 · 기력 4" if danger else "철망 보강 · 목재 2")
			_build.disabled=safe or (not farm.vitals.can_spend(4) if danger else wood<2)
			_capacity_note.text="밤에도 안심하세요." if safe else ("철망을 고쳐야 먹이를 줄 수 있어요." if danger else "너구리가 철망을 뜯을 수 있어요. 개가 막거나 철망을 보강할 수 있어요.")
			_build.tooltip_text=_capacity_note.text
	var confirming := not _offer.is_empty()
	_build.visible = not confirming
	_cancel.visible = confirming
	_approve.visible = confirming
	if confirming:
		_visit_button.disabled = true
		_capacity_note.text = "%s %d번을 이웃에게 보내고 %s 한 마리 입식 · %d원" % [farm.Housing.NAMES[_offer.source],_offer.extra+2,farm.Housing.NAMES[_offer.target],_offer.price]
	_implements.clear()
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
		# This label describes the same automatic implement as an E action
		# on a ready or hungry animal. Keep the production timer when waiting.
		var implement := Tools.collect_tool(target) if c.ready>0 else ("grain_scoop" if c.hungry>0 else "")
		_implements.append(implement)
		row.timer.position.x = 204 if not implement.is_empty() else 183
		row.timer.size.x = 128 if not implement.is_empty() else 150
		if not implement.is_empty():
			row.timer.text = "자동 도구 · "+Belt.name_for(implement)
		elif c.processing>0:
			row.timer.text = "다음 생산 %d초 후" % ceili(GameState.production_real_seconds(c.timer))
		else:
			row.timer.text = "빈자리에서 사육 가능"
		var full_exchange: bool = farm.frontier and level == 2 and count == capacity and n == 0 and house_id in ["coop","grazing"]
		var room: bool = count < capacity or (full_exchange and not farm._housing.exchange_offer(farm,target).is_empty())
		row.buy.text = ("교체 %d원" if full_exchange else "입식 %d원") % price
		row.buy.disabled = confirming or not built or not room or farm.coins < price
		row.buy.tooltip_text = "%s 한 마리를 입식합니다. 가격 %d원." % [name,price]
		if full_exchange:
			row.buy.tooltip_text = "두 마리 이상 있는 품종 중 배고픈 한 마리를 이웃에게 보낼 수 있어요. 먼저 교체 내용을 확인하세요." if room else "추가 입식한 가축의 생산품을 먼저 수확해 주세요."
		var partial: bool = feed < feed_need and feed >= int(animal.feed)
		row.feed.text = "한 마리" if partial else ("먹이 %d개" % feed_need if c.hungry > 0 else "먹이")
		row.feed.disabled = confirming or not built or c.hungry == 0 or feed < int(animal.feed) or (house_id=="coop" and farm.buildings.torn)
		row.feed.tooltip_text = "%s %d마리에게 사료 바가지로 사료 %d개를 나눠 줍니다." % [name,1 if partial else c.hungry,animal.feed if partial else feed_need]
		row.collect.text = "수확 %d" % c.ready if c.ready > 0 else "수확"
		row.collect.disabled = confirming or not built or c.ready == 0
		row.collect.tooltip_text = "자동 도구 · %s  /  %s %d마리의 생산품과 분뇨를 수집합니다." % [Belt.name_for(Tools.collect_tool(target)),name,c.ready]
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

func _cancel_exchange() -> void:
	if _offer.is_empty(): return
	_offer = {}
	_notice.text = "교체를 취소했어요."
	_notice.tooltip_text = ""
	_refresh()
	_initial_focus()

func _approve_exchange() -> void:
	if _offer.is_empty() or not visible: return
	var quote := _offer
	_offer = {}
	_show_result(farm._housing.confirm_exchange(farm,quote))
	_initial_focus()

func _feed(target: int) -> String:
	var need: int = _animal_spec(target).feed
	var hungry: int = _counts(target).hungry
	if farm.item_count("feed") < need*hungry:
		var members: Array = farm.animal_members(target)
		for index in members.size():
			if members[index].state == GameState.CowState.HUNGRY:
				return farm.housing_care(target,index)
	return farm.housing_feed(target)

func _build_or_upgrade() -> void:
	if not _offer.is_empty(): return
	if not visible or farm == null or _build.disabled: return
	if farm.frontier and house_id=="coop" and farm.housing_level("coop")==2:
		_show_result(farm.buildings.secure(farm))
		_initial_focus()
		return
	var was_built: bool = farm.housing_built(house_id)
	var result: String = farm.housing_upgrade(house_id) if was_built else farm.housing_build(house_id)
	_show_result(result)
	# The construction button becomes an upgrade after a successful build.
	# Do not leave it focused for an unintended second Enter.
	if not was_built and farm.housing_built(house_id): _initial_focus()
	elif farm.frontier and house_id=="coop" and farm.housing_level("coop")==2:
		_close()

func _action(i: int, action: String) -> void:
	if not visible or farm == null or i < 0 or i >= _targets.size(): return
	var button: Button = _rows[i].get(action)
	if button == null or button.disabled: return
	var target: int = int(_targets[i])
	var result: String
	match action:
		"buy":
			_offer = farm._housing.exchange_offer(farm,target)
			if not _offer.is_empty():
				_notice.text = "이웃에게 보낸 가축은 돌아오지 않아요. 위 내용을 확인한 뒤 교체해 주세요."
				_notice.tooltip_text = _notice.text
				_refresh(false)
				_cancel.grab_focus()
				return
			result = farm.housing_buy(target)
		"feed": result = _feed(target)
		"collect": result = farm.housing_collect(target)
		_: return
	_show_result(result)

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed:
		var key := int(event.physical_keycode if event.physical_keycode != 0 else event.keycode)
		if event.echo:
			if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE,KEY_V]: get_viewport().set_input_as_handled()
			return
		if key == KEY_V:
			get_viewport().set_input_as_handled()
			_request_visit()
			return
		if key == KEY_ESCAPE:
			if _offer.is_empty(): _close()
			else: _cancel_exchange()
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
	var level: int = farm.housing_level(house_id)
	Art.ranch_sprite(self,house_id,maxi(1,level),Rect2(40,18,55,41))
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
		if i<_implements.size() and not _implements[i].is_empty():
			Art.sprite(self,"implements",Belt.art_index(_implements[i]),Rect2(183,y+19,17,17))
		draw_line(Vector2(177,y+6),Vector2(177,y+32),EDGE,1.0)
	if house_id == "cow":
		_draw_cattle()
		return
	if house_id == "grazing":
		var has_tree := Art.sprite(self,"ranch_front",3,Rect2(36,261,44,42))
		var hint := "털과 젖을 거둘 때 퇴비 재료인 분뇨도 함께 얻어요." if capacity>0 else "한옥 축사 한 채에 양과 흑염소, 알파카를 함께 기를 수 있어요."
		draw_string(_font,Vector2(86 if has_tree else 39,287),hint,HORIZONTAL_ALIGNMENT_LEFT,514,12,MUTED)
		return
	if _targets.size() < 4:
		var y := 142.0+_targets.size()*42.0
		var message := "생산 완료 후 수확하면 분뇨도 함께 얻어요."
		draw_string(_font,Vector2(39,y+14),message,HORIZONTAL_ALIGNMENT_LEFT,550,11,MUTED)
		if _targets.size() < 3:
			draw_string(_font,Vector2(39,y+31),"분뇨는 퇴비로 만들어 농업에, 목재는 축사 확장에 사용합니다.",HORIZONTAL_ALIGNMENT_LEFT,550,11,MUTED)

func _draw_cattle() -> void:
	# The order matches the individual-care controls in the barn. Empty
	# spaces never invent animals, or repeat the first cow's timer.
	var herd: Array = farm.animal_members(7)
	var capacity: int = farm.housing_capacity("cow")
	var level: int = farm.housing_level("cow")
	var expanded := level == 2
	var illustrated := Art.ranch_sprite(self,"cow",maxi(1,level),Rect2(39,182,149,111))
	var left := 200 if illustrated else 38
	var width := float(604-left)/3.0
	var height := 59 if expanded else 116
	if illustrated:
		draw_line(Vector2(193,185),Vector2(193,295),EDGE,1.0)
	if expanded:
		draw_line(Vector2(left+6,240),Vector2(598,240),EDGE,1.0)
	for i in range(capacity):
		var x := left + width*(float(i%3)+0.5)
		var y := 181.0 + floorf(float(i)/3.0)*height
		if i%3!=0:
			draw_line(Vector2(x-width*0.5,y+6),Vector2(x-width*0.5,y+height-6),EDGE,1.0)
		if i >= herd.size():
			draw_string(_font,Vector2(x-width*0.5,y+height*0.5+4),"빈자리",HORIZONTAL_ALIGNMENT_CENTER,width,11,MUTED)
			continue
		var member: Dictionary = herd[i]
		var status := "먹이 필요"
		var tint := GOLD
		if member.state==GameState.CowState.PROCESSING:
			status = "생산 %d초" % ceili(GameState.production_real_seconds(float(member.timer)))
			tint = MUTED
		elif member.state==GameState.CowState.READY:
			status = "착유 가능"
			tint = JADE
		var art_size := Vector2(46,37) if expanded else Vector2(92,79)
		Art.sprite(self,"animals",ANIMAL_ART[7],Rect2(Vector2(x-art_size.x*0.5,y+2),art_size))
		var caption := "%d번 · %s" % [i+1,status]
		draw_string(_font,Vector2(x-width*0.5,y+height-(7 if expanded else 15)),caption,HORIZONTAL_ALIGNMENT_CENTER,width,11 if expanded else 12,tint)
