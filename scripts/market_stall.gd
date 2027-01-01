extends Control
## Direct sales on market days. Prices and all stock mutations belong to the farm.
signal closed
signal changed(note: String)

const Art = preload("res://scripts/minhwa_art.gd")
const Book = preload("res://scripts/farm_book.gd")
const Trade=preload("res://scripts/village_trade.gd")
const INK := Color("#362a20")
const PINE := Color("#243f37")
const JADE := Color("#30634e")
const GOLD := Color("#ffdb8b")
const PAPER := Color("#f4e8ce")
const IVORY := Color("#fff8e7")
const OCHRE := Color("#89542c")
const MUTED := Color("#65573f")
const RIM := Color("#cbb48f")
const SKY := Color("#ccdfd1")
const PAGE := 5
const CLOSE := Rect2(535,23,72,25)
const PREV := Rect2(33,268,80,24)
const NEXT := Rect2(228,268,80,24)
const MINUS := Rect2(333,195,32,24)
const PLUS := Rect2(446,195,32,24)
const ONE := Rect2(485,195,53,24)
const ALL := Rect2(545,195,60,24)
const SELL := Rect2(494,264,111,29)
const CONFIRM := Rect2(333,264,150,29)
const NEIGHBORS := ["마을 이장님","해변지기","계곡 안내인","댐 관리인","산지기","산악 안내인","텃밭 이웃","고원 농부","초원지기"]
const TALKS := ["좋은 자리를 잡았구먼.","바다에서 막 왔어요.","계곡 가는 길에 들렀어요.","오늘은 장이 북적이네요.","산에서 바로 내려왔지.","좋은 물건이 많군요.","한 바퀴 돌고 다시 왔어요.","우리 밭에도 놀러 와요.","장 보러 일찍 나왔어요."]
const GOODS := {"wood":0,"sapling":1,"feed":2,"compost":3,"milk":4,"goat_milk":4,"egg":5,
	"duck_egg":5,"silkie_egg":5,"pheasant_egg":5,"wool":6,"angora_wool":6,"alpaca_fiber":6,
	"feather":7,"rice_ball":8,"barley":9,"herbs":11,"copper":12,"iron":13,"quartz":14,"prism":15}

var _farm
var _book
var _base: Dictionary
var _prices: Dictionary
var _goods: Array[String] = []
var _index := 0
var quantity := 1
var pending := false
var _yes := false
var _quote := {}
var _notice := ""
var _font := SystemFont.new()
var _skins := {}

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback = true

func open_stall(farm,book) -> void:
	_farm = farm
	_book = book
	_index = 0
	_refresh()
	show()
	queue_redraw()

func close_view() -> void:
	if not visible: return
	hide()
	_farm = null
	_book = null
	_goods.clear()
	_quote.clear()
	pending = false
	closed.emit()

func selected_id() -> String:
	return "" if _goods.is_empty() else _goods[_index]

func _name(id: String) -> String:
	var label: String = _book._item_name(id)
	if id=="shiitake" and label==id: return "표고버섯"
	return label

func _refresh() -> void:
	_base = _farm.sale_prices()
	_prices = _farm.stall_prices()
	_goods.clear()
	for id in _prices:
		if _farm.item_count(id)>0 and _base.has(id): _goods.append(id)
	_cancel()
	_select(_index)

func _select(index: int) -> void:
	if pending: return
	_index = clampi(index,0,maxi(0,_goods.size()-1))
	quantity = 1
	_notice = ""
	queue_redraw()

func _amount(value: int) -> void:
	if pending or _goods.is_empty(): return
	quantity = clampi(value,1,maxi(1,_farm.item_count(selected_id())))
	_notice = ""
	queue_redraw()

func _cancel() -> void:
	pending = false
	_yes = false
	_quote.clear()
	queue_redraw()

# Compare the actual offer again at confirmation. If stock changed, let the
# player inspect a new quote instead of reducing the order behind their back.
func _offer() -> Dictionary:
	var id := selected_id()
	if id.is_empty(): return {}
	var unit := int(_farm.stall_prices().get(id,0))
	var count: int = _farm.item_count(id)
	if quantity<1 or count<quantity or unit<=0 or unit!=_prices[id]: return {}
	return {"day":_farm.day,"id":id,"stock":count,"qty":quantity,"unit":unit}

func _expired() -> void:
	_refresh()
	_notice = "장날이나 수량이 달라졌어요. 다시 골라 주세요."

func _sell() -> void:
	if pending or _goods.is_empty(): return
	_quote = _offer()
	if _quote.is_empty():
		_expired()
		return
	pending = true
	_yes = false
	_notice = ""
	queue_redraw()

func _confirm() -> void:
	if not pending: return
	if _offer()!=_quote:
		_expired()
		return
	var id := selected_id()
	var before: int = _farm.coins
	var note: String = _farm.stall_sell(id,quantity)
	var sold: bool = _farm.coins>before
	_refresh()
	_notice = note
	if sold: changed.emit(note)

func _page() -> int:
	return floori(float(_index)/PAGE)

