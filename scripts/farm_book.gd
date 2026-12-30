extends Control
## An original, keyboard- and mouse-accessible Korean farm ledger/pause screen.
## Presentation only: all contract transactions are delegated to GameState.
signal resume_requested
signal save_requested
signal load_requested
signal music_toggle_requested
signal quit_requested
signal toast_requested(message: String)

const GameState = preload("res://scripts/game_state.gd")
const CREAM := Color("#f8e8bd")
const MUTED := Color("#c4d0b0")
const GOLD := Color("#efca7f")
const DARK := Color("#22382d")
const ITEMS := {
	"copper":"구리", "iron":"철", "quartz":"석영", "prism":"무지개 결정",
	"carrot_seed": "당근 씨앗", "carrot": "당근", "feed": "사료", "milk": "우유",
	"egg": "달걀", "wool": "양털", "goat_milk": "염소 우유", "duck_egg": "오리알",
	"angora_wool": "앙고라 털", "alpaca_fiber": "알파카 섬유", "truffle": "송로버섯",
	"manure": "분뇨", "compost": "퇴비", "sapling": "묘목", "wood": "목재",
	"rainroot": "빗물 뿌리", "sunfruit": "햇살 열매", "amber_carrot": "호박빛 당근",
	"frost_carrot": "서리 당근"
}
const ANIMALS := {7:"젖소",12:"닭",13:"양",14:"염소",15:"오리",16:"앙고라토끼",17:"알파카",18:"돼지"}
const ORDER_NAMES := ["마을 채소 꾸러미", "정겨운 아침 식탁", "목재 배달", "마을 텃밭 지원", "초원의 장터", "호숫가 장터", "산자락 장터", "우리 마을 축제"]
const WEATHER := {"Clear":"맑음","Rain":"비","Wind":"바람","Snow":"눈","Cloudy":"흐림"}
const SEASONS := {"Spring":"봄","Summer":"여름","Autumn":"가을","Winter":"겨울"}
const TABS := ["농장 수첩", "보관함", "가축", "마을 주문", "설정", "판매소", "공방"]

var _state
var _page := 0
var _music_enabled := true
var _market_allowed := false
var _bulk_confirm := false
var _quit_confirm := false
var _content: VBoxContainer
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _summary: Label
var _notice: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	system_font.allow_system_fallback = true
	var t := Theme.new()
	t.default_font = system_font
	t.default_font_size = 12
	theme = t
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.09, 0.07, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(18, 12)
	frame.size = Vector2(604, 336)
	frame.add_theme_stylebox_override("panel", _style(DARK, Color("#a3b084"), 8))
	add_child(frame)
	_place_label(frame, Vector2(16, 10), Vector2(430, 27), "LittleVillage  |  농장 수첩", 20, CREAM)
	_summary = _place_label(frame, Vector2(17, 40), Vector2(500, 20), "", 11, MUTED)
	var close := _button("닫기  [J / Esc]", Vector2(116, 28))
	close.position = Vector2(470, 12)
	close.pressed.connect(func(): resume_requested.emit())
	frame.add_child(close)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(16, 68)
	tabs.size = Vector2(572, 30)
	tabs.add_theme_constant_override("separation", 3)
	frame.add_child(tabs)
	for i in range(TABS.size()):
		var tab := _button(TABS[i], Vector2(76, 29))
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_show_page.bind(i))
		tabs.add_child(tab)
		_tab_buttons.append(tab)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(16, 107)
	_scroll.size = Vector2(572, 192)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 6)
	_scroll.add_child(_content)
	_notice = _place_label(frame, Vector2(16, 304), Vector2(572, 26), "농장 수첩을 열면 시간이 잠시 멈춥니다.", 11, GOLD)
	_notice.clip_text = true
	hide()

