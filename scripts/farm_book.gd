extends Control
## An original, keyboard- and mouse-accessible Korean farm ledger/pause screen.
## Presentation only: all contract transactions are delegated to GameState.
signal resume_requested
signal save_requested
signal load_requested
signal music_toggle_requested
signal motion_toggle_requested
signal quit_requested
signal toast_requested(message: String)

const GameState = preload("res://scripts/game_state.gd")
const HomesteadProgress = preload("res://scripts/homestead_progress.gd")
const HomesteadYear = preload("res://scripts/homestead_year.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Onion=preload("res://scripts/onion_art.gd")
const CROP_ART := ["potato","corn","buckwheat","carrot","springbell","honeybean","ember_pumpkin","frostleaf","moonroot","tomato","cucumber","pepper","lettuce","zucchini"]
const ANIMAL_ART := {7:0,12:1,13:2,14:3,15:4,16:5,17:6,18:7,32:8,33:9}
const FISH_ART := ["fish_minnow","fish_pale_chub","fish_dark_chub","fish_shiner","fish_gudgeon","fish_mountain_trout"]
# Rice paper and jade lacquer. Ink values have comfortable contrast on paper;
# bright text is reserved for the dark binding and active buttons.
const CREAM := Color("#322f26")
const MUTED := Color("#625b48")
const GOLD := Color("#86612e")
const DARK := Color("#27473d")
const PAPER := Color("#efe2c6")
const PANEL := Color("#f9eed6")
const EDGE := Color("#c8b68f")
const LIGHT_INK := Color("#fff5d9")
const JADE := Color("#326d51")
const RED_CLAY := Color("#a74438")
const WATER_BLUE := Color("#356d88")
const Vitals = preload("res://scripts/player_vitals.gd")
const UNDER_ORES := ["fire_agate","lava_opal","ember_ruby","inferno_gem","sun_core"]
const SKY_ORES := ["snow_agate","ice_opal","frost_sapphire","glacier_gem","moon_core"]
const Shell=preload("res://scripts/shell_art.gd")
const ITEMS := {
	"river_shell":"물빛 조가비",
	"silver":"은광석","gold_ore":"금광석","jade":"비취","obsidian":"흑요석",
	"fire_agate":"불마노","lava_opal":"용암오팔","ember_ruby":"홍련석","inferno_gem":"연옥정","sun_core":"태양핵",
	"snow_agate":"눈마노","ice_opal":"서리오팔","frost_sapphire":"빙청석","glacier_gem":"빙하정","moon_core":"달의핵",
	"copper":"구리", "iron":"철", "quartz":"석영", "prism":"무지개 결정",
	"fruit_sapling":"과수 묘목","apple":"사과","peach":"복숭아","pear":"배",
	"carrot_seed": "당근 씨앗", "carrot": "당근", "feed": "사료", "milk": "우유",
	"egg": "달걀", "wool": "양털", "goat_milk": "염소 우유", "duck_egg": "오리알",
	"silkie_egg": "오골계 알", "pheasant_egg": "꿩 알",
	"angora_wool": "앙고라 털", "alpaca_fiber": "알파카 섬유", "truffle": "송로버섯",
	"manure": "분뇨", "compost": "퇴비", "sapling": "묘목", "wood": "목재", "shiitake": "표고버섯",
	"rainroot": "빗물 당근", "sunfruit": "햇살 당근", "amber_carrot": "황금 당근",
	"frost_carrot": "서리 당근", "rice_ball": "보리주먹밥"
}
const ANIMALS := GameState.Housing.NAMES
const POULTRY := [12, 15, 32, 33]
const ORDER_NAMES := ["마을 채소 꾸러미", "정겨운 아침 식탁", "목재 배달", "마을 텃밭 지원", "초원의 장터", "호숫가 장터", "산자락 장터", "우리 마을 축제"]
const WEATHER := {"Clear":"맑음","Rain":"비","Wind":"바람","Snow":"눈","Cloudy":"흐림"}
const SEASONS := {"Spring":"봄","Summer":"여름","Autumn":"가을","Winter":"겨울"}
const TABS := ["농장", "보관함", "가축", "주문", "설정", "판매소", "공방", "씨앗", "요리"]
const SKILLS := ["farm", "ranch", "forest", "explore"]
# Small details for the sixteen weekly illustrations, independent of progress.
const VILLAGE_NOTES := [
	"옆집에서 빌려 온 빗자루에 솔잎 두 개가 꽂혀 있다.",
	"아랫집에서 냉이 다듬는 동안 고양이도 옆에 앉아 있다.",
	"씨감자 자르는 칼 옆에 사과 한 쪽이 놓였다.",
	"정자에 바둑판이 그대로다. 아직 승부가 안 났나 보다.",
	"평상을 펴는 소리에 동네 아이들이 먼저 모인다.",
	"마을회관 입구에 꽃무늬 장화가 나란히 두 켤레.",
	"여울가 바윗돌에 작은 고무신 한 짝이 말라 간다.",
	"장터가 파한 뒤에도 국수집에선 웃음소리가 난다.",
	"메밀전 부치는 집 앞을 지나면 옷에 들기름 냄새가 밴다.",
	"담장 너머로 잣 까는 소리가 톡, 한참 있다 또 톡.",
	"아랫집 할머니가 제일 큰 호박에 손주 이름을 써 두셨다.",
	"버스 기다리는 사람들 손에 하나둘 장갑이 보인다.",
	"눈길에 난 썰매 자국이 마을 어귀에서 빙 돌아온다.",
	"이웃집 팥죽 그릇을 감싼 보자기가 아직 따뜻하다.",
	"우사 앞에서 두런두런 얘기하는 소리에 소도 귀를 세운다.",
	"정류장 옆 버드나무 끝이 어제보다 조금 푸르다.",
]

var _state
var _page := 0
var _music_enabled := true
var _gentle := false
var _market_allowed := false
var _seed_shop_allowed := false
var _kitchen_allowed := false
var _bulk_confirm := false
var _quit_confirm := false
var _content: VBoxContainer
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _summary: Label
var _notice: Label
var _page_generation := 0
var _rare_tea_confirm := false
var _diary_week := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var system_font := SystemFont.new()
	system_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	system_font.allow_system_fallback = true
	var t := Theme.new()
	t.default_font = system_font
	t.default_font_size = 12
	# Quantity fields and scroll bars are part of the same paper palette.
	for state in ["normal", "read_only"]:
		t.set_stylebox(state, "LineEdit", _style(PAPER, EDGE, 4))
	t.set_stylebox("focus", "LineEdit", _style(Color(0,0,0,0), JADE, 4))
	t.set_color("font_color", "LineEdit", CREAM)
	t.set_color("font_uneditable_color", "LineEdit", MUTED)
	t.set_color("font_selected_color", "LineEdit", LIGHT_INK)
	t.set_color("selection_color", "LineEdit", JADE)
	t.set_color("caret_color", "LineEdit", CREAM)
	t.set_stylebox("scroll", "VScrollBar", _scroll_style(Color("#dfcda6"), Color("#cdbb94")))
	t.set_stylebox("grabber", "VScrollBar", _scroll_style(Color("#648672"), Color("#527562")))
	t.set_stylebox("grabber_highlight", "VScrollBar", _scroll_style(JADE, JADE))
	t.set_stylebox("grabber_pressed", "VScrollBar", _scroll_style(DARK, DARK))
	theme = t
	var dim := ColorRect.new()
	dim.color = Color(0.035, 0.075, 0.055, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var frame := Panel.new()
	frame.position = Vector2(18, 12)
	frame.size = Vector2(604, 336)
	var binding := _style(PAPER, Color("#9f8660"), 8)
	binding.set_border_width_all(2)
	binding.shadow_color = Color(0.04,0.08,0.06,0.6)
	binding.shadow_size = 8
	binding.shadow_offset = Vector2(0,4)
	frame.add_theme_stylebox_override("panel", binding)
	add_child(frame)
	# Continuous ink-coloured binding with a narrow cinnabar bookmark.
	var header := Panel.new()
	header.position = Vector2(2, 2)
	header.size = Vector2(600, 48)
	var head_style := _style(DARK, DARK, 6)
	head_style.corner_radius_bottom_left = 0
	head_style.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", head_style)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(header)
	_rect_marker(frame, Vector2(14,7), Vector2(4,34), Color("#b96c50"))
	_place_label(frame, Vector2(25, 5), Vector2(440, 25), "산골마을 농사 수첩", 19, LIGHT_INK)
	_summary = _place_label(frame, Vector2(26, 31), Vector2(440, 16), "", 11, Color("#e8d7aa"))
	var close := _button("닫기  [J / Esc]", Vector2(116, 28))
	close.position = Vector2(470, 10)
	close.pressed.connect(func(): resume_requested.emit())
	frame.add_child(close)
	var tabs := HBoxContainer.new()
	tabs.position = Vector2(16, 56)
	tabs.size = Vector2(572, 29)
	tabs.add_theme_constant_override("separation", 3)
	frame.add_child(tabs)
	for i in range(TABS.size()):
		var tab := _button(TABS[i], Vector2(56, 29))
		_tab_style(tab)
		tab.toggle_mode = true
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(_show_page.bind(i))
		tabs.add_child(tab)
		_tab_buttons.append(tab)
	_rect_marker(frame, Vector2(16,90), Vector2(572,1), EDGE)
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(16, 97)
	_scroll.size = Vector2(572, 207)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	frame.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 5)
	_scroll.add_child(_content)
	_rect_marker(frame, Vector2(16,308), Vector2(572,1), EDGE)
	_notice = _place_label(frame, Vector2(17, 312), Vector2(570, 19), "농장 수첩을 열면 시간이 잠시 멈춥니다.", 11, GOLD)
	_notice.clip_text = true
	hide()

func _rect_marker(parent: Control, at: Vector2, extent: Vector2, color: Color) -> void:
	var r := ColorRect.new()
	r.color = color
	r.position = at
	r.size = extent
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(r)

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

func _scroll_style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := _style(bg, border, 4)
	# A compact track leaves room for text while keeping a generous hit area.
	s.content_margin_left = 5
	s.content_margin_right = 5
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	return s

func _button(caption: String, minimum: Vector2) -> Button:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = minimum
	b.add_theme_color_override("font_color", LIGHT_INK)
	b.add_theme_color_override("font_pressed_color", LIGHT_INK)
	b.add_theme_color_override("font_hover_color", LIGHT_INK)
	b.add_theme_color_override("font_focus_color", LIGHT_INK)
	b.add_theme_color_override("font_disabled_color", Color("#746b56"))
	b.add_theme_stylebox_override("normal", _style(Color("#436c57"), Color("#365442"), 5))
	b.add_theme_stylebox_override("hover", _style(Color("#517e62"), Color("#284939"), 5))
	b.add_theme_stylebox_override("pressed", _style(Color("#294d3c"), Color("#284939"), 5))
	b.add_theme_stylebox_override("disabled", _style(Color("#dfd4b8"), Color("#beae88"), 5))
	var focus := _style(Color(0,0,0,0), Color("#bd743d"), 5)
	focus.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", focus)
	return b

func _tab_style(b: Button) -> void:
	b.add_theme_color_override("font_color", CREAM)
	b.add_theme_color_override("font_hover_color", CREAM)
	b.add_theme_color_override("font_focus_color", CREAM)
	b.add_theme_color_override("font_pressed_color", LIGHT_INK)
	b.add_theme_stylebox_override("normal", _style(Color("#e3d3ac"), Color("#c8b68f"), 5))
	b.add_theme_stylebox_override("hover", _style(Color("#f9edd3"), Color("#9d865d"), 5))
	b.add_theme_stylebox_override("pressed", _style(DARK, DARK, 5))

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
	_tab_buttons[5].text = "장터 안내" if _state.frontier else TABS[5]
	_tab_buttons[7].text = "씨앗 선택" if _state.frontier else TABS[7]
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

func set_seed_shop_allowed(allowed: bool) -> void:
	_seed_shop_allowed = allowed
	if visible and _page == 7:
		_show_page(7)

func set_kitchen_allowed(allowed: bool) -> void:
	_kitchen_allowed = allowed

func set_gentle(value: bool) -> void:
	_gentle = value
	if visible and _page == 4:
		_show_page(_page)

func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	if visible and _page == 4:
		_show_page(_page)

func refresh() -> void:
	if visible and _state != null:
		_show_page(_page)

func _show_page(index: int, confirm_tea := false) -> void:
	_rare_tea_confirm = index == 8 and confirm_tea
	if _state == null:
		return
	_page = index
	_page_generation += 1
	_bulk_confirm = false
	_quit_confirm = false
	for i in range(_tab_buttons.size()):
		_tab_buttons[i].set_pressed_no_signal(i == index)
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	var season: String = _state.season_name()
	var weather: String = _state.weather_name()
	_summary.text = "%s %d일  ·  %s  ·  %s  ·  %d원" % [SEASONS.get(season, season), _state.season_day(), WEATHER.get(weather, weather), _state.time_text(), _state.coins]
	match index:
		0:
			_diary_week = HomesteadYear.week_index(_state.day)
			_overview()
		1: _inventory()
		2: _animals()
		3: _orders()
		4: _help()
		5: _market()
		6: _workshop()
		7: _seed_catalog()
		8: _kitchen()
	_scroll.scroll_vertical = 0

func _section(value: String) -> void:
	var band := HBoxContainer.new()
	band.add_theme_constant_override("separation", 7)
	band.custom_minimum_size.y = 23
	_content.add_child(band)
	var accent := ColorRect.new()
	accent.color = JADE
	accent.custom_minimum_size = Vector2(3,17)
	accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(accent)
	var l := _label(value, 14, JADE)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	band.add_child(l)

func _paragraph(value: String) -> void:
	var l := _label(value, 12, MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(l)

func _item_name(id: String) -> String:
	if id in GameState.TrailFood.ITEMS: return GameState.TrailFood.ITEMS[id][0]
	for crop_id in GameState.CROPS:
		var crop: Dictionary = GameState.CROPS[crop_id]
		if id == crop_id:
			return str(crop.label)
		if id == crop.seed:
			return "%s 씨앗" % crop.label
	if GameState.Kitchen.RECIPES.has(id):
		return str(GameState.Kitchen.RECIPES[id].label)
	if GameState.StreamFishing.FISH.has(id):
		return str(GameState.StreamFishing.FISH[id].label)
	if GameState.FOODS.has(id):
		return str(GameState.FOODS[id].label)
	return ITEMS.get(id, id)

func _thumbnail(sheet: String, index: int, side: float, faded: bool = false) -> TextureRect:
	if index < 0:
		return null
	if sheet == "animals" and index == 3 and Art.texture("neighbors") != null:
		sheet = "neighbors"
		index = 0
	var source := Art.texture(sheet)
	if source == null:
		return null
	var region := Art.source_box(sheet, index)
	if not region.has_area():
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = source
	atlas.region = region
	atlas.filter_clip = true
	var picture := TextureRect.new()
	picture.texture = atlas
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.custom_minimum_size = Vector2(side,side)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if faded:
		picture.modulate = Color(0.86,0.84,0.76,0.44)
	return picture

static func ore_source(id: String) -> String:
	if id in UNDER_ORES: return "지하 %d층 전용 광물" % (19 + 20 * UNDER_ORES.find(id))
	if id in SKY_ORES: return "지상 %d층 전용 광물" % (19 + 20 * SKY_ORES.find(id))
	return "심층 광맥에서 캔 광물이에요."

static func ore_icon(canvas: CanvasItem, id: String, box: Rect2) -> void:
	var symbol: String = GameState.Expedition.DEEP_ITEMS[id]
	if symbol == symbol.to_lower():
		preload("res://scripts/twin_art.gd").vein(canvas, symbol, box, 0.0)
	else:
		preload("res://scripts/depth_art.gd").vein(canvas, symbol, box, 0.0)

func _item_thumbnail(id: String, side: float, faded: bool = false) -> TextureRect:
	if id in GameState.Expedition.DEEP_ITEMS or id in ["onion","onion_seed","river_shell"]:
		var picture := TextureRect.new()
		picture.custom_minimum_size = Vector2(side, side)
		picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var paint:=Onion.icon if id in ["onion","onion_seed"] else ore_icon
		if id=="river_shell":picture.draw.connect(Shell.icon.bind(picture,Rect2(0,0,side,side)))
		else:picture.draw.connect(paint.bind(picture, id, Rect2(0, 0, side, side)))
		if faded: picture.modulate = Color(0.86,0.84,0.76,0.44)
		return picture
	if id in GameState.Kitchen.MARKET_ART: return _thumbnail("jangteo",GameState.Kitchen.MARKET_ART[id],side,faded)
	if id in GameState.Kitchen.TEA_ART: return _thumbnail("cafe", GameState.Kitchen.TEA_ART[id],side,faded)
	if id in ["shiitake","truffle"]:
		return _thumbnail("market_life", 2, side, faded)
	for crop in CROP_ART:
		if crop == id or GameState.CROPS[crop].seed == id:
			return _thumbnail("crops", CROP_ART.find(crop), side, faded)
	if id in GameState.TrailFood.ITEMS: return _thumbnail("wildfoods",GameState.TrailFood.frame(id),side,faded)
	if id in Art.OFFSHORE: return _thumbnail("bluebay",Art.OFFSHORE.find(id),side,faded)
	if id in Art.CATCHES: return _thumbnail("catches",Art.CATCHES.find(id),side,faded)
	var fish_index := FISH_ART.find(id)
	if fish_index >= 0:
		return _thumbnail("fishes", fish_index, side, faded)
	return null

func _row(title: String, details: String, status: String = "", action: Callable = Callable(), enabled: bool = true, picture: TextureRect = null, second_picture: TextureRect = null) -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 5))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(box)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	box.add_child(h)
	if picture != null:
		h.add_child(picture)
	if second_picture != null:
		h.add_child(second_picture)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", 2)
	h.add_child(labels)
	var head := _label(title, 13, CREAM)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
			var color := JADE if status in ["수확 가능", "받음", "발견", "사용 중"] else GOLD
			if status in ["급수 필요", "먹이 필요", "건설 전", "파종 불가"]:
				color = RED_CLAY
			var right := _label(status, 12, color)
			right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			right.custom_minimum_size.x = 82
			h.add_child(right)