func _pages() -> int:
	return ceili(float(_goods.size())/PAGE)

func _turn(dir: int) -> void:
	if _page()+dir<0 or _page()+dir>=_pages(): return
	_select(_index+PAGE*dir)

func _key(code: int) -> void:
	if code==KEY_ESCAPE:
		if pending: _cancel()
		else: close_view()
		return
	if pending:
		match code:
			KEY_LEFT,KEY_A: _yes = true
			KEY_RIGHT,KEY_D: _yes = false
			KEY_TAB: _yes = not _yes
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if _yes: _confirm()
				else: _cancel()
		queue_redraw()
		return
	match code:
		KEY_UP,KEY_W: _select(_index-1)
		KEY_DOWN,KEY_S: _select(_index+1)
		KEY_LEFT,KEY_A: _amount(quantity-1)
		KEY_RIGHT,KEY_D: _amount(quantity+1)
		KEY_HOME: _amount(1)
		KEY_END:
			if not _goods.is_empty(): _amount(_farm.item_count(selected_id()))
		KEY_PAGEUP: _turn(-1)
		KEY_PAGEDOWN: _turn(1)
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: _sell()

func _row(i: int) -> Rect2:
	return Rect2(33,89+35*i,275,32)

func _click(at: Vector2) -> void:
	if CLOSE.has_point(at):
		close_view()
		return
	if pending:
		if CONFIRM.has_point(at): _confirm()
		elif SELL.has_point(at): _cancel()
		return
	if _goods.is_empty(): return
	for row in range(PAGE):
		var i := _page()*PAGE+row
		if i<_goods.size() and _row(row).has_point(at):
			_select(i)
			return
	if PREV.has_point(at): _turn(-1)
	elif NEXT.has_point(at): _turn(1)
	elif MINUS.has_point(at): _amount(quantity-1)
	elif PLUS.has_point(at): _amount(quantity+1)
	elif ONE.has_point(at): _amount(1)
	elif ALL.has_point(at): _amount(_farm.item_count(selected_id()))
	elif SELL.has_point(at): _sell()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_key(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed: return
		match event.button_index:
			MOUSE_BUTTON_LEFT: _click(get_global_transform_with_canvas().affine_inverse()*event.position)
			MOUSE_BUTTON_WHEEL_UP: _select(_index-1)
			MOUSE_BUTTON_WHEEL_DOWN: _select(_index+1)

func _card(rect: Rect2,fill: Color,edge: Color,radius:=6) -> void:
	var key := [fill,edge,radius]
	if not _skins.has(key):
		var skin := StyleBoxFlat.new()
		skin.bg_color = fill
		skin.border_color = edge
		skin.set_corner_radius_all(radius)
		skin.set_border_width_all(1)
		_skins[key] = skin
	draw_style_box(_skins[key],rect)

func _text(s: String, x: float, y: float, w: float, px: int, tint:=INK, align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _button(rect: Rect2, label: String, active:=false, disabled:=false) -> void:
	_card(rect,JADE if active else (PAPER if disabled else IVORY),PINE if active else RIM)
	_text(label,rect.position.x,rect.get_center().y+4,rect.size.x,12,IVORY if active else (MUTED if disabled else INK),HORIZONTAL_ALIGNMENT_CENTER)

func _goods_icon(id: String, rect: Rect2) -> void:
	if id=="river_shell":
		Book.Shell.icon(self,rect)
		return
	if id in Trade.State.TrailFood.ITEMS and Art.sprite(self,"wildfoods",Trade.State.TrailFood.frame(id),rect):return
	if id in Trade.State.FRUIT_PRICES:
		Trade.fruit(self,id,rect)
		return
	if id in ["truffle","shiitake"] and Art.sprite(self,"market_life",2,rect): return
	if id=="onion":
		Book.Onion.icon(self,id,rect)
		return
	if Book.CROP_ART.has(id) and Art.sprite(self,"crops",Book.CROP_ART.find(id),rect): return
	if id in Art.OFFSHORE and Art.sprite(self,"bluebay",Art.OFFSHORE.find(id),rect):return
	if id in Art.CATCHES and Art.sprite(self,"catches",Art.CATCHES.find(id),rect):return
	if Book.FISH_ART.has(id) and Art.sprite(self,"fishes",Book.FISH_ART.find(id),rect): return
	if Art.sprite(self,"supplies",GOODS.get(id,10),rect): return
	Art.sprite(self,"market_life",3,rect)

func _draw_counter() -> void:
	_card(Rect2(329,71,280,88),SKY,RIM)
	var index := posmod(floori(float(_farm.day)/5)-1,NEIGHBORS.size())
	draw_rect(Rect2(331,139,276,15),Color("#bdd0a7"))
	if not Art.sprite(self,"market_life",0,Rect2(335,74,111,81)):
		Art.sprite(self,"world_objects",3,Rect2(335,74,111,81))
	Art.sprite(self,"market_life",1 if _goods.is_empty() else 3,Rect2(418,126,36,28))
	Art.sprite(self,"neighbors",index+1,Rect2(540,98,54,56))
	_text(NEIGHBORS[index],454,133,83,11,PINE,HORIZONTAL_ALIGNMENT_RIGHT)
	_card(Rect2(440,78,161,24),IVORY,RIM,9)
	_text(TALKS[index],440,94,161,10,INK,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_goods() -> void:
	_text("오늘 가져온 물건",38,82,125,12,PINE)
	_text("보유",165,82,60,10,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("장날 단가",231,82,68,10,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	for row in range(PAGE):
		var i := _page()*PAGE+row
		if i>=_goods.size(): break
		var id := _goods[i]
		var rect := _row(row)
		var selected := _index==i
		_card(rect,PINE if selected else IVORY,JADE if selected else RIM)
		var tint := IVORY if selected else INK
		_goods_icon(id,Rect2(rect.position+Vector2(5,3),Vector2(29,25)))
		var y := rect.position.y+21
		_text(_name(id),75,y,94,12,tint)
		_text("%d개" % _farm.item_count(id),170,y,55,11,tint,HORIZONTAL_ALIGNMENT_RIGHT)
		_text("%d원" % _prices[id],231,y,68,12,GOLD if selected else OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(PREV,"‹  이전",false,_page()==0)
	_button(NEXT,"다음  ›",false,_page()+1>=_pages())
	_text("%d  /  %d" % [_page()+1,_pages()],116,285,108,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_order() -> void:
	var id := selected_id()
	var unit: int = _prices[id]
	var base: int = _base[id]
	_text(_name(id)+(" · 제철" if id in _farm.mountain_goods() else ""),334,183,135,14,PINE)
	_text("개당 %d원" % unit,475,183,130,12,OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	if pending:
		_text("%d개를 %d원에 팔까요?" % [quantity,unit*quantity],333,214,272,14,INK,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_button(MINUS,"−",false,quantity<=1)
		_button(PLUS,"+",false,quantity>=_farm.item_count(id))
		_button(ONE,"1개")
		_button(ALL,"전부")
		_text("%d개" % quantity,368,211,75,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
	_text("기본 %d원" % (base*quantity),334,243,132,11,MUTED)
	_text("장날 덤 +%d원" % ((unit-base)*quantity),465,243,140,11,OCHRE,HORIZONTAL_ALIGNMENT_RIGHT)
	if pending:
		_button(CONFIRM,"판매 확정",_yes)
		_button(SELL,"취소",not _yes)
	else:
		_text("받을 돈  %d원" % (unit*quantity),334,284,157,13,PINE)
		_button(SELL,"판매 검토",true)

func _draw() -> void:
	if not visible or _farm==null: return
	draw_rect(Rect2(0,0,640,360),Color("#0e211ec7"))
	_card(Rect2(17,12,606,336),Color("#795334"),Color("#452f20"),12)
	_card(Rect2(22,17,596,326),PAPER,Color("#c8945d"),9)
	_card(Rect2(22,17,596,38),PINE,PINE,8)
	_text("우리 집 좌판",36,43,136,19,IVORY)
	_text("솔내 오일장   ·   장날 덤 %d%%"%(20+3*_farm.council.levels[1]),176,41,187,12,GOLD)
	_text("보유 %d원" % _farm.coins,356,41,169,12,IVORY,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"닫기  Esc")
	for i in range(28):
		var x := 24.0+i*21.14
		var fill := Color("#45798a") if i%2==0 else Color("#ffedc6")
		draw_rect(Rect2(x,52,21.14,7),fill)
		draw_circle(Vector2(x+10.57,56),8.5,fill)
	draw_line(Vector2(318,73),Vector2(318,295),RIM)
	_draw_counter()
	if _goods.is_empty():
		Art.sprite(self,"market_life",1,Rect2(91,102,154,119))
		_text("오늘은 쉬는 날이에요." if _prices.is_empty() else "팔 물건이 없어요.",33,251,275,14,INK,HORIZONTAL_ALIGNMENT_CENTER)
		_text("닷새마다 솔내 오일장이 열려요." if _prices.is_empty() else "제철 %s·%s도 받아요."%[_name(_farm.mountain_goods()[0]),_name(_farm.mountain_goods()[1])],330,215,280,13,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_draw_goods()
		_draw_order()
	draw_line(Vector2(34,300),Vector2(606,300),RIM)
	var msg := "↑↓ 물건   ·   ←→ 수량   ·   PgUp / PgDn 장 넘김   ·   End 전부   ·   Enter 판매 검토"
	if pending: msg = "← 판매 확정    → 취소    Enter 선택    Esc 돌아가기"
	elif not _notice.is_empty(): msg = _notice
	elif not _prices.is_empty() and (_goods.is_empty() or selected_id() in _farm.mountain_goods()):
		msg="제철 산물  ·  %s, %s  ·  기본가의 10%% 추가    /    Esc 돌아가기"%[_name(_farm.mountain_goods()[0]),_name(_farm.mountain_goods()[1])]
	elif _goods.is_empty():msg="Esc로 장터에 돌아가세요."
	_text(msg,31,326,578,12,PINE,HORIZONTAL_ALIGNMENT_CENTER)
