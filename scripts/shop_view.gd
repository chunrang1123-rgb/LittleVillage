extends Control
## A hiring board and an editable shelf. The basket is a draft, not an
## inventory reservation. Only the shop model may hire staff or take goods.
signal closed

const Art=preload("res://scripts/minhwa_art.gd")
const Book=preload("res://scripts/farm_book.gd")
const Stall=preload("res://scripts/market_stall.gd")
const Trade=preload("res://scripts/village_trade.gd")
const INK:=Color("#203e34")
const GREEN:=Color("#276148")
const RUST:=Color("#99552e")
const MUTED:=Color("#705942")
const GOLD:=Color("#ffdc8a")
const IVORY:=Color("#fff9e9")
const PAPER:=Color("#f8edd3")
const RIM:=Color("#ccb892")
const LOCK:=Color("#e9dcc2")
const PALE:=Color("#dfead2")
const CLOSE:=Rect2(529,24,76,24)
const STAFF:=Rect2(34,64,122,27)
const STOCK:=Rect2(161,64,122,27)
const PREV:=Rect2(34,277,78,25)
const NEXT:=Rect2(178,277,78,25)
const CLEAR:=Rect2(263,277,98,25)
const SEND:=Rect2(386,265,209,29)
const PAGE:=5
const SHOWCASE:=[["market_life",3],["market_life",2],["supplies",4]]
const DESKS:=["당근 · 감자 · 사과","표고버섯 · 목재 · 광석","우유 · 양털 · 참돔"]
const CARROTS:={"rainroot":"#8dd7fc","sunfruit":"#ffd764","amber_carrot":"#ffbd3c","frost_carrot":"#c0e6f7"}

var listed:=false
var staffing:=true
var basket:={}
var selected:=0
var candidate:=0
var _farm
var _shop
var _stage:=0
var _goods:Array=[]
var _staff:Array=[]
var _quote:Dictionary={}
var _notice:=""
var _hover:=Vector2(-1,-1)
var _font:=SystemFont.new()
var _skins:={}

static func _won(value:int)->String:
	var digits:=str(absi(value))
	var chunk:=digits.length()-3
	while chunk>0:
		digits=digits.insert(chunk,",")
		chunk-=3
	return ("−" if value<0 else "")+digits+"원"

func _ready()->void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true
	hide()

func open_view(farm)->void:
	if farm==null or farm.coop.stage(4)==0: return
	_farm=farm
	_shop=farm.coop.shop
	listed=false
	basket.clear()
	selected=0
	candidate=0
	_hover=Vector2(-1,-1)
	_refresh()
	_tab(_staff.is_empty())
	show()

func close_view()->void:
	if not visible: return
	hide()
	_farm=null
	_shop=null
	_goods=[]
	_staff=[]
	basket.clear()
	_quote={}
	closed.emit()

func _refresh()->void:
	_stage=_farm.coop.stage(4)
	_goods=_shop.goods(_farm)
	_staff=_shop.staff.duplicate()
	selected=clampi(selected,0,maxi(0,_goods.size()-1))
	_quote=_shop.quote(_farm,basket)
	queue_redraw()

func _tab(show_staff:bool)->void:
	staffing=show_staff
	_notice=""
	queue_redraw()

func _count()->int:
	var total:=0
	for amount in basket.values(): total+=int(amount)
	return total

func _hire()->void:
	_notice=_shop.hire(_farm,candidate)
	_refresh()
	# Removing a worker can reduce shelf space. Never silently take a
	# different order from the player or remove items from the inventory.
	if _count()>_quote.capacity:
		basket.clear()
		_notice+="  ·  진열 공간이 줄어 목록을 비웠어요."
		_refresh()

func _select(delta:int)->void:
	if staffing: candidate=posmod(candidate+delta,3)
	elif not _goods.is_empty(): selected=posmod(selected+delta,_goods.size())
	_notice=""
	queue_redraw()