# Keep nine stable tab indices. The opening spread is a small calendar inside
# the overview. Turning its pages only redraws the spread, never the farm.
func _diary() -> void:
	var spread := VBoxContainer.new()
	spread.name = "Diary"
	_content.add_child(spread)
	var header := HBoxContainer.new()
	spread.add_child(header)
	var date := _label("", 14, JADE)
	date.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(date)
	var back := _button("이전 주", Vector2(70, 27))
	var now := _button("오늘", Vector2(54, 27))
	var ahead := _button("다음 주", Vector2(70, 27))
	for button in [back, now, ahead]:
		header.add_child(button)
	var hints := _button("일손 힌트", Vector2(86, 27))
	_tab_style(hints)
	header.add_child(hints)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 5))
	spread.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 13)
	panel.add_child(row)
	var scene := Control.new()
	scene.custom_minimum_size = Vector2(142, 127)
	scene.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene.draw.connect(_paint_week.bind(scene))
	row.add_child(scene)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 3)
	row.add_child(column)
	var heading := _label("", 16, DARK)
	var dawn := _label("", 12, GOLD)
	var entry := _label("", 12)
	var plan := _label("", 12, MUTED)
	plan.hide()
	var today := _label("", 12, JADE)
	for line in [heading, dawn, entry, plan, today]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(line)
	var current := HomesteadYear.week_index(_state.day)
	var spring := current - current % HomesteadYear.WEEKS_PER_YEAR + HomesteadYear.WEEKS_PER_YEAR
	var last := mini(HomesteadYear.week_index(GameState.MAX_DAY), spring)
	var turn := func(index: int):
		if not spread.is_inside_tree():
			return
		_diary_week = clampi(index, 0, last)
		var page := HomesteadYear.page(_diary_week)
		date.text = "농가 일기    %s" % page.date
		heading.text = page.title
		entry.text = page.note
		plan.text = page.plan if plan.visible else ""
		hints.text = "일기만 보기" if plan.visible else "일손 힌트"
		today.text = VILLAGE_NOTES[_diary_week % HomesteadYear.WEEKS_PER_YEAR]
		if _diary_week == current:
			dawn.text = HomesteadYear.morning(_state)
			if plan.visible:
				today.text = "오늘   " + HomesteadYear.chore(_state)
		else:
			var prefix := "미리 보는 아침   " if _diary_week > current else "지난 아침   "
			dawn.text = prefix + HomesteadYear.dawn_on(_diary_week * HomesteadYear.WEEK + 1)
		back.disabled = _diary_week == 0
		ahead.disabled = _diary_week == last
		scene.queue_redraw()
	turn.call(current)
	back.pressed.connect(func(): turn.call(_diary_week - 1))
	now.pressed.connect(turn.bind(current))
	ahead.pressed.connect(func(): turn.call(_diary_week + 1))
	hints.pressed.connect(func():
		plan.visible = not plan.visible
		turn.call(_diary_week)
	)

