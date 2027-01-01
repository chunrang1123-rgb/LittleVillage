extends Control
## Inventory, basket and tools are views of the same farm and belt.
signal closed
signal changed(note: String)
const State = preload("res://scripts/game_state.gd")
const Book = preload("res://scripts/farm_book.gd")
const Belt = preload("res://scripts/toolbelt.gd")
const Glyphs = preload("res://scripts/toolbelt_view.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const TABS := ["가방", "수확 바구니", "도구함"]
const COLS := 6
const PAGE := 18
const CLOSE := Rect2(523,24,80,30)
const PREV := Rect2(34,272,68,26)
const NEXT := Rect2(292,272,68,26)
const USE := Rect2(390,259,198,32)
const CONFIRM := Rect2(390,259,94,32)
const CANCEL := Rect2(492,259,96,32)
const JADE := Color("#31674f")
const PINE := Color("#1e4139")
const CREAM := Color("#fff5d9")
const HONEY := Color("#f3cd7f")
const INK := Color("#3a3326")
const DUST := Color("#706047")
const RIM := Color("#c9b387")
const Trade=preload("res://scripts/village_trade.gd")
const SUPPLIES := {"fruit_sapling":1,"wood":0,"sapling":1,"feed":2,"compost":3,"manure":3,"milk":4,"goat_milk":4,
	"egg":5,"duck_egg":5,"silkie_egg":5,"pheasant_egg":5,"wool":6,"angora_wool":6,"alpaca_fiber":6,
	"rice_ball":8,"redbean_porridge":9,"truffle":11,"copper":12,"iron":13,"quartz":14,"prism":15}
const TOOL_TIPS := {
	"hand":"주변 사물과 상호작용해요.", "seed":"가방에서 고른 씨앗을 심어요.", "water":"마른 밭에 물을 줘요.",
	"sickle":"다 익은 작물을 수확해요.", "feed":"배고픈 가축을 먹여요.", "collect":"축사에서 생산물을 거둬요.",
	"axe":"다 자란 나무를 베어요.", "sapling":"임업 구역에 묘목을 심어요.", "fertilizer":"밭에 퇴비를 뿌려요.",
	"pickaxe":"광산의 광맥을 캐요.", "mill":"당근으로 사료를 만들어요.", "compost":"가축 분뇨를 퇴비로 바꿔요.",
	"build":"농장의 시설을 손봐요.", "hoe":"씨 뿌릴 땅을 갈아요.", "milk_pail":"가축의 젖을 짜서 받아요.",
	"shears":"양과 토끼 등의 털을 깎아요.", "egg_basket":"닭장에서 알을 거둬요.", "saw":"벌목할 때 목재를 더 얻어요.",
	"basket":"산나물을 채집할 때 써요.", "rod":"물가에서 낚시를 시작해요.", "shovel":"흙을 파서 땅을 손질해요.",
	"knife":"작은 작물을 거둘 때 써요.", "woodpack":"임업 구역에서 목재를 나를 때 써요.", "grain_scoop":"사료를 덜어 가축을 먹여요."}
const USES := {"wood":"집과 축사를 늘릴 때 써요.", "feed":"축사에서 가축을 먹일 수 있어요.",
	"manure":"퇴비통에 넣어 퇴비를 만들어요.", "compost":"작물이 자라는 밭에 뿌려요.", "sapling":"임업 구역에 심어 나무를 길러요.",
	"iron":"한옥 증축과 공방 제작에 써요.", "copper":"공방에서 물길과 톱을 만들어요.",
	"quartz":"공방에서 사료 분쇄기를 만들어요.", "prism":"공방에서 무지개 곡괭이를 만들어요."}
var tab := 0
var selected := 0
var _farm: State
var _belt: Belt
var _book: Book
var _path := Belt.DEFAULT_PATH
var _ids: Array[String] = []
var _prices: Dictionary
var _foods: Dictionary
var _seeds := {}
var _animal := {"milk":true}
var _glyphs := Glyphs.new()
var _font := SystemFont.new()
var _hover := Vector2(-1,-1)
var _pending := ""
var _notice := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo"])
	_font.allow_system_fallback = true
	add_child(_glyphs)
	_glyphs.hide()
	for key in State.CROPS: _seeds[State.CROPS[key].seed] = key
	for spec in State.LIVESTOCK.values(): _animal[spec.product] = true
	hide()

func open_pack(farm: State, belt: Belt, book: Book, path: String = Belt.DEFAULT_PATH) -> void:
	_farm = farm
	_belt = belt
	_book = book
	_path = path
	_prices = farm.sale_prices()
	_foods = farm.food_catalog()
	_hover = Vector2(-1,-1)
	_switch(0)
	show()

func close_view() -> void:
	if not visible: return
	hide()
	_pending = ""
	_farm = null
	_book = null
	_belt = null
	closed.emit()

func _harvest(id: String) -> bool:
	return id=="river_shell" or id in State.FRUIT_PRICES or id in State.TrailFood.ITEMS or id in State.CROPS or id in State.SPECIAL_CROPS or id in _animal or id in State.StreamFishing.FISH or id in ["wood","sapling","manure","shiitake","truffle"]

func _switch(which: int) -> void:
	tab = posmod(which,3)
	selected = 0
	_notice = ""
	_refresh()

func _refresh() -> void:
	_pending = ""
	_ids.clear()
	if tab == 2:
		for id in Belt.TOOL_IDS:
			if not id.is_empty(): _ids.append(id)
	else:
		for id in _farm.snapshot().inventory:
			if _farm.item_count(id)>0 and (tab==0 or _harvest(id)): _ids.append(id)
	selected = clampi(selected,0,maxi(0,_ids.size()-1))
	queue_redraw()

func _id() -> String:
	return _ids[selected] if selected>=0 and selected<_ids.size() else ""

func _name(id: String) -> String:
	if tab==2: return _tool_label(id)
	if id=="shiitake": return "표고버섯"
	if State.EQUIPMENT.has(id): return State.EQUIPMENT[id].title
	return _book._item_name(id)

func _tool_label(id: String) -> String:
	return _farm.call("tool_label",id) if _farm.has_method("tool_label") else Belt.name_for(id)

func _category(id: String) -> String:
	if id=="river_shell":return "잠수 채집물"
	if tab==2: return "작업 도구"
	if id in State.FRUIT_PRICES or id=="fruit_sapling":return "과수원"
	if id in _seeds: return "씨앗"
	if id in State.CROPS: return "작물"
	if id in State.SPECIAL_CROPS: return "특수 작물"
	if id in State.TrailFood.ITEMS: return "산의 보물" if State.TrailFood.frame(id)>=8 else "산에서 채집"
	if id in State.StreamFishing.FISH: return "바닷물고기" if State.StreamFishing.habitat(id) in ["boat","rocks","island","coast"] else "민물고기"
	if id in _animal: return "축산물"
	if id in ["wood","sapling","shiitake"]: return "임산물"
	if id in State.EQUIPMENT: return "공방 장비"
	if id in State.Expedition.DEEP_ITEMS or id in ["copper","iron","quartz","prism"]: return "광물"
	if id in State.Kitchen.TEA_ART: return "차"
	if id in State.Kitchen.MARKET_ART: return "장터 음식"
	return "음식" if id in _foods else "농장 재료"

func _slot() -> String:
	return "%s줄 %d번" % ["A" if _belt.active_row==0 else "B",(_belt.selected_index+1)%10]

func _helpful(id: String) -> bool:
	var food: Dictionary = _foods[id]
	var v := _farm.vitals
	return (food.stamina>0 and v.stamina<v.max_stamina) or (food.health>0 and v.health<v.max_health) or (food.mana>0 and v.mana<v.max_mana)

func _action(id: String) -> String:
	if tab==2:
		if id=="saw" and _farm.item_count(id)==0: return ""
		return "" if _belt.selected_tool()==id else _slot()+"에 넣기"
	if _farm.item_count(id)==0: return ""
	if id in _seeds and _farm.selected_crop!=_seeds[id]: return "심을 씨앗 선택"
	if id in _foods and _helpful(id): return "한 잔 마시기" if id in State.Kitchen.TEA_ART else "한 개 먹기"
	return ""

func _use(confirm := false) -> void:
	if not visible or _ids.is_empty(): return
	var id := _id()
	if _action(id).is_empty():
		_refresh()
		return
	var note := ""
	if tab==2:
		var old := _belt.selected_tool()
		if not _belt.assign(_belt.active_row,_belt.selected_index,id): return
		if not _belt.save_layout(_path):
			_belt.assign(_belt.active_row,_belt.selected_index,old)
			_notice = "도구 배치를 저장하지 못해 이전 배치로 돌렸어요."
			queue_redraw()
			return
		note = "%s에 %s 배치 완료" % [_slot(),_name(id)]
	elif id in _seeds:
		if not _farm.select_crop(_seeds[id]): return
		note = "%s 선택 완료" % _name(id)
		if not _farm.can_plant(_seeds[id]): note += "  ·  지금은 심을 수 없는 계절이에요."
	elif id in _foods:
		if not confirm or _pending!=id:
			_pending = id
			var prompt := "한 잔을 마실까요?" if id in State.Kitchen.TEA_ART else "한 개를 먹을까요?"
			_notice = "%s %s   Enter 확인  ·  Esc 취소" % [_name(id), prompt]
			queue_redraw()
			return
		note = _farm.eat_food(id)
	_notice = note
	_refresh()
	changed.emit(note)

func _select(index: int) -> void:
	_pending = ""
	_notice = ""
	selected = clampi(index,0,maxi(0,_ids.size()-1))
	queue_redraw()

func _page() -> int:
	return floori(float(selected)/PAGE)

func _pages() -> int:
	return maxi(1,ceili(float(_ids.size())/PAGE))

func _turn(step: int) -> void:
	_select(posmod(_page()+step,_pages())*PAGE)

func _cell(index: int) -> Rect2:
	return Rect2(34+(index%COLS)*55,77+floori(float(index)/COLS)*62,51,57)

func _tab_rect(i: int) -> Rect2:
	return Rect2(147+114*i,24,108,30)

func _click(p: Vector2) -> void:
	if CLOSE.has_point(p): close_view()
	elif PREV.has_point(p): _turn(-1)
	elif NEXT.has_point(p): _turn(1)
	elif not _pending.is_empty():
		if CONFIRM.has_point(p): _use(true)
		elif CANCEL.has_point(p): _select(selected)
	elif USE.has_point(p): _use()
	for i in range(3):
		if _tab_rect(i).has_point(p): _switch(i)
	for i in range(PAGE):
		var index := _page()*PAGE+i
		if index<_ids.size() and _cell(i).has_point(p): _select(index)

func _input(event: InputEvent) -> void:
	if not visible: return
	get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion:
		_hover = event.position
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				if not event.double_click: _click(event.position)
			MOUSE_BUTTON_WHEEL_DOWN: _turn(1)
			MOUSE_BUTTON_WHEEL_UP: _turn(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		match key:
			KEY_I: close_view()
			KEY_ESCAPE:
				if _pending.is_empty(): close_view()
				else: _select(selected)
			KEY_TAB: _switch(tab+(-1 if event.shift_pressed else 1))
			KEY_LEFT,KEY_A: _select(selected-1)
			KEY_RIGHT,KEY_D: _select(selected+1)
			KEY_UP,KEY_W: _select(selected-COLS)
			KEY_DOWN,KEY_S: _select(selected+COLS)
			KEY_Q,KEY_PAGEUP: _turn(-1)
			KEY_E,KEY_PAGEDOWN: _turn(1)
			KEY_ENTER,KEY_KP_ENTER: _use(not _pending.is_empty())
			_:
				if tab==2 and key>=KEY_0 and key<=KEY_9:
					_belt.select(posmod(key-KEY_1,10))
					_select(selected)

func _box(b: Rect2, fill: Color, line: Color, radius := 7, stroke := 1) -> void:
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.border_color = line
	skin.set_corner_radius_all(radius)
	skin.set_border_width_all(stroke)
	draw_style_box(skin,b)

func _text(value: String, b: Rect2, pixels: int, tint: Color, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	while pixels>10 and _font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,pixels).x>b.size.x:
		pixels -= 1
	var baseline := roundf(b.get_center().y+(_font.get_ascent(pixels)-_font.get_descent(pixels))*0.5)
	draw_string(_font,Vector2(b.position.x,baseline),value,align,b.size.x,pixels,tint)

func _button(b: Rect2, text: String, on := false, disabled := false) -> void:
	var over := b.has_point(_hover) and not disabled
	var fill := Color("#e3d6b9") if disabled else (HONEY if on or over else JADE)
	_box(b,fill,RIM if disabled or on or over else PINE)
	_text(text,b,12,DUST if disabled else (INK if on or over else CREAM))

func _picture(id: String, b: Rect2) -> void:
	if id=="river_shell":
		Book.Shell.icon(self,b)
		return
	if id in ["onion","onion_seed"]:
		Book.Onion.icon(self,id,b)
		return
	if id in State.Expedition.DEEP_ITEMS:
		Book.ore_icon(self,id,b)
		return
	var index := -1
	var sheet := "supplies"
	if tab!=2 and id in State.FRUIT_PRICES:
		Trade.fruit(self,id,b)
		return
	if tab==2:
		index = Belt.art_index(id)
		sheet = "implements"
		if id in ["hoe","sickle"]:
			sheet="market_life"
			index+=8+(_farm.tool_grade-1)*2
		if index<0:
			var factor := b.size.x/24.0
			draw_set_transform(b.get_center(),0.0,Vector2.ONE*factor)
			_glyphs._icon(id,Vector2(-10,-8),self)
			draw_set_transform(Vector2.ZERO)
			return
	elif id in _seeds or id in State.CROPS or id in State.SPECIAL_CROPS:
		sheet = "crops"
		index = Book.CROP_ART.find(_seeds.get(id,"carrot" if id in State.SPECIAL_CROPS else id))
	elif id in State.Kitchen.MARKET_ART:
		sheet="jangteo"
		index=State.Kitchen.MARKET_ART[id]
	elif id in State.Kitchen.TEA_ART:
		sheet="cafe"
		index=State.Kitchen.TEA_ART[id]
	elif id in State.TrailFood.ITEMS:
		sheet="wildfoods"
		index=State.TrailFood.frame(id)
	elif id in Art.OFFSHORE:
		sheet="bluebay"
		index=Art.OFFSHORE.find(id)
	elif id in Art.CATCHES:
		sheet="catches"
		index=Art.CATCHES.find(id)
	elif id in State.StreamFishing.FISH:
		sheet = "fishes"
		index = Book.FISH_ART.find(id)
	elif id in ["shiitake","truffle"]:
		sheet = "market_life"
		index = 2
	elif id in ["saw","prism_pick"]:
		sheet = "implements"
		index = 4 if id=="saw" else 13
	elif id=="redbean_porridge" or id.ends_with("_pancake"):
		sheet="bapsang"
		index=15 if id=="redbean_porridge" else 11
	else: index = SUPPLIES.get(id,9 if id in _foods else 10)
	if not Art.sprite(self,sheet,index,b):
		_text(_name(id).left(2),b,12,DUST)
	if tab!=2 and id in _seeds:
		var patch := Rect2(b.position+Vector2(-2,0),Vector2(19,13))
		_box(patch,JADE,PINE,4)
		_text("씨",patch,10,CREAM)

func _draw_cell(i: int) -> void:
	var b := _cell(i)
	var n := _page()*PAGE+i
	var over := b.has_point(_hover)
	if n>=_ids.size():
		_box(b,Color("#e8d9ba"),Color("#d4c19b"))
		draw_circle(b.get_center(),2,Color("#ceba94"))
		return
	var id := _ids[n]
	_box(b,Color("#fff3cc") if n==selected else Color("#f9eed6"),JADE if n==selected else (Color("#bf8a35") if over else RIM),7,2 if n==selected or over else 1)
	_picture(id,Rect2(b.position+Vector2(8,4),Vector2(35,35)))
	var caption := ""
	if tab==2:
		caption = Belt.name_for(id)
		if id==_belt.selected_tool(): draw_circle(b.position+Vector2(43,8),3.4,JADE)
	else: caption = "×%d" % _farm.item_count(id)
	_text(caption,Rect2(b.position+Vector2(2,39),Vector2(47,16)),11,JADE if n==selected else INK)

func _details(id: String) -> void:
	_box(Rect2(375,74,228,229),Color("#fcf1d9"),RIM,9)
	if id.is_empty():
		Art.sprite(self,"implements",8,Rect2(451,105,76,71),Color(1,1,1,0.65))
		_text("아직 비어 있어요",Rect2(383,184,212,24),15,PINE)
		_text("수확한 물건이 여기에 모여요." if tab==1 else "얻은 물건은 가방에 담겨요.",Rect2(383,209,212,24),11,DUST)
		return
	draw_circle(Vector2(489,115),33,Color("#efdeb8"))
	_picture(id,Rect2(460,84,58,58))
	_text(_name(id),Rect2(382,149,214,23),17,INK)
	var title := _category(id)
	if tab!=2: title += "   ·   보유 %d개" % _farm.item_count(id)
	_text(title,Rect2(385,172,208,18),11,JADE)
	draw_line(Vector2(398,196),Vector2(580,196),RIM,1)
	var line := ""
	var info := ""
	var label := ("마을 마트에서 판매" if _farm.frontier else "판매소에서 판매 가능") if id in _prices else "보관 중"
	if tab==2:
		line = _slot()+"   ·   "+_tool_label(_belt.selected_tool())
		info = TOOL_TIPS.get(id,"작업에 맞춰 도구를 고르세요.")
		label = "현재 장착 중"
		if id=="saw" and _farm.item_count(id)==0:
			label = "마을 철물점 또는 공방" if _farm.frontier else "공방에서 제작 후 사용"
			line = "철 2개   ·   구리 1개   ·   목재 2개"
	elif id in _seeds:
		var crop: Dictionary = State.CROPS[_seeds[id]]
		var seasons := PackedStringArray()
		for s in crop.seasons: seasons.append(Book.SEASONS[s])
		line = "·".join(seasons)+"   /   %d일 후 첫 수확" % crop.grow_days
		info = ("상점 %d원" % crop.seed_price if crop.seed_price>0 else "채집 전용")+"   ·   수확물 %d원" % crop.price
		label = "선택 중" if _farm.can_plant(_seeds[id]) else "선택 중 · 제철에 심어요"
	else:
		line = "개당 %d원   ·   총 %d원" % [_prices[id],_prices[id]*_farm.item_count(id)] if id in _prices else "판매 불가"
		if id in _foods:
			var food: Dictionary = _foods[id]
			info = "기력 +%d   체력 +%d   마나 +%d" % [food.stamina,food.health,food.mana]
			label = "지금은 회복할 필요가 없어요"
		elif id in State.EQUIPMENT: info = State.EQUIPMENT[id].effect
		elif id in State.Expedition.DEEP_ITEMS: info = Book.ore_source(id)
		elif _farm.frontier and id=="fruit_sapling":
			line="과수원을 가꾸는 어린 나무예요."
			info="마을 마트에서 더 살 수 있어요."
		else: info = USES.get(id,("마을 마트에서 골라 팔아요." if _farm.frontier else "판매소에서 수량을 골라 팔아요.") if id in _prices else "가방에 잘 보관해 두세요.")
	_text(line,Rect2(383,200,212,22),12,INK)
	_text(info,Rect2(383,223,212,22),11,DUST)
	var action := _action(id)
	if not _pending.is_empty():
		_button(CONFIRM,"마시기 확인" if id in State.Kitchen.TEA_ART else "먹기 확인")
		_button(CANCEL,"취소",true)
	else: _button(USE,action+"    Enter" if not action.is_empty() else label,false,action.is_empty())

func _draw() -> void:
	if _farm==null: return
	draw_rect(Rect2(0,0,640,360),Color("#0c242abb"))
	_box(Rect2(16,12,608,336),Color("#efe2c6"),RIM,12,2)
	_box(Rect2(21,17,598,45),PINE,JADE,9)
	draw_rect(Rect2(36,29,3,21),HONEY)
	_text("내 살림",Rect2(47,23,90,31),19,CREAM,HORIZONTAL_ALIGNMENT_LEFT)
	for i in range(3): _button(_tab_rect(i),TABS[i],i==tab)
	_button(CLOSE,"닫기  I")
	for i in range(PAGE): _draw_cell(i)
	_button(PREV,"Q 이전",false,_pages()<=1)
	_button(NEXT,"다음 E",false,_pages()<=1)
	_text("%d종   ·   %d / %d쪽" % [_ids.size(),_page()+1,_pages()],Rect2(103,272,187,26),12,DUST)
	_details(_id())
	var controls := "방향키 선택    ·    Tab 분류    ·    Q/E 쪽 넘기기    ·    I/Esc 닫기"
	if tab==2: controls = "방향키 선택    ·    1~0 장착 칸 선택    ·    Tab 분류    ·    I/Esc 닫기"
	_text(_notice if not _notice.is_empty() else controls,Rect2(27,311,586,28),12,JADE if not _notice.is_empty() else DUST)