func _turn(delta:int)->void:
	var page:=floori(float(selected)/PAGE)+delta
	if page<0 or page*PAGE>=_goods.size(): return
	selected=page*PAGE
	_notice=""
	queue_redraw()

func _adjust(delta:int)->void:
	if _goods.is_empty(): return
	var row:Dictionary=_goods[selected]
	var before:=int(basket.get(row.id,0))
	var amount:=before+delta
	if delta>1:amount=mini(row.qty,before+_quote.capacity-_count())
	_notice=""
	if delta>0 and _staff.is_empty(): _notice="직원 탭에서 먼저 일할 사람을 골라 주세요."
	elif amount>row.qty: _notice="가방에 있는 수량만큼만 진열할 수 있어요."
	elif delta>0 and _count()>=_quote.capacity: _notice="진열대가 가득 찼어요. 수량을 줄이거나 직원을 더 고용하세요."
	elif amount<=0: basket.erase(row.id)
	else: basket[row.id]=amount
	_refresh()

func _clear()->void:
	basket.clear()
	_notice=""
	_refresh()

func _submit()->void:
	if _staff.is_empty():
		_tab(true)
		_notice="일할 사람을 골라 주세요. 판매할 때만 급여가 나갑니다."
		return
	if basket.is_empty():
		_notice="팔 물건을 골라 + 버튼이나 오른쪽 방향키로 담으세요."
		queue_redraw()
		return
	var old:Dictionary=_quote
	var stock:Array=_goods
	var workers:Array=_staff
	_refresh()
	if stock!=_goods or workers!=_staff or old!=_quote:
		_clear()
		_notice="재고나 판매 조건이 달라졌어요. 다시 진열해 주세요."
		return
	if not _quote.ok:
		_notice=_quote.reason
		return
	var result:Dictionary=_shop.list_goods(_farm,basket.duplicate())
	if result.ok:
		listed=true
		close_view()
	else:
		_notice=result.reason
		_refresh()

func _key(code:int)->void:
	match code:
		KEY_ESCAPE: close_view()
		KEY_TAB: _tab(not staffing)
		KEY_UP,KEY_W: _select(-1)
		KEY_DOWN,KEY_S: _select(1)
		KEY_LEFT,KEY_A,KEY_MINUS,KEY_KP_SUBTRACT:
			if staffing: _select(-1)
			else: _adjust(-1)
		KEY_RIGHT,KEY_D,KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:
			if staffing: _select(1)
			else: _adjust(1)
		KEY_PAGEUP:
			if not staffing: _turn(-1)
		KEY_PAGEDOWN:
			if not staffing: _turn(1)
		KEY_END:
			if not staffing: _adjust(18)
		KEY_HOME:
			if not staffing: _adjust(-18)
		KEY_X:
			if not staffing: _clear()
		KEY_ENTER,KEY_KP_ENTER:
			if staffing: _hire()
			else: _submit()

func _card(i:int)->Rect2:
	return Rect2(34+i*193,100,185,201)

func _hire_button(i:int)->Rect2:
	return Rect2(_card(i).position.x+11,262,163,29)

func _row(i:int)->Rect2:
	return Rect2(34,118+(i%PAGE)*31,327,29)

func _sign(i:int,plus:bool)->Rect2:
	return Rect2(332 if plus else 269,_row(i).position.y+2,26,25)

func _click(pos:Vector2)->void:
	if CLOSE.has_point(pos): close_view()
	elif STAFF.has_point(pos): _tab(true)
	elif STOCK.has_point(pos): _tab(false)
	elif staffing:
		for i in 3:
			if _card(i).has_point(pos):
				candidate=i
				_notice=""
				if _hire_button(i).has_point(pos): _hire()
				queue_redraw()
				return
	elif PREV.has_point(pos): _turn(-1)
	elif NEXT.has_point(pos): _turn(1)
	elif CLEAR.has_point(pos): _clear()
	elif SEND.has_point(pos): _submit()
	else:
		var start:=selected-selected%PAGE
		for i in range(start,mini(start+PAGE,_goods.size())):
			if _row(i).has_point(pos):
				selected=i
				_notice=""
				if _sign(i,false).has_point(pos): _adjust(-1)
				elif _sign(i,true).has_point(pos): _adjust(1)
				queue_redraw()
				return