func _paint_week(c: Control) -> void:
	var p := HomesteadYear.page(_diary_week)
	var season: int = p.season
	var sky := Color(["#f9dfb9", "#c3ddd2", "#f8d59e", "#cddfe2"][season])
	var ridge := Color(["#8aa480", "#518478", "#b07d4e", "#668397"][season])
	var land := Color(["#c4ce8d", "#91b375", "#dbaa5e", "#f5efdd"][season])
	c.draw_rect(Rect2(0,0,142,127), sky)
	c.draw_circle(Vector2(109,24), 12, Color("#ffefc9"))
	for layer in range(3):
		var pts := PackedVector2Array([Vector2(0,127)])
		for x in range(0,143,2):
			var y := 36.0 + 13*layer + 9*sin(0.052*x + 2*layer) + 3*sin(0.14*x + layer)
			pts.append(Vector2(x,y))
		pts.append(Vector2(142,127))
		c.draw_colored_polygon(pts, ridge.lerp(sky, 0.62 - 0.25*layer))
	c.draw_rect(Rect2(0,78,142,49), land)
	for x in [1, 80, 97]:
		Art.sprite(c,"world_objects",4,Rect2(x,31,43,51),Color.WHITE.lerp(ridge,0.28))
	Art.sprite(c,"homesteads",_state.home_level-1,Rect2(7,21,96,73))
	Art.sprite(c,"world_objects",12,Rect2(0,76,50,36),Color.WHITE.lerp(land,0.25))
	Art.sprite(c,p.sheet,p.index,Rect2(68,59,71,65))
	var weather: String = _state.weather_name() if _diary_week == HomesteadYear.week_index(_state.day) else GameState.weather_for_day(_diary_week * HomesteadYear.WEEK + 1)
	if weather == "Rain" or weather == "Snow":
		for i in range(37):
			var at := Vector2(4 + i*47%134, 3 + i*31%115)
			if weather == "Snow":
				c.draw_circle(at, 1 + i%2*0.5, Color("#faffff"))
			else:
				c.draw_line(at, at + Vector2(-2,6), Color("#e1faff9f"), 1)
	c.draw_rect(Rect2(0,0,142,127), EDGE, false, 1)

func _overview() -> void:
	_diary()
	var settling_in: bool = _state.day == 1 and _state.crop_states.count(GameState.CropState.EMPTY) == GameState.PLOT_COUNT
	var home_keys := "집 앞 Y 툇마루 · V 집 증축"
	var controls := _label(home_keys + "      |      앉아 있는 동안에도 시간은 흘러요. Y / Esc로 일어나요.", 12, MUTED)
	if settling_in:
		controls.text = "J 닫기 · WASD 이동 · E 심기 / 물 주기 · G 지도      |      " + home_keys
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.custom_minimum_size.y = 34
	controls.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_content.add_child(controls)
	var owned := 0
	var animal_total := 0
	var house_total := 0
	var built_houses := 0
	for target in ANIMALS:
		var count: int = _state.animal_count(target)
		animal_total += count
		if count > 0:
			owned += 1
	for id in GameState.Housing.SPECS:
		if _state.housing_built(id):
			built_houses += 1
			house_total += int(_state.housing_capacity(id))
	var completed := 0
	for index in range(GameState.ORDERS.size()):
		if _state.order_completed(index):
			completed += 1
	var selected: Dictionary = GameState.CROPS[_state.selected_crop]
	_section("강원 산골마을의 오늘")
	var remaining := posmod(-int(_state.day),5)
	_row("솔내마을 오일장  ·  " + ("오늘 장이 열려요" if remaining==0 else "%d일 뒤에 열려요" % remaining),
		"닷새마다 중앙시장에서 F로 좌판을 펴요. 기본 덤 %d%%에 제철 산물은 10%%를 더 받아요."%(20+_state.council.levels[1]*3))
	if _state.day>=113:
		var hall:Dictionary=_state.council.info(_state)
		_row("마을 F4  ·  "+hall.role+"  ·  "+hall.term,hall.goal+"  ·  마을 기금 %d원"%hall.funds)
	_row("솔내마을  ·  P 이동수단   M → P 나들이 지도", "마실택시로 공원까지 가거나 정류장에서 E로 버스를 타세요. X 하차, G 주유소 안내, L 배달 주문.")
	_row("문화거리와 실내체육관", "E 입장, Q 아래층, R 위층, T 체험. 탁구는 1층, 배드민턴은 2층, 볼링은 3층이에요. 당구장 2층엔 오목방도 있어요.")
	_row("N 나들이  ·  I 가방  ·  X 밭일", "계절 놀이를 즐기거나 가방을 열어 보세요. 도구를 3단계로 올리면 여러 밭을 한 번에 돌볼 수 있어요.", "공방 보기", _show_page.bind(6))
	_row("농장으로", "%d개 경작지 · %d종 계절 작물" % [GameState.PLOT_COUNT, GameState.CROPS.size()], "플레이", func(): resume_requested.emit())
	_row("파종할 씨앗: %s" % selected.label, "보유 %d개 · %s" % [_state.item_count(selected.seed), "파종 가능" if _state.can_plant(_state.selected_crop) else "현재 계절 파종 불가"], "씨앗 고르기", _show_page.bind(7))
	if settling_in:
		_row("첫날 · 씨앗 네 봉지", "집 앞 텃밭에서 E로 심고 다시 E로 물을 줄 수 있어요. G 지도에는 낚시터도 그려져 있어요.")
	if _state.squirrel.stage > 0:
		_row("황금 다람쥐 · %d/4" % _state.squirrel.stage, _state.squirrel.hint(_state))
	var letter: Dictionary = _state.letter.details(_state)
	if not letter.is_empty():
		_row("할머니 전화 · %s" % letter.title, "오늘 밤 잠들기 전에 T로 다시 통화할 수 있어요.", "받음" if letter.claimed else "선물 도착")
	_section("밭과 날씨")
	var forecast := PackedStringArray()
	for offset in range(1, 4):
		var next_day: int = _state.day + offset
		var season_index := posmod(floori(float(next_day - 1) / GameState.DAYS_PER_SEASON), GameState.SEASONS.size())
		var date := "%s %d일" % [SEASONS[GameState.SEASONS[season_index]], posmod(next_day - 1, GameState.DAYS_PER_SEASON) + 1]
		var weather: String = GameState.weather_for_day(next_day)
		forecast.append("%s %s" % [date, WEATHER.get(weather, weather)])
	_row("3일 기상 예보", "  ·  ".join(forecast))
	var thirsty := 0
	var growing := 0
	var ripe := 0
	for i in range(GameState.PLOT_COUNT):
		if _state.crop_states[i] == GameState.CropState.PLANTED:
			thirsty += 1
		if _state.crop_states[i] == GameState.CropState.RIPE:
			ripe += 1
		if _state.crop_states[i] == GameState.CropState.WATERED:
			growing += 1
			if _state.crop_needs_care(i):
				thirsty += 1
	_row("성장 %d칸 · 급수 필요 %d칸 · 수확 %d칸" % [growing, thirsty, ripe], "매일 물을 주면 풍작 기회가 생깁니다. 비와 구리 물길도 관리에 포함되며, 날씨에 따라 보상은 달라져요.")
	for i in range(GameState.PLOT_COUNT):
		if _state.crop_states[i] == GameState.CropState.EMPTY:
			continue
		var crop: Dictionary = GameState.CROPS[_state.crop_ids[i]]
		var title := "밭 %d · %s" % [i+1, crop.label]
		if crop.has("harvests"):
			title += " · 수확 %d/%d회차" % [_state.harvest_round(i), crop.harvests]
		match _state.crop_states[i]:
			GameState.CropState.PLANTED:
				_row(title, "물을 주면 자라요. 기본 %d일 후 수확할 수 있습니다." % _state.crop_cycle_days(i), "급수 필요")
			GameState.CropState.WATERED:
				_row(title, "수확까지 %s · %s" % [_state.crop_time_text(i), _state.crop_care_text(i)], "급수 필요" if _state.crop_needs_care(i) else "성장 중")
			GameState.CropState.RIPE:
				var next := "수확을 마치면 새 씨앗을 심을 수 있어요."
				if _state.can_regrow(i):
					next = "수확 후 물을 주면 기본 %d일 뒤 다시 열려요." % crop.regrow_days
				elif crop.has("harvests"):
					next = "이번이 마지막 수확이에요."
				_row(title, next, "수확 가능")
	_section("하루의 기운")
	_vitals_card()
	_paragraph("06:00 기상 · 다음 날 02:00 자동 취침. 작업에는 기력, 전투·함정에는 체력, 기술에는 마나가 필요합니다. C로 쉬거나 보관함의 음식을 먹어 회복하세요.")
	_section("전문가 성장 · %s" % _state.progress.rank_name())
	_paragraph("수확, 축산품 채취, 벌목, 채굴 등 실제 생산을 통해 경험치를 쌓습니다. 성장할수록 생산 효율이 향상됩니다.")
	for skill in SKILLS:
		_skill_card(skill)
	_section("농장 살림")
	_row("동물 목장", "축사 %d채 · 가축 %d / %d마리 · %d종 가축 중 %d종과 살고 있어요." % [built_houses, animal_total, house_total, ANIMALS.size(), owned], "%d / %d" % [owned, ANIMALS.size()])
	_row("축사 관리", "한 건물에서 여러 마리를 키워요. 축사 앞 E로 건설·확장·가축 구매·먹이 주기·생산물 수집이 가능해요.", "가축 보기", _show_page.bind(2))
	_row("생산 시설", "퇴비 시설 → 작물 수확 증가 · 전체 축산 강화 → 생산량 증가", "%d / 2" % (int(_state.compost_built) + int(_state.barn_upgraded)))
	_row("마을 주문", "마을 축제 준비를 모두 마쳤습니다!" if completed == GameState.ORDERS.size() else "이웃들과 함께 준비하는 마을 축제", "%d / %d" % [completed, GameState.ORDERS.size()])
	var seasonal: Array = _state.seasonal_orders()
	var seasonal_done := 0
	for i in range(seasonal.size()):
		if _state.seasonal_order_completed(i):
			seasonal_done += 1
	_row("이번 계절 주문 · %d / %d" % [seasonal_done, seasonal.size()], "계절이 바뀌면 새 납품 의뢰와 보상을 받을 수 있어요.", "주문 보기", _show_page.bind(3))
	var built := 0
	for gear in GameState.EQUIPMENT:
		if _state.item_count(gear) > 0:
			built += 1
	_row("공방 장비 · %d / %d" % [built, GameState.EQUIPMENT.size()], "광산에서 얻은 광물로 만든 장비는 계속 쓸 수 있어요.", "공방 보기", _show_page.bind(6))
	_paragraph("가게에서 원하는 수량만 팔고 사료·축사·주문에 쓸 작물과 목재를 남길 수 있어요.")