func _style(bg: Color, border: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s

func _button(caption: String, minimum: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = minimum
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_pressed_color", Color("#21352a"))
	b.add_theme_color_override("font_hover_color", CREAM)
	b.add_theme_color_override("font_disabled_color", Color("#7e9a83"))
	b.add_theme_stylebox_override("normal", _style(Color("#314c3e"), Color("#5f8069"), 5))
	b.add_theme_stylebox_override("hover", _style(Color("#46664e"), Color("#dfc382"), 5))
	b.add_theme_stylebox_override("pressed", _style(Color("#d8ba76"), GOLD, 5))
	b.add_theme_stylebox_override("disabled", _style(Color("#263e33"), Color("#4d6356"), 5))
	b.add_theme_stylebox_override("focus", _style(Color("#00000000"), GOLD, 5))
	return b

func _place_label(parent: Control, at: Vector2, extent: Vector2, value: String, font_size: int, color: Color) -> Label:
	var l := _label(value, font_size, color)
	l.position = at
	l.size = extent
	parent.add_child(l)
	return l

func _label(value: String, font_size: int = 12, color: Color = CREAM) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func open_book(game_state, page: int = 0) -> void:
	_state = game_state
	show()
	_notice.text = "농장 수첩을 열면 시간이 잠시 멈춥니다."
	_show_page(clampi(page, 0, TABS.size() - 1))
	_tab_buttons[_page].grab_focus()

func close_book() -> void:
	hide()
	_notice.text = ""

func set_notice(value: String) -> void:
	if is_instance_valid(_notice):
		_notice.text = value

func set_market_allowed(allowed: bool) -> void:
	_market_allowed = allowed
	_bulk_confirm = false

func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if visible and _page == 4:
		_show_page(_page)

func refresh() -> void:
	if visible and _state != null:
		_show_page(_page)

func _show_page(index: int) -> void:
	if _state == null:
		return
	_page = index
	_bulk_confirm = false
	_quit_confirm = false
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	var season: String = _state.season_name()
	var weather: String = _state.weather_name()
	_summary.text = "%s %d일  ·  %s  ·  %s  ·  %d G" % [SEASONS.get(season, season), _state.season_day(), WEATHER.get(weather, weather), _state.time_text(), _state.coins]
	match index:
		0: _overview()
		1: _inventory()
		2: _animals()
		3: _orders()
		4: _help()
		5: _market()
		6: _workshop()
	_scroll.scroll_vertical = 0

func _section(value: String) -> void:
	var l := _label(value, 14, GOLD)
	l.custom_minimum_size.y = 23
	_content.add_child(l)

func _paragraph(value: String) -> void:
	var l := _label(value, 12, MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(l)

func _row(title: String, details: String, status: String = "", action: Callable = Callable(), enabled: bool = true) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _style(Color("#2e4839"), Color("#4a6752"), 5))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", 2)
	h.add_child(labels)
	var head := _label(title, 13, CREAM)
	labels.add_child(head)
	if not details.is_empty():
		var info := _label(details, 11, MUTED)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		labels.add_child(info)
	if not status.is_empty():
		if action.is_valid():
			var b := _button(status, Vector2(104, 31))
			b.disabled = not enabled
			b.pressed.connect(action)
			h.add_child(b)
		else:
			var right := _label(status, 12, GOLD)
			right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			right.custom_minimum_size.x = 82
			h.add_child(right)

func _overview() -> void:
	var owned := 0
	for target in ANIMALS:
		if _state.animal_owned(target):
			owned += 1
	var completed := 0
	for index in range(GameState.ORDERS.size()):
		if _state.order_completed(index):
			completed += 1
	_section("한 걸음씩 우리 마을을 일으켜요")
	_row("농장으로", "수확하고 가축을 키우며 마을 주문에 도전하세요.", "플레이", func(): resume_requested.emit())
	_row("광산 탐험", "판매소 북쪽 갱도에서 E로 입장 · 광석 위에서 E로 채굴 · Esc 귀환", "공방 보기", _show_page.bind(6))
	_row("동물 목장", "목재로 우리를 만들고 여덟 종의 생산물을 모아 보세요.", "%d / 8" % owned)
	_row("생산 시설", "퇴비 시설 → 작물 수확 증가 · 축사 강화 → 생산량 증가", "%d / 2" % (int(_state.compost_built) + int(_state.barn_upgraded)))
	_row("마을 주문", "마을 축제 준비를 모두 마쳤습니다!" if completed == GameState.ORDERS.size() else "이웃의 주문을 해결하고 마지막 마을 축제 주문까지 도전하세요.", "%d / %d" % [completed, GameState.ORDERS.size()])
	_row("환경 탐구", "비, 맑음, 바람, 눈에 따라 계절의 특별한 작물을 거둘 수 있어요.")
	_paragraph("TIP  판매소에서 원하는 수량만 판매하세요. 사료·우리·주문에 쓸 작물과 목재를 남길 수 있어요.")

func _inventory() -> void:
	_section("보관함")
	for group in [["carrot_seed","carrot","feed","sapling","wood","manure","compost"],["milk","egg","wool","goat_milk","duck_egg","angora_wool","alpaca_fiber","truffle"],["rainroot","sunfruit","amber_carrot","frost_carrot"],["copper","iron","quartz","prism"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		_content.add_child(row)
		for i in range(group.size()):
			if i > 0 and i % 3 == 0:
				row = HBoxContainer.new()
				row.add_theme_constant_override("separation", 5)
				_content.add_child(row)
			var id: String = group[i]
			var cell := PanelContainer.new()
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.custom_minimum_size = Vector2(168, 32)
			cell.add_theme_stylebox_override("panel", _style(Color("#2e4839"), Color("#4a6752"), 4))
			row.add_child(cell)
			var l := _label("%s  ×%d" % [ITEMS.get(id, id), _state.item_count(id)], 12, CREAM)
			cell.add_child(l)
		for _i in range((3 - (group.size() % 3)) % 3):
			var filler := Control.new()
			filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			filler.custom_minimum_size.x = 168
			row.add_child(filler)

func _animals() -> void:
	_section("목장 관리")
	for target in ANIMALS:
		var name: String = ANIMALS[target]
		var state_value: int = _state.animal_state(target)
		var details := ""
		var status := ""
		if target == 7:
			details = "우유 · 사료 1개 · 기본 6초"
		else:
			var spec: Dictionary = GameState.LIVESTOCK[target]
			details = "%s · 사료 %d개 · %d초" % [ITEMS.get(spec.product, spec.product), spec.feed, int(spec.seconds)]
		if not _state.animal_owned(target):
			status = "우리 미건설"
			details += " · 필요 목재 %d" % int(GameState.LIVESTOCK[target].wood)
		else:
			match state_value:
				GameState.CowState.HUNGRY: status = "먹이 필요"
				GameState.CowState.PROCESSING: status = "%d초 남음" % ceili(_state.animal_timer(target))
				GameState.CowState.READY: status = "수확 가능"
		_row(name, details, status)

func _orders() -> void:
	_section("마을 주문 · 한 번 완료할 수 있는 의뢰")
	_paragraph("보관함의 필요한 물품을 전달해 보상을 받습니다. 주문에 필요한 재료는 판매하지 마세요.")
	for i in range(GameState.ORDERS.size()):
		var order: Dictionary = GameState.ORDERS[i]
		var parts := PackedStringArray()
		for id in order.needs:
			parts.append("%s %d/%d" % [ITEMS.get(id, id), _state.item_count(id), int(order.needs[id])])
		var done: bool = _state.order_completed(i)
		_row("%s  ·  %d G" % [ORDER_NAMES[i], int(order.reward)], ",  ".join(parts), "완료됨" if done else "납품하기", _submit_order.bind(i), not done and _state.order_available(i))

func _submit_order(index: int) -> void:
	var message: String = _state.complete_order(index)
	toast_requested.emit(message)
	set_notice(message)
	_show_page(3)
	var all_done := true
	for i in range(GameState.ORDERS.size()):
		all_done = all_done and _state.order_completed(i)
	if all_done:
		set_notice("축하합니다! 마을 축제 준비를 모두 완료했습니다.")

func _help() -> void:
	_section("저장과 조작")
	_row("계속하기", "수첩을 닫고 농장으로 돌아갑니다.", "계속", func(): resume_requested.emit())
	_row("저장하기", "현재 날짜, 재료, 시설, 동물, 진행 중인 작업, 마을 주문을 저장합니다.", "저장", func(): save_requested.emit())
	_row("불러오기", "마지막 수동 저장 상태로 돌아갑니다.", "불러오기", func(): load_requested.emit())
	_row("저장 후 종료", "현재 게임을 저장하고 종료합니다. 두 번 확인하세요.", "저장 후 종료", _confirm_quit)
	_row("배경음악", "M 키로 언제든 음악을 켜거나 끌 수 있습니다.", "끄기" if _music_enabled else "켜기", func(): music_toggle_requested.emit())
	_paragraph("WASD / 방향키 이동 · Shift 달리기 · E 작업 · F 퇴비 · Space 숙련 작업 · I 안내 · J 수첩 · Esc 일시 정지 · K 저장 · L 불러오기 · M 음악.")
	_paragraph("날이 바뀌면 날씨가 달라집니다. 집 앞의 휴식 지점에서도 다음 날 아침으로 이동할 수 있어요.")
	_paragraph("시험용 버전: 계절은 7일 단위이며 작물과 가축의 시간·수익은 빠른 검증을 위해 압축되어 있습니다.")

func _confirm_quit() -> void:
	if not _quit_confirm:
		_quit_confirm = true
		set_notice("한 번 더 누르면 현재 게임을 저장하고 종료합니다.")
		return
	_quit_confirm = false
	quit_requested.emit()

func _market() -> void:
	_section("판매소 · 수량별 선택 판매")
	if not _market_allowed:
		_paragraph("농장의 판매 상자 가까이 이동해 E를 누르면 판매할 수 있어요. 주문과 시설에 필요한 재료는 보관해 두세요.")
		return
	_paragraph("한 품목씩 원하는 수량만 판매하세요. 아래 전량 판매는 두 번 확인해야 실행됩니다.")
	var prices: Dictionary = _state.sale_prices()
	var available := 0
	for id in prices:
		var count: int = _state.item_count(id)
		if count < 1:
			continue
		available += 1
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _style(Color("#2e4839"), Color("#4a6752"), 5))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(panel)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		panel.add_child(h)
		var labels := VBoxContainer.new()
		labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(labels)
		labels.add_child(_label("%s   ×%d" % [ITEMS.get(id, id), count], 13, CREAM))
		labels.add_child(_label("단가 %d G" % int(prices[id]), 11, MUTED))
		var amount := SpinBox.new()
		amount.min_value = 1.0
		amount.max_value = float(count)
		amount.step = 1.0
		amount.value = 1.0
		amount.allow_greater = false
		amount.allow_lesser = false
		amount.custom_minimum_size = Vector2(104, 31)
		h.add_child(amount)
		var sell := _button("판매", Vector2(84, 31))
		h.add_child(sell)
		sell.pressed.connect(_sell_one.bind(str(id), amount))
	if available == 0:
		_paragraph("판매 가능한 수확물이 아직 없어요.")
	else:
		var bulk := _button("전량 판매 (다시 확인)", Vector2(200, 31))
		bulk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bulk.pressed.connect(_sell_all.bind(bulk))
		_content.add_child(bulk)

func _sell_one(id: String, amount: SpinBox) -> void:
	if not _market_allowed or not is_instance_valid(amount):
		return
	var before: int = _state.coins
	var message: String = _state.sell_goods({id: int(amount.value)})
	toast_requested.emit(message)
	var gain: int = _state.coins - before
	var scroll_y := _scroll.scroll_vertical
	_show_page(5)
	_scroll.set_deferred("scroll_vertical", scroll_y)
	set_notice("판매 완료: +%d G" % gain if gain > 0 else message)

func _sell_all(button: Button) -> void:
	if not _market_allowed:
		return
	if not _bulk_confirm:
		_bulk_confirm = true
		button.text = "정말 모두 판매"
		set_notice("주문과 시설 재료까지 판매될 수 있습니다. 한 번 더 누르면 실행합니다.")
		return
	_bulk_confirm = false
	var before: int = _state.coins
	var message: String = _state.perform_action(5)
	toast_requested.emit(message)
	var gain: int = _state.coins - before
	_show_page(5)
	set_notice("전량 판매 완료: +%d G" % gain if gain > 0 else message)

func _workshop() -> void:
	_section("광산 공방  ·  농장 영구 강화")
	_paragraph("판매소 북쪽 광산에서 광석 위에 서서 E를 누르세요. 광맥과 수호자는 다음 날 돌아옵니다. 수호자 전투는 선택이며, 무지개 결정은 판매하지 않습니다.")
	for id in GameState.EQUIPMENT:
		var gear: Dictionary = GameState.EQUIPMENT[id]
		var parts := PackedStringArray()
		for key in gear.needs:
			parts.append("%s %d/%d" % [ITEMS[key], _state.item_count(key), gear.needs[key]])
		var owned: bool = _state.item_count(id) > 0
		_row(gear.title + "  ·  " + gear.effect, "항상 적용됩니다" if owned else "    ".join(parts), "사용 중" if owned else "제작", _forge.bind(id), _state.can_forge(id))

func _forge(id: String) -> void:
	var info: String = _state.forge(id)
	var offset := _scroll.scroll_vertical
	_show_page(6)
	_scroll.set_deferred("scroll_vertical", offset)
	set_notice(info)