func _input(event:InputEvent)->void:
	if not is_visible_in_tree() or _farm==null: return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_key(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouse:
		get_viewport().set_input_as_handled()
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		if event is InputEventMouseButton and event.pressed and not event.double_click:
			match event.button_index:
				MOUSE_BUTTON_LEFT: _click(_hover)
				MOUSE_BUTTON_WHEEL_UP: _select(-1)
				MOUSE_BUTTON_WHEEL_DOWN: _select(1)
		queue_redraw()

func _box(rect:Rect2,fill:Color,edge:Color,radius:=5)->void:
	var key:=[fill,edge,radius]
	if not _skins.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_corner_radius_all(radius)
		style.set_border_width_all(1)
		_skins[key]=style
	draw_style_box(_skins[key],rect)

func _text(s:String,x:float,y:float,w:float,px:int,tint:Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _button(rect:Rect2,label:String,color:Color,enabled:=true,sz:=12)->void:
	var light:=color in [IVORY,PAPER,PALE,LOCK]
	if enabled and rect.has_point(_hover): color=color.darkened(0.07) if light else color.lightened(0.1)
	_box(rect,color if enabled else LOCK,RIM if light or not enabled else INK)
	_text(label,rect.position.x+2,rect.get_center().y+4,rect.size.x-4,sz,(INK if light else IVORY) if enabled else MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _draw_staff()->void:
	var colors:=[Color("#c9debd"),Color("#b5dace"),Color("#f1d09c")]
	for i in 3:
		var person:Dictionary=_shop.PEOPLE[i]
		var card:=_card(i)
		var x:=card.position.x
		var active:=candidate==i
		var hired:=_staff.has(i)
		if active: _box(card.grow(2),GREEN,GREEN,9)
		_box(card,IVORY,GREEN if active else RIM,8)
		_box(Rect2(x+6,106,173,94),colors[i],colors[i],6)
		draw_circle(Vector2(x+138,131),13,IVORY)
		draw_colored_polygon(PackedVector2Array([Vector2(x+6,168),Vector2(x+47,139),Vector2(x+76,157),Vector2(x+104,145),Vector2(x+121,151),Vector2(x+160,138),Vector2(x+179,152),Vector2(x+179,184),Vector2(x+6,184)]),Color("#91b487"))
		draw_rect(Rect2(x+6,182,173,14),Color("#cfaa75"))
		Art.sprite(self,person.sheet,person.frame,Rect2(x+49,110,84,84))
		Art.sprite(self,SHOWCASE[i][0],SHOWCASE[i][1],Rect2(x+125,155,39,36))
		if hired:
			_box(Rect2(x+12,112,46,20),GREEN,GREEN,7)
			_text("근무 중",x+12,126,46,10,IVORY,HORIZONTAL_ALIGNMENT_CENTER)
		_text(person.name,x+12,220,46,15,INK)
		_text(person.specialty+" +10%",x+54,220,120,12,RUST,HORIZONTAL_ALIGNMENT_RIGHT)
		_text(DESKS[i],x+12,244,161,12,MUTED)
		_button(_hire_button(i),"근무 해제" if hired else ("채용하기" if _staff.size()<_stage else "정원 마감"),RUST if hired else GREEN,hired or _staff.size()<_stage)

static func goods_icon(c,id:String,bounds:Rect2)->void:
	if id in Trade.State.FRUIT_PRICES: Trade.fruit(c,id,bounds)
	elif id in ["shiitake","truffle"]: Art.sprite(c,"market_life",2,bounds)
	elif id=="river_shell":preload("res://scripts/shell_art.gd").icon(c,bounds)
	elif id in Trade.State.Expedition.DEEP_ITEMS:Book.ore_icon(c,id,bounds)
	elif id in Trade.State.TrailFood.ITEMS:Art.sprite(c,"wildfoods",Trade.State.TrailFood.frame(id),bounds)
	elif id in Art.OFFSHORE:Art.sprite(c,"bluebay",Art.OFFSHORE.find(id),bounds)
	elif id in Art.CATCHES:Art.sprite(c,"catches",Art.CATCHES.find(id),bounds)
	elif id in Book.FISH_ART:Art.sprite(c,"fishes",Book.FISH_ART.find(id),bounds)
	elif id=="onion": Book.Onion.icon(c,id,bounds)
	elif Book.CROP_ART.has(id): Art.sprite(c,"crops",Book.CROP_ART.find(id),bounds)
	elif CARROTS.has(id): Art.sprite(c,"crops",3,bounds,Color(CARROTS[id]))
	else: Art.sprite(c,"supplies",Stall.GOODS.get(id,10),bounds)

func _draw_goods()->void:
	var page:=floori(float(selected)/PAGE)
	var pages:=maxi(1,ceili(float(_goods.size())/PAGE))
	_text("진열 상품",42,112,90,11,MUTED)
	_text("보유",146,112,48,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("기본가",199,112,61,11,MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_text("진열 수량",269,112,89,11,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(page*PAGE,mini((page+1)*PAGE,_goods.size())):
		var row:Dictionary=_goods[i]
		var box:=_row(i)
		var chosen:=i==selected
		var live:=GREEN if chosen else (PALE if basket.has(row.id) else IVORY)
		var tint:=IVORY if chosen else INK
		_box(box,live,GREEN if chosen else RIM)
		goods_icon(self,row.id,Rect2(39,box.position.y+2,22,24))
		var y:=box.position.y+19
		_text(row.label,65,y,76,12,tint)
		_text(str(row.qty),138,y,56,11,tint,HORIZONTAL_ALIGNMENT_RIGHT)
		_text(_won(row.base),198,y,62,12,GOLD if chosen else RUST,HORIZONTAL_ALIGNMENT_RIGHT)
		var q:=int(basket.get(row.id,0))
		_button(_sign(i,false),"−",PAPER,q>0,16)
		_text(str(q),296,y,36,13,tint,HORIZONTAL_ALIGNMENT_CENTER)
		_button(_sign(i,true),"+",PAPER,q<row.qty and _count()<_quote.capacity,16)
	if _goods.is_empty():
		_box(Rect2(34,118,327,152),IVORY,RIM)
		Art.sprite(self,"market_life",1,Rect2(164,134,68,53))
		_text("진열할 물건이 없어요.",42,211,311,14,INK,HORIZONTAL_ALIGNMENT_CENTER)
		_text("수확물이나 생선, 광석을 가져오세요." if _farm.frontier else "작물이나 버섯, 축산물을 가져오세요.",42,238,311,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	_button(PREV,"이전",IVORY,page>0)
	_button(NEXT,"다음",IVORY,page+1<pages)
	_button(CLEAR,"X  비우기",IVORY,not basket.is_empty())
	_text("%d / %d" % [page+1,pages],112,294,66,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)

func _line(title:String,value:String,y:int,tint:Color=INK,sz:=12)->void:
	_text(title,388,y,100,sz,tint)
	_text(value,482,y,112,sz,tint,HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_quote()->void:
	_box(Rect2(375,100,230,202),IVORY,RIM,8)
	var title:="예상 정산"
	if _quote.premium>0:title="우대 +"+_won(_quote.premium)
	_line(title,"진열 %d / %d개" % [_count(),_quote.capacity],122,GREEN,13)
	# Keep even a full 18-piece counter clear of the payment breakdown.
	var cols:=9 if _quote.capacity>6 else 6
	var width:=23 if cols==9 else 35
	var height:=15 if _quote.capacity>9 else 24
	var n:=0
	for i in _quote.capacity:
		_box(Rect2(387+(i%cols)*width,126+(i/cols)*height,width-2,height-1),PAPER,RIM,3)
	for row in _goods:
		for j in int(basket.get(row.id,0)):
			goods_icon(self,row.id,Rect2(387+(n%cols)*width,126+(n/cols)*height,width-2,height-1))
			n+=1
	if _staff.is_empty(): _text("직원을 채용하면 진열할 수 있어요.",388,148,208,11,RUST)
	_line("시세 합계" if _farm.frontier else "기본가 합계",_won(_quote.base),172,MUTED)
	_line("예상 매출",_won(_quote.gross),191)
	_line("알바비",_won(-_quote.wages),210,RUST)
	draw_line(Vector2(386,219),Vector2(594,219),RIM)
	_line("실수령액",_won(_quote.net),237,GREEN,14)
	_line("시세 대비" if _farm.frontier else "기본가 대비",("+" if _quote.net>_quote.base else "")+_won(_quote.net-_quote.base),256,RUST,11)
	_button(SEND,"Enter   판매 시작  ·  %d분" % _quote.minutes,GREEN,_quote.ok)

func _draw()->void:
	if not visible or _farm==null: return
	draw_rect(Rect2(0,0,640,360),Color("#10261fc4"))
	_box(Rect2(18,11,604,338),PAPER,RIM,12)
	_box(Rect2(23,16,594,40),INK,GREEN,9)
	draw_rect(Rect2(36,28,3,17),GOLD)
	_text(str(_farm.coop.SITES[4].buildings[_stage-1]) if _farm.frontier else "우리 가게",49,43,88,16,IVORY)
	_text("운영 %d단계   ·   최대 %d개" % [_stage,_shop.capacity(_farm,_stage)],141,41,155,12,GOLD)
	_text("소지금   "+_won(_farm.coins),265,41,246,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_button(CLOSE,"Esc   닫기",IVORY)
	_button(STAFF,"직원 관리",GREEN if staffing else IVORY)
	_button(STOCK,"상품 진열",GREEN if not staffing else IVORY)
	var names:=PackedStringArray()
	for i in _staff: names.append(_shop.PEOPLE[i].name)
	var label:="근무 %d / %d명" % [_staff.size(),_stage]
	if not names.is_empty(): label+="   ·   "+" · ".join(names)
	_text(label,292,82,312,12,GREEN,HORIZONTAL_ALIGNMENT_RIGHT)
	var hint:=""
	var keys:=""
	if staffing:
		_draw_staff()
		hint="직원 한 명당 %d개 진열  ·  판매 시작 시점의 단가에서 10%%를 급여로 지급해요."%(_shop.capacity(_farm,_stage)/_stage)
		keys="방향키  지원자 선택     Enter  채용 또는 해제     Tab  상품 진열"
	else:
		_draw_goods()
		_draw_quote()
		keys="↑↓ 품목   ←→ 수량   End 최대   Home 빼기   X 비우기   Enter 판매   Tab 직원"
		if _goods.is_empty(): hint="가방에 든 수확물만 고를 수 있어요."
		elif _staff.is_empty(): hint="Tab으로 직원 관리에 가서 일할 사람을 골라 주세요."
		elif not _quote.ok and not basket.is_empty(): hint=_quote.reason
		else:
			var row:Dictionary=_goods[selected]
			var domain:String=_shop.TITLES[row.track]
			var benefits:=PackedStringArray([row.label+" ("+domain+")"])
			benefits.append(_shop.PEOPLE[row.category].name+(" +10%" if row.bonus else " 채용 시 +10%"))
			if row.focus_pct:benefits.append("전문 +%d%%"%row.focus_pct)
			if row.policy_pct:benefits.append("마을 +%d%%"%row.policy_pct)
			if _farm.frontier:benefits.append("판매 시작 시 단가 확정")
			hint="  ·  ".join(benefits)
	draw_line(Vector2(34,309),Vector2(606,309),RIM)
	_text(_notice if not _notice.is_empty() else hint,34,324,572,12,GREEN if _notice!="" else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	_text(keys,34,341,572,11,INK,HORIZONTAL_ALIGNMENT_CENTER)