func _vitals_card() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 5))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(panel)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 14)
	panel.add_child(columns)
	_vital_bar(columns, "기력", _state.vitals.stamina, _state.vitals.max_stamina, JADE)
	_vital_bar(columns, "체력", _state.vitals.health, _state.vitals.max_health, RED_CLAY)
	_vital_bar(columns, "마나", _state.vitals.mana, _state.vitals.max_mana, WATER_BLUE)

func _vital_bar(parent: HBoxContainer, caption: String, current: int, maximum: int, color: Color) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = 132
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	parent.add_child(col)
	col.add_child(_label("%s  %d / %d" % [caption, current, maximum], 12, color))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size.y = 8
	bar.max_value = float(maximum)
	bar.value = float(current)
	var base := StyleBoxFlat.new()
	base.bg_color = Color("#dac8a1")
	base.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", base)
	bar.add_theme_stylebox_override("fill", fill)
	col.add_child(bar)

func _skill_card(skill: String) -> void:
	var progress = _state.progress
	var level: int = progress.level(skill)
	var xp: int = progress.xp(skill)
	var threshold: int = progress.next_threshold(skill)
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 5))
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(cell)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	cell.add_child(layout)
	var top := HBoxContainer.new()
	layout.add_child(top)
	var title := _label("%s  Lv.%d" % [HomesteadProgress.SKILL_NAMES[skill], level], 13, CREAM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var counter := _label("%d / %d XP" % [xp, threshold] if threshold > 0 else "최고 레벨 · %d XP" % xp, 11, GOLD)
	top.add_child(counter)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 7)
	bar.max_value = float(threshold if threshold > 0 else maxi(xp, 1))
	bar.value = float(xp)
	var back := StyleBoxFlat.new()
	back.bg_color = Color("#dac8a1")
	back.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = JADE if level < 5 else GOLD
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	layout.add_child(bar)
	var bonus := "추가 수확 +%d" % progress.yield_bonus(skill)
	var milestones := "Lv.2 시간 감소 · Lv.3 수확 +1 · Lv.4 시간 감소 · Lv.5 수확 +2"
	if skill == "explore":
		bonus = "광물 +%d · 기본 공격력 +%d" % [progress.yield_bonus(skill), 2 if level >= 4 else (1 if level >= 2 else 0)]
		milestones = "Lv.2/4 공격 강화 · Lv.3/5 채굴량 증가"
	else:
		bonus += " · 준비 시간 %d%%" % roundi(progress.speed_multiplier(skill) * 100.0)
	var detail := _label("%s   |   %s" % [bonus, milestones], 10, MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(detail)

func _inventory() -> void:
	_section("보관함 · 먹을거리")
	_vitals_card()
	_paragraph("음식은 하나씩 먹을 수 있어요. 회복할 수 있는 능력치가 없으면 음식은 소비되지 않습니다.")
	var catalog: Dictionary = _state.food_catalog()
	for id in catalog:
		var food: Dictionary = catalog[id]
		var stock: int = _state.item_count(id)
		# Keep quick eating accessible: only show foods that can actually
		# be found in the bag, not a long list of empty recipe/crop rows.
		if stock == 0:
			continue
		var can_eat: bool = stock > 0 and _food_helpful(food)
		var action := ("마시기" if id in GameState.Kitchen.TEA_ART else "먹기") if can_eat else ("회복 불필요" if stock > 0 else "없음")
		_row("%s  ×%d" % [food.label, stock], "기력 +%d · 체력 +%d · 마나 +%d" % [int(food.stamina), int(food.health), int(food.mana)], action, _eat_food.bind(str(id), _page_generation), can_eat, _item_thumbnail(str(id), 32.0))
	_section("보유 물품")
	var crops: Array[String] = []
	var seeds: Array[String] = []
	for crop_id in GameState.CROPS:
		crops.append(crop_id)
		seeds.append(GameState.CROPS[crop_id].seed)
	_inventory_group("씨앗", seeds)
	_inventory_group("농작물", crops)
	if _state.frontier:_inventory_group("과수원",["fruit_sapling","apple","peach","pear"])
	_inventory_group("농장 재료", ["feed","sapling","wood","manure","compost","shiitake"])
	_inventory_group("가금류 생산물", ["egg","duck_egg","silkie_egg","pheasant_egg"])
	_inventory_group("그 밖의 축산품", ["milk","wool","goat_milk","angora_wool","alpaca_fiber","truffle"])
	_inventory_group("특수 수확", ["rainroot","sunfruit","amber_carrot","frost_carrot"])
	_inventory_group("광물", ["copper","iron","quartz","prism"])
	_inventory_group("심층 광물", ["silver","gold_ore","jade","obsidian"])
	_inventory_group("지하 특별층 광물    ·    19 / 39 / 59 / 79 / 99층", UNDER_ORES)
	_inventory_group("지상 특별층 광물    ·    19 / 39 / 59 / 79 / 99층", SKY_ORES)
	_inventory_group("산나물과 산의 보물",GameState.TrailFood.ITEMS.keys())
	_inventory_group("물고기와 잠수 채집물", GameState.StreamFishing.FISH.keys()+["river_shell"])

func _food_helpful(food: Dictionary) -> bool:
	return (int(food.stamina) > 0 and _state.vitals.stamina < _state.vitals.max_stamina) or (int(food.health) > 0 and _state.vitals.health < _state.vitals.max_health) or (int(food.mana) > 0 and _state.vitals.mana < _state.vitals.max_mana)

func _eat_food(id: String, generation: int) -> void:
	# Reject an old detached button after a refresh, close or page switch.
	if not visible or _page != 1 or generation != _page_generation or not _state.food_catalog().has(id):
		return
	var food: Dictionary = _state.food_catalog()[id]
	if _state.item_count(id) <= 0 or not _food_helpful(food):
		return
	var message: String = _state.eat_food(id)
	var offset := _scroll.scroll_vertical
	_show_page(1)
	_scroll.set_deferred("scroll_vertical", offset)
	set_notice(message)
	toast_requested.emit(message)

func _inventory_group(title: String, group: Array) -> void:
	_section(title)
	var row: HBoxContainer
	for i in range(group.size()):
		if i % 3 == 0:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 5)
			_content.add_child(row)
		var id: String = group[i]
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size = Vector2(168, 32)
		cell.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 4))
		row.add_child(cell)
		var stock: int = _state.item_count(id)
		var item_row := HBoxContainer.new()
		item_row.add_theme_constant_override("separation", 4)
		cell.add_child(item_row)
		var picture := _item_thumbnail(id, 28, stock == 0)
		if picture != null:
			item_row.add_child(picture)
		var l := _label("%s  ×%d" % [_item_name(id), stock], 12, CREAM if stock > 0 else MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		item_row.add_child(l)
	for _i in range((3 - (group.size() % 3)) % 3):
		var filler := Control.new()
		filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		filler.custom_minimum_size.x = 168
		row.add_child(filler)

func _animals() -> void:
	_section("목장 현황")
	_paragraph("가축 여러 마리가 한 건물에서 함께 지냅니다. 축사 입구에서 E를 눌러 입식·확장·먹이 주기·생산품 수집을 하세요. 우사·닭장·방목 축사는 V로 들어가 한 마리씩 돌볼 수 있어요.")
	for id in GameState.Housing.SPECS:
		var house: Dictionary = GameState.Housing.SPECS[id]
		var built: bool = _state.housing_built(id)
		_section(str(house.label))
		if id == "coop":
			_paragraph("가금류 · 토종닭, 오리, 오골계, 꿩")
			if _state.frontier and not _state.buildings.legacy:
				_paragraph("마당 닭장에 두 마리를 맞으면 동쪽 목장으로 옮길 수 있어요. 철망을 보강하면 밤에 너구리가 들어오지 못해요.")
		if not built:
			var fee:String="%d원 · "%_state.buildings.charge(id,false) if _state.frontier else ""
			_row("축사 건설", fee+"필요 목재 %d개 · 지으면 최대 %d마리 사육 가능" % [int(house.wood), 2 if _state.frontier and id=="coop" else int(house.capacity)], "건설 전")
		else:
			var capacity: int = _state.housing_capacity(id)
			var count: int = _state.housing_count(id)
			var level: int = _state.housing_level(id)
			var detail := "축사 앞 E로 관리 · 빈 자리 %d마리" % (capacity-count)
			if level < 2:
				detail += " · 확장 목재 %d개" % int(house.upgrade_wood)
				if _state.frontier:detail+=" + %d원"%_state.buildings.charge(id,true)
			_row("Lv.%d · %d / %d마리" % [level, count, capacity], detail, "만실" if count >= capacity else "사육 중")
		for target in house.targets:
			_animal_card(int(target), built)

func _animal_card(target: int, house_built: bool) -> void:
	var name: String = ANIMALS[target]
	var members: Array = _state.animal_members(target)
	var count := members.size()
	var details := ""
	if target == 7:
		details = "우유 · 1마리당 사료 1개 · 기본 %d초" % ceili(GameState.production_real_seconds(GameState.COW_SECONDS))
	else:
		var spec: Dictionary = GameState.LIVESTOCK[target]
		details = "%s · 1마리당 사료 %d개 · 기본 %d초" % [_item_name(spec.product), spec.feed, ceili(GameState.production_real_seconds(float(spec.seconds)))]
	details += " · 입식 %d원/마리" % int(_state.housing_price(target))
	var status := "0마리"
	if not house_built:
		status = "건설 전"
	elif count > 0:
		var hungry := 0
		var ready := 0
		var producing := 0
		for member in members:
			match int(member.state):
				GameState.CowState.HUNGRY: hungry += 1
				GameState.CowState.PROCESSING: producing += 1
				GameState.CowState.READY: ready += 1
		details += "\n먹이 필요 %d · 생산 중 %d · 수확 가능 %d" % [hungry, producing, ready]
		status = "%d마리" % count
	_row(name, details, status, Callable(), true, _thumbnail("animals", ANIMAL_ART.get(target, -1), 42, count == 0))

func _orders() -> void:
	_section("마을 주문 · 한 번 완료할 수 있는 의뢰")
	_paragraph("보관함의 필요한 물품을 전달해 보상을 받습니다. 주문에 필요한 재료는 판매하지 마세요.")
	for i in range(GameState.ORDERS.size()):
		var order: Dictionary = GameState.ORDERS[i]
		var parts := PackedStringArray()
		for id in order.needs:
			parts.append("%s %d/%d" % [_item_name(id), _state.item_count(id), int(order.needs[id])])
		var done: bool = _state.order_completed(i)
		_row("%s  ·  %d원" % [ORDER_NAMES[i], int(order.reward)], ",  ".join(parts), "완료됨" if done else "납품하기", _submit_order.bind(i), not done and _state.order_available(i))
	var season: String = _state.season_name()
	_section("이번 계절 주문 · %s" % SEASONS.get(season, season))
	_paragraph("각 의뢰는 한 계절에 한 번 완료할 수 있습니다. 다음 계절마다 새 주문을 받고 다시 보상을 받을 수 있어요.")
	var seasonal: Array = _state.seasonal_orders()
	var cycle := _season_cycle()
	for i in range(seasonal.size()):
		var order: Dictionary = seasonal[i]
		var parts := PackedStringArray()
		for id in order.needs:
			parts.append("%s %d/%d" % [_item_name(id), _state.item_count(id), int(order.needs[id])])
		var done: bool = _state.seasonal_order_completed(i)
		_row("%s  ·  %d원" % [order.title, int(order.reward)], ",  ".join(parts), "이번 계절 완료" if done else "계절 납품", _submit_seasonal_order.bind(i, cycle), not done and _state.seasonal_order_available(i))

func _season_cycle() -> int:
	return floori(float(_state.day - 1) / float(GameState.DAYS_PER_SEASON))

func _submit_seasonal_order(index: int, cycle: int) -> void:
	# An old callback may remain for a frame after the book is refreshed.
	# Never let an old-season button submit the same array index in a new season.
	if not visible or _page != 3 or cycle != _season_cycle():
		return
	var message: String = _state.complete_seasonal_order(index)
	var offset := _scroll.scroll_vertical
	_show_page(3)
	_scroll.set_deferred("scroll_vertical", offset)
	toast_requested.emit(message)
	set_notice(message)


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
	_row("저장하기", "날짜, 보유 물품, 기력·체력·마나와 농장·숙련도 진행 상황을 저장합니다.", "저장", func(): save_requested.emit())
	_row("불러오기", "마지막 수동 저장 상태로 돌아갑니다.", "불러오기", func(): load_requested.emit())
	_row("아침 자동 저장", "잠에서 깨어나면 수동 기록과 별도로 저장해요. 시작 화면에서 자동 저장을 골라 이어 하세요.")
	_row("저장 후 종료", "현재 게임을 저장하고 종료합니다. 두 번 확인하세요.", "저장 후 종료", _confirm_quit)
	_row("화면 흔들림", "끄면 작업 시 화면이 흔들리지 않고 확대·축소가 즉시 적용됩니다.", "켜기" if _gentle else "끄기", func(): motion_toggle_requested.emit())
	_row("배경음악", "M 키로 언제든 음악을 켜거나 끌 수 있습니다.", "끄기" if _music_enabled else "켜기", func(): music_toggle_requested.emit())
	_paragraph("WASD / 방향키 이동 · Shift 달리기 · E 작업 · 1~0 도구 선택 · R / 좌클릭 도구 사용 · Tab 도구 세트 전환 · B 배치 · 휠 확대·축소.")
	_paragraph("F 퇴비 · Space 숙련 작업 · C 휴식 · G 지도 · F1 안내 · I 가방 · J 수첩 · Esc 일시 정지 · K 수동 저장 · L 수동 기록 불러오기 · M 음악.")
	_row("I 가방  ·  Tab 분류 전환", "가방에서 씨앗과 먹거리를 고르고 수확 바구니에서 생산물을 살펴보세요. 도구함에서는 1~0으로 칸을 고른 뒤 Enter로 도구를 넣어요.")
	_row("X 같은 밭일 한 번에 하기", "농기구 3단계부터 쓸 수 있어요. 밭 앞에서 누르면 같은 구역에서 갈 수 있는 땅을 갈거나 물이 필요한 곳에 물을 줘요. 다 익은 작물 앞에선 한꺼번에 수확해요.")
	_section("솔내마을에서 보내는 열 해")
	_row("Insert 또는 ₩  ·  농장 재배치","목록에서 고르고 빈 곳을 클릭하거나 방향키로 옮겨요. Space 추천, Enter 설치, R 기본 자리, U 되돌리기. 가구와 마감은 집 안에서 I를 눌러요.")
	_row("마침표(.)  ·  마당 꾸미기","대문과 돌길, 과수원 화단, 우물 옆 찻마루를 공사해요. 1~3으로 고르고 Enter로 견적과 결제를 확인해요. Tab으로 색상 변경, Space로 접거나 펴기, 평상 옆 C로 쉬기.")
	_row("여는 대괄호([)  ·  농장 사진","마당에서 시간을 멈추고 방향키와 휠로 구도를 맞춰요. Enter로 저장하고 돌아와요. Esc로 취소합니다. 사진은 게임 저장 폴더의 photos에 모여요.")
	_row("쉼표(,)  ·  환경 설정   /  빗금(/)  ·  성장 기록","화면과 소리, 흔들림, 마당의 시계 속도를 바꿔요. 빗금 키로 열두 가지 생활 기록과 제작 정보를 볼 수 있어요.")
	_row("마당에서 ]  ·  집과 장비 개량","1~9로 골라 필요한 연차와 재료를 확인한 뒤 Enter를 두 번 누르세요. 농기구는 마을 철물점에서 동력 장비까지 바꾸면 더 개량할 수 있어요.")
	_row("집 앞 Enter  ·  V 증축","방향키로 걷고 E로 TV와 조리대를 써요. M은 평면도예요. 너른 한옥은 왼쪽에 지하, 부엌채 한옥은 오른쪽에 2층 계단이 생겨요.")
	_row("일터와 숙련  ·  O → Tab","하루에 한 분야는 2점, 전체는 3점까지 올라요. 2년 차에는 마당에서 F1로 주특기를 골라요. 일터별로 8일씩 도우면 3년 차에 큰밭과 가게, 4년 차부터는 가공 일터를 인수할 수 있어요.")
	_row("마을에서 F4  ·  오전 9시~오후 6시","2년 차 봄부터 가입하고 주 1회 봉사해요. 사흘에 걸쳐 같은 이웃에게 인사하거나 한 일터에서 세 번 일하면 인맥이 늘어요. 봉사와 대화, 일손 돕기로 호감도를 쌓아 보세요.")
	_row("겨울 15~28일  ·  선거","3년 차부터 가입 84일, 재산 3만 원, 인맥 6, 호감도 38, 봉사 10회를 채워 출마해요. 현금과 집, 축사, 인수한 일터의 기본 가치를 합쳐 재산을 매겨요.")
	_row("31표 중 16표로 당선  ·  임기 2년","한 계절 동안 봉사를 쉬면 지지가 3표 줄어요. 낙선하면 이듬해 다시 도전해요. 이장은 마을 기금으로 계절마다 한 사업을 고를 수 있어요.")
	_section("산골 나들이")
	_row("솔내마을 공공시설 · M → Tab","지도에서 1~6으로 고르고 Enter를 누른 뒤 노란 길을 따라가세요. 입구에서 E로 창구를 열어요. 우체국·소방서·경찰서를 고르면 빨간 핀이 담당자의 현재 위치를 알려 줘요.")
	_row("집배원 수빈 · T로 소포 받기","오전 8시와 오후 2시에 우체국에서 배달을 시작해요. 놓친 소포는 우체국에서 찾을 수 있어요. 한 주에 한 번만 받아요.")
	_row("솔내병원 · 밤에도 진료","기력이 3 이하인 채 잠들면 이튿날 몸살로 기력이 18 줄어요. 병원에서 상처와 몸살을 치료하거나 무리하지 않고 하루 쉬세요. 진료비가 모자라면 하루 한 번 무료로 치료받을 수 있어요.")
	_row("장터 부엌과 풍물마당  ·  B", "정착 첫날과 닷새마다 오전 8시부터 오후 6시까지. 마을에서 M → 0 → Enter로 중앙시장 길을 찾으세요.")
	_row("솔내마을 중앙시장  ·  F 좌판", "장날에는 작물, 축산물, 산물을 20~29% 비싸게 팔아요. 제철 산물은 기본가의 10%가 더 붙어요.")
	_row("솔바람 카페  ·  오전 7시부터 밤 9시까지", "마을에서 다온 씨를 찾아보세요. 단호박·옥수수·백년산삼을 가져가면 차를 우려 줘요. 집에서 우린 차는 가방에 넣어 둘 수 있어요.")
	_row("산신당에 남겨진 쪽지", "뒷산 부근의 징검다리를 지나 깊은 산에서 산신당을 찾아보세요. 귀한 뿌리를 만나는 계절과 시간을 알려 줘요.")
	var island_title := "오늘 달숨섬으로 떠나요" if GameState.StreamFishing.island_day(_state.day) else "내일은 달숨섬 가는 날" if GameState.StreamFishing.island_day(_state.day+1) else "한 계절에 이틀, 달숨섬"
	_row(island_title, "매 계절 7일과 21일에는 바닷가 선착장에서 E를 누르고 섬을 골라요. 섬 동쪽에서 탄소 이상의 낚싯대에 고급 미끼를 달면 별꽃비단어를 만날 수 있어요.")
	_row("낚싯대와 미끼  ·  물가에서 R", "정착 8일째부터 탄소 낚싯대 1,800원, 29일째부터 명인 낚싯대 5,800원. 기본 미끼는 무료예요. 고급 미끼 세 개는 %d원이에요."%GameState.StreamFishing.BAIT_PRICE)
	_row("물가의 어구", "낚시터에서 R로 그물과 통발을 관리하세요. 그물은 3시간, 통발은 6시간 뒤에 설치한 물가에서 거둘 수 있어요.")
	_row("낚시 채비", "던지기 전 ← → 또는 Tab으로 바꿔요. 계곡은 찌와 견지, 저수지는 대와 찌, 바다는 릴찌와 원투가 있어요.")
	_row("루어와 배낚시", "저수지나 갯바위에서 루어를 던지고 Space를 짧게 두 번, 사이에 잠깐 쉬어 주세요. 바닷가 선착장에서 배를 타면 먼바다에서 낚시할 수 있어요.")
	_row("산길 장비", "뒷산과 산줄기, 광산에서 K로 환도·장창·각궁·쇠망치를 바꿔요. 광산의 봉인은 직접 열어야 설화 속 주인이 깨어납니다.")
	_row("계곡 낚시", "물가에서 E로 시작해요. Space로 던지고 찌가 잠기면 다시 눌러 낚아채세요. 누르고 있으면 릴이 감기고 손을 떼면 장력이 줄어요. S 느리게 · 던지기 전 Esc 취소")
	_row("황금 다람쥐", "가을에 맑거나 바람 부는 날 아침 6시부터 정오 전까지 북쪽 채집지에서 Q를 눌러 보세요. 다른 날 다시 찾아가면 조금씩 가까워집니다.")
	_row("머리 위 말풍선  ·  T", "노란 !는 지금 가능한 일이나 이벤트, 민트색 ?는 새 인사, …는 일상 대화예요. 가까이 다가가 하단의 키 안내를 확인하세요. 실내에서는 V로 방 이름을 볼 수 있어요.")
	_row("건물 안에서 일하기  ·  F", "공공기관과 식당, 가게, 학교 문 앞에서 F로 들어가세요. 창구에서 E를 누르고 세 가지 부탁을 도우면 품삯을 받아요. 하루 서로 다른 두 곳까지 일할 수 있어요.")
	_row("내 인연 찾기  ·  F2", "솔내마을에서 F2로 인연 수첩을 펴고, 초상화를 고른 뒤 6으로 길을 찾으세요. 가까이에서 T로 이야기합니다. 안부와 선물은 각각 하루 한 번이에요.")
	_row("마음에서 가족으로", "호감도 20과 60에 추억이 열려요. 40에 고백하고, 추억 두 편과 호감도 80, 나들이 세 번, 교제 56일을 채우면 청혼할 수 있어요. 혼례는 약혼 다음 날부터 선택합니다.")
	_row("마당 F4  ·  아침 일손", "첫 닭과 텃밭 네 칸을 돌봐요. 0으로 들고 있는 씨앗의 파종을 맡겨요. 가족이 먼저 돕고, 일손 품삯은 건당 65원씩 월말에 내요. Home 살림 장부에서 확인해요. 성인 자녀는 8이나 9로 사냥에 동행하거나 내일을 예약할 수 있어요.")
	_row("함께 사는 농장", "결혼 후 집에서 F2를 누르세요. 배우자와 하루 한 번 밭을 돌보거나 들나물을 찾고 쉴 수 있어요. 혼례 28일 뒤부터 첫째를, 첫째를 맞고 84일 뒤부터 둘째를 맞을 수 있어요.")
	_row("할머니 전화", "춘분·하지·추분·동지에 할머니가 제철 음식을 보내세요. Esc로 미루고 그날 안에 T로 다시 받아도 돼요.")
	_section("하루의 리듬")
	_row("솔내마을  ·  P 이동수단   M → P 나들이 지도", "마실택시로 공원까지 가거나 정류장에서 E로 버스를 타세요. X 하차, G 주유소 안내, L 배달 주문.")
	_row("문화거리와 실내체육관", "E 입장, Q 아래층, R 위층, T 체험. 탁구는 1층, 배드민턴은 2층, 볼링은 3층이에요. 당구장 2층엔 오목방도 있어요.")
	_row("N 나들이 · Space 놀이 · Esc 돌아오기","봄엔 바람개비, 여름엔 계곡 물장구, 가을엔 낙엽놀이, 눈 오는 겨울엔 눈사람을 만들어요. 여름과 겨울엔 F로 놀이를 바꿔요.")
	_row("집 앞 Y 툇마루 · V 집 증축", "Y로 툇마루에 앉고 Y / Esc로 일어나요. 시간은 그대로 흐르고 따로 보상은 없어요.")
	_paragraph("집 앞 휴식 지점에서 잠을 자고 다음 날 06:00에 일어납니다.")
	_paragraph("매일 02:00에는 자동으로 집에서 잠을 잡니다. 밭 갈기·벌목·채굴은 기력을, 전투·함정은 체력을, 기술은 마나를 소모합니다. 집 근처에서 C로 쉬면 기력·체력·마나가 조금 회복되고, 밖에서 쉬면 기력이 회복됩니다. 음식은 보관함에서 먹을 수 있어요.\n한 계절은 28일, 한 해는 112일이며 성장 일수와 금액은 게임 내 밸런스입니다.")

func _confirm_quit() -> void:
	if not _quit_confirm:
		_quit_confirm = true
		set_notice("한 번 더 누르면 현재 게임을 저장하고 종료합니다.")
		return
	_quit_confirm = false
	quit_requested.emit()

func _market() -> void:
	if _state.frontier:
		_section("동쪽 마을  ·  오늘의 시세")
		_paragraph("농장에서 F9로 소문과 시세를 확인해요. 마트에서 E → Tab을 눌러요. B로 오늘 입찰가를 보고 N으로 내일 새벽 경매에 맡겨요. 오일장 좌판은 농수산물에 20~29%를 더 쳐 줘요.")
		var forecast:Dictionary=_state.sale_prices()
		for id in forecast:
			if _state.item_count(id)>0:
				_row(_item_name(id), "보유 %d개    ·    개당 %d원"%[_state.item_count(id),forecast[id]])
		return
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
		panel.add_theme_stylebox_override("panel", _style(PANEL, EDGE, 5))
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_content.add_child(panel)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 7)
		panel.add_child(h)
		var labels := VBoxContainer.new()
		labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(labels)
		labels.add_child(_label("%s   ×%d" % [_item_name(id), count], 13, CREAM))
		labels.add_child(_label("단가 %d원" % int(prices[id]), 11, MUTED))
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
	set_notice("판매 완료: +%d원" % gain if gain > 0 else message)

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
	set_notice("전량 판매 완료: +%d원" % gain if gain > 0 else message)

func _workshop() -> void:
	_workshop_tasks()
	_section("대장간 공방  ·  농장 영구 강화")
	_paragraph("지하와 지상 각 99층. 입구에서 V를 열고 Tab으로 방면을 바꿔요. 광맥 위에서 E로 채굴합니다. 특별층은 하루에 전용 광맥 2곳 또는 1곳과 적 1마리를 해결하고 금빛 표식에서 E를 누르세요. 광맥은 다음 날 돌아와요.")
	for id in GameState.EQUIPMENT:
		var gear: Dictionary = GameState.EQUIPMENT[id]
		var parts := PackedStringArray()
		for key in gear.needs:
			parts.append("%s %d/%d" % [ITEMS[key], _state.item_count(key), gear.needs[key]])
		var owned: bool = _state.item_count(id) > 0
		var icon := _thumbnail("market_life",14,38) if id=="irrigator" else null
		_row(gear.title + "  ·  " + gear.effect, "항상 적용됩니다" if owned else "    ".join(parts), "사용 중" if owned else "제작", _forge.bind(id,_page_generation), _state.can_forge(id),icon)

func _workshop_tasks() -> void:
	var grade: int = _state.tool_grade
	var wood: int = _state.item_count("wood")
	var ready := false
	var details := "밭 앞에서 X로 같은 구역을 한 번에 돌봐요."
	if GameState.TOOL_UPGRADES.has(grade):
		var upgrade: Dictionary = GameState.TOOL_UPGRADES[grade]
		ready = _state.coins >= upgrade.price
		var parts := PackedStringArray(["%d원" % upgrade.price])
		for id in upgrade.needs:
			var stock: int = _state.item_count(id)
			ready = ready and stock>=upgrade.needs[id]
			parts.append("%s %d/%d" % [_item_name(id),stock,upgrade.needs[id]])
		details = "   ·   ".join(parts)
	_section("농가 공방  ·  재료 보유량 / 필요량")
	if _state.frontier:
		ready=false
		_paragraph("마을 철물점에서 농기구와 물조리개를 함께 개량해요. 직접 모은 재료를 가져가면 저렴해요. 현재 물조리개는 %d칸까지 줄 수 있어요."%_state.can_capacity())
	var tool_frame := 8+2*(grade-1)
	_row("농기구 %d단계  ·  %s와 %s" % [grade,_state.tool_label("hoe"),_state.tool_label("sickle")],details,
		("철물점 개량" if _state.frontier else "%d단계로 강화" % (grade+1)) if grade<3 else "최고 단계",
		_workshop_action.bind("tools",_page_generation),ready,_thumbnail("market_life",tool_frame,37),_thumbnail("market_life",tool_frame+1,37))
	var planted: int = _state.mushroom_day
	var days_left := maxi(0,planted+3-int(_state.day))
	var status := "버섯 심기"
	details = "목재 %d/2   ·   사흘 뒤 표고버섯 두 개를 거둬요." % wood
	var frame := 4
	if planted>0:
		frame = 5 if days_left>0 else 6
		status = "자라는 중" if days_left>0 else "수확하기"
		details = "%d일 뒤면 버섯을 딸 수 있어요." % days_left if days_left>0 else "표고버섯 두 개가 다 자랐어요."
	_row("표고버섯 원목  ·  표고버섯 %d개 보유" % _state.item_count("shiitake"),details,status,
		_workshop_action.bind("mushrooms",_page_generation),(wood>=2 and _state.day<=GameState.MAX_DAY-3) if planted==0 else days_left==0,_thumbnail("market_life",frame,40))
	var unlocked: bool = grade==3 and _state.item_count("irrigator")>0
	var active: bool = _state.auto_reap
	details = "아침마다 잘 익은 작물을 거둬 가방에 담아요." if unlocked else "농기구 3단계와 아래 공방의 구리 물길이 필요해요."
	_row("아침 자동 수확  ·  "+("켜짐" if active else "꺼짐"),details,
		("끄기" if active else "켜기") if unlocked else "준비 필요",
		_workshop_action.bind("reap",_page_generation),unlocked,_thumbnail("market_life",15,40,not unlocked))

func _workshop_action(action: String, generation: int) -> void:
	if not visible or _page!=6 or _page_generation!=generation: return
	var info := ""
	match action:
		"tools": info = _state.upgrade_tools()
		"mushrooms": info = _state.mushroom_action()
		"reap": info = _state.toggle_auto_reap()
		_: return
	_refresh_workshop(info)

func _forge(id: String, generation := -1) -> void:
	if not visible or _page!=6 or (generation!=-1 and _page_generation!=generation): return
	var info: String = _state.forge(id)
	_refresh_workshop(info)

func _refresh_workshop(info: String) -> void:
	var offset := _scroll.scroll_vertical
	_show_page(6)
	_scroll.set_deferred("scroll_vertical", offset)
	set_notice(info)
	toast_requested.emit(info)

func _seed_catalog() -> void:
	_section("보유한 씨앗 고르기" if _state.frontier else "씨앗 고르기 · 종자 장터")
	var selected: Dictionary = GameState.CROPS[_state.selected_crop]
	_paragraph("선택한 씨앗: %s · 씨앗 %d개" % [selected.label, _state.item_count(selected.seed)])
	if _state.frontier:
		_paragraph("동쪽 마을 마트에서 씨앗과 과수 묘목을 팔아요. I 가방에서 씨앗을 고르고 Enter로 바꿀 수 있어요.")
	elif _seed_shop_allowed:
		_paragraph("종자 장터에서는 상점 씨앗만 구입할 수 있어요. 야생 씨앗은 직접 채집해야 합니다.")
	else:
		_paragraph("어디서나 파종할 씨앗을 바꿀 수 있어요. 구매는 농장 종자 장터에서만 가능합니다.")
	_section("한 번 심고 여러 번 수확")
	_paragraph("수확한 자리에 물을 주면 다시 자라요. 퇴비는 한 번의 수확에만 쓰여요. 제철이 지나면 자라던 작물만 마지막으로 거둘 수 있어요.")
	for crop_id in GameState.CROPS:
		if GameState.CROPS[crop_id].has("harvests"):
			_seed_card(crop_id)
	_section("한 번 수확하는 작물")
	_paragraph("밭을 갈고 계절에 맞는 씨앗을 심은 뒤 물을 주세요. 숙련도가 오르면 더 빨리 자라며 매일 돌보면 날씨에 따라 풍작 보너스를 받아요.")
	for crop_id in GameState.CROPS:
		if not GameState.CROPS[crop_id].has("harvests"):
			_seed_card(crop_id)

func _seasons_text(seasons: Array) -> String:
	var names := PackedStringArray()
	for season in seasons:
		names.append(SEASONS.get(season, season))
	return "사계절" if names.size() == SEASONS.size() else "·".join(names)

func _seed_card(id: String) -> void:
	var crop: Dictionary = GameState.CROPS[id]
	var selected: bool = _state.selected_crop == id
	var plantable: bool = _state.can_plant(id)
	var stock: int = _state.item_count(crop.seed)
	var price: int = crop.seed_price
	var is_shop: bool = crop.source == "shop"
	var affordable: int = mini(99, mini(int(float(_state.coins) / price), GameState.MAX_ITEM_COUNT - stock)) if is_shop and price > 0 else 0
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _style(Color("#e2ead3") if selected else PANEL, JADE if selected else EDGE, 5))
	_content.add_child(panel)
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", 5)
	panel.add_child(lines)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	lines.add_child(h)
	var picture := _item_thumbnail(id, 45, not plantable)
	if picture != null:
		h.add_child(picture)
	else:
		var badge := ColorRect.new()
		badge.color = Color(str(crop.color))
		badge.custom_minimum_size = Vector2(5, 30)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(badge)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(labels)
	var title := _label("%s · 보유 %d개" % [crop.label, stock], 13, CREAM)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	labels.add_child(title)
	var cycle := "기본 %d일 · 수확 %d개" % [crop.grow_days, crop["yield"]]
	if crop.has("harvests"):
		cycle = "첫 수확 %d일 · 이후 %d일마다 · 최대 %d회" % [crop.grow_days, crop.regrow_days, crop.harvests]
	var detail := _label("제철 %s · %s · %s" % [_seasons_text(crop.seasons), "파종 가능" if plantable else "파종 불가", cycle], 11, MUTED if plantable else RED_CLAY)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	labels.add_child(detail)
	if crop.has("harvests"):
		for recipe in GameState.Kitchen.RECIPES.values():
			if recipe.needs.has(id):
				var pairing := _label("제철 요리  %s  ·  %s" % [recipe.label, _seasons_text(recipe.seasons)], 11, JADE)
				pairing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				labels.add_child(pairing)
				break
	var choose := _button("선택됨" if selected else "선택", Vector2(78, 30))
	choose.disabled = selected
	choose.pressed.connect(_choose_seed.bind(id))
	h.add_child(choose)
	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 7)
	lines.add_child(bottom)
	var origin := "상점 씨앗 %d원" % price if is_shop else ("채집 전용 · 야생 냉이" if id == "springbell" else "희귀 채집 전용 · 산더덕")
	var caption := _label("%s · 작물 판매가 %d원/개" % [origin, int(crop.price)], 11, GOLD if is_shop else JADE)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(caption)
	if _seed_shop_allowed and is_shop and not _state.frontier:
		var amount := SpinBox.new()
		amount.min_value = 1
		amount.max_value = maxi(1, affordable)
		amount.step = 1
		amount.value = 1
		amount.allow_greater = false
		amount.allow_lesser = false
		amount.editable = affordable > 0
		amount.custom_minimum_size = Vector2(89, 28)
		bottom.add_child(amount)
		var buy := _button("구매" if affordable > 0 else "구매 불가", Vector2(78, 28))
		buy.disabled = affordable <= 0
		buy.pressed.connect(_buy_seed.bind(id, amount))
		bottom.add_child(buy)
	if not is_shop:
		var where := "봄마다 들판의 냉이 채집지 2곳에서 하루 한 번씩 채집할 수 있어요." if id == "springbell" else "봄·가을 매주 1·4·7일에 산더덕 채집지에서 하루 한 번 채집할 수 있어요."
		var hint := _label(where, 10, MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lines.add_child(hint)

func _choose_seed(id: String) -> void:
	if not visible or _page != 7 or not GameState.CROPS.has(id):
		return
	if not _state.select_crop(id):
		return
	var offset := _scroll.scroll_vertical
	_show_page(7)
	_scroll.set_deferred("scroll_vertical", offset)
	var message := "%s 씨앗을 선택했습니다." % GameState.CROPS[id].label
	if not _state.can_plant(id):
		message += " 현재 계절에는 심을 수 없어요."
	set_notice(message)
	toast_requested.emit(message)

func _buy_seed(id: String, amount: SpinBox) -> void:
	if not visible or _page != 7 or not _seed_shop_allowed or not is_instance_valid(amount) or not amount.is_inside_tree() or not GameState.CROPS.has(id):
		return
	var crop: Dictionary = GameState.CROPS[id]
	if crop.source != "shop":
		return
	var before: int = _state.item_count(crop.seed)
	var info: String = _state.buy_seeds(id, int(amount.value))
	var gained: int = _state.item_count(crop.seed) - before
	var offset := _scroll.scroll_vertical
	_show_page(7)
	_scroll.set_deferred("scroll_vertical", offset)
	var message := "%s 씨앗 %d개 구매 완료! (-%d원)" % [crop.label, gained, gained * int(crop.seed_price)] if gained > 0 else info
	set_notice(message)
	toast_requested.emit(message)

func _kitchen() -> void:
	var in_season := GameState.Kitchen.recipe_ids(_state.day)
	_section("제철 밥상 · 요리 수첩  |  %s 요리 %d종" % [SEASONS[_state.season_name()], in_season.size()])
	_row("마을의 제철 밥상 소식", "재료가 있으면 2~3일 간격으로 추천해요. 같은 계절에는 같은 요리를 두 번 권하지 않아요.", "끄기" if _state.kitchen.enabled else "켜기", _toggle_meal_recommendations.bind(_page_generation))
	if not _state.kitchen.last_recommended.is_empty():
		var last: Dictionary = GameState.Kitchen.RECIPES[_state.kitchen.last_recommended]
		_paragraph("최근 소식 · " + last.tip)
	_paragraph("집 앞에서 수첩을 열면 보유 재료를 사용해 요리할 수 있어요." if not _kitchen_allowed else "집 앞 부엌 · 요리를 먹으면 기력과 체력, 마나가 회복됩니다.")
	_paragraph("장터 부엌  ·  정착 첫날과 오일장 08~18시. 마을에서 M → 0 → Enter로 중앙시장을 찾아가 B를 누르세요.")
	for id in in_season:
		var recipe: Dictionary = GameState.Kitchen.RECIPES[id]
		if id in GameState.Kitchen.MARKET_ART and not _state.kitchen.learned(id):
			_row(recipe.label,"장터에서 한 번 배우면 집에서도 사계절 내내 만들 수 있어요.","전수 전",Callable(),false,_item_thumbnail(id,42,true))
			continue
		var ingredients := PackedStringArray()
		for item in recipe.needs:
			ingredients.append("%s %d/%d" % [_item_name(item),_state.item_count(item),recipe.needs[item]])
		var details := "%s\n%s · 기력 +%d / 체력 +%d / 마나 +%d" % [recipe.tip, ", ".join(ingredients), recipe.stamina, recipe.health, recipe.mana]
		var brew := "한 번 더 확인" if id == "cook_ginseng_tea" and _rare_tea_confirm else "차 우리기" if id.ends_with("_tea") else "요리하기"
		_row(recipe.label, details, brew, _cook_one.bind(str(id), _page_generation), _kitchen_allowed and _state.can_cook_meal(id), _item_thumbnail(id,42) if id in GameState.Kitchen.MARKET_ART else null)
	_section("요리 발견 기록  %d / %d" % [_state.kitchen.discovered().size(), GameState.Kitchen.RECIPES.size()])
	for id in GameState.Kitchen.RECIPES:
		var recipe: Dictionary = GameState.Kitchen.RECIPES[id]
		var needs := PackedStringArray()
		for item in recipe.needs:
			needs.append("%s ×%d" % [_item_name(item), recipe.needs[item]])
		_row(recipe.label, "%s  |  %s" % [_seasons_text(recipe.seasons), ", ".join(needs)], "발견" if id in _state.kitchen.discovered() else "미발견")
	_section("물고기 도감  %d / %d" % [_state.fishing.discovered().size(), GameState.StreamFishing.FISH.size()])
	_paragraph("물가에서 E로 입장 · Space로 던지기와 낚아채기 · 누르고 감기 · 장력이 높으면 손 떼기 · S 느리게 · 던지기 전 Esc 취소. 하루 %d회 중 %d회 남았어요." % [GameState.StreamFishing.MAX_ATTEMPTS, _state.fishing.remaining(_state.day)])
	for id in GameState.StreamFishing.FISH:
		var fish: Dictionary = GameState.StreamFishing.FISH[id]
		var skies := PackedStringArray()
		for weather in fish.weather:
			skies.append(WEATHER.get(weather, weather))
		var hours := PackedStringArray()
		for interval in fish.hours:
			hours.append("%02d시~%02d시" % [floori(interval[0]/60.0), floori(interval[1]/60.0)])
		var discovered: bool = id in _state.fishing.discovered()
		_row(fish.label+" · "+GameState.StreamFishing.SPOTS[GameState.StreamFishing.habitat(id)], "%s  |  %s  |  %s  |  판매가 %d원" % [_seasons_text(fish.seasons), "·".join(skies), ", ".join(hours), fish.price], ("발견 · 보유 %d" % _state.item_count(id)) if discovered else "미발견", Callable(), true, _item_thumbnail(id, 42, not discovered))

func _cook_one(id: String, generation: int) -> void:
	if not visible or _page != 8 or generation != _page_generation or not _kitchen_allowed:
		return
	if id == "cook_ginseng_tea" and not _rare_tea_confirm and _state.can_cook_meal(id):
		var previous := _scroll.scroll_vertical
		_show_page(8, true)
		_scroll.set_deferred("scroll_vertical",previous)
		set_notice("백년산삼 한 뿌리를 모두 써요. 차를 우리려면 한 번 더 눌러 주세요.")
		return
	var message: String = _state.cook_meal(id)
	var offset := _scroll.scroll_vertical
	_show_page(8)
	_scroll.set_deferred("scroll_vertical", offset)
	set_notice(message)
	toast_requested.emit(message)

func _toggle_meal_recommendations(generation: int) -> void:
	if visible and _page == 8 and generation == _page_generation:
		_state.kitchen.enabled = not _state.kitchen.enabled
		_show_page(8)
