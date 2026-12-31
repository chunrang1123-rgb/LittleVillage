extends Control
## Counter menu overlay. The parent manages movement, clock and focus.
signal closed
const Cafe=preload("res://scripts/cafe_counter.gd")
const Food=preload("res://scripts/eateries.gd")
const Art=preload("res://scripts/minhwa_art.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const PAPER:=Color("#fbedd2")
const CREAM:=Color("#fffaed")
const INK:=Color("#322c20")
const MUTED:=Color("#756049")
const LINE:=Color("#d8c3a1")
const GOLD:=Color("#ffe099")
const BRAND:=[Color("#903d27"),Color("#234d43"),Color("#933829"),Color("#67412c"),Color("#773134")]
const CLOSE:=Rect2(524,26,77,26)
const ORDER:=Rect2(431,249,170,40)
const TABLE_ICONS:={"pancake":11,"omelette":9,"rice":14}
var _cafe_clock:=0.0
var _tea_confirm:=false
var selected:=0
var shop:=-1
var _farm
var _notice:={}
var _font:=SystemFont.new()
var _styles:={}
var _hover:=Vector2(-1,-1)

func _ready()->void:
	hide()
	set_process(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	_font.font_names=PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	_font.allow_system_fallback=true

func open_view(farm,idx:int)->void:
	if not is_instance_valid(farm) or idx<0 or idx>=Food.PLACES.size(): return
	_farm=farm
	shop=idx
	_tea_confirm=false
	_cafe_clock=0.0
	set_process(shop==Food.CAFE)
	selected=0
	_notice={}
	_hover=Vector2(-1,-1)
	show()
	queue_redraw()

func _process(delta:float)->void:
	if visible and shop==Food.CAFE:
		_cafe_clock=fposmod(_cafe_clock+delta,180.0)
		queue_redraw()

func close_view()->void:
	if not visible: return
	hide()
	set_process(false)
	_tea_confirm=false
	_farm=null
	shop=-1
	closed.emit()

func _select(idx:int)->void:
	_tea_confirm=false
	selected=posmod(idx,Food.PLACES[shop].menu.size())
	_notice={}
	queue_redraw()

func _order()->void:
	if _notice.get("ok",false):
		close_view()
		return
	if shop==Food.CAFE and selected>=Food.CAFE_PAID and not _tea_confirm:
		_tea_confirm=Food.preview(shop,selected,_farm).ok
		queue_redraw()
		return
	_tea_confirm=false
	_notice=Food.order(shop,selected,_farm)
	queue_redraw()

func _row(i:int)->Rect2:
	return Rect2(233,71+56*i,368,51)

func _key(k:int)->void:
	if shop==Food.CAFE:
		if k==KEY_ESCAPE and _tea_confirm:
			_tea_confirm=false
			queue_redraw()
			return
		if k in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_TAB]:
			var step:=-1 if k in [KEY_LEFT,KEY_A] else 1
			_select(posmod((selected>>2)+step,3)*4)
			return
		if (k>=KEY_1 and k<=KEY_4) or (k>=KEY_KP_1 and k<=KEY_KP_4):
			var slot:int=k-KEY_1 if k<=KEY_4 and k>=KEY_1 else k-KEY_KP_1
			var next:=(selected>>2)*4+slot
			if next<Food.PLACES[shop].menu.size(): _select(next)
			return
	match k:
		KEY_ESCAPE: close_view()
		KEY_UP,KEY_W: _select(selected-1)
		KEY_DOWN,KEY_S: _select(selected+1)
		KEY_ENTER,KEY_KP_ENTER: _order()
		_:
			if k>=KEY_1 and k<=KEY_3: _select(k-KEY_1)
			elif k>=KEY_KP_1 and k<=KEY_KP_3: _select(k-KEY_KP_1)

func _input(event:InputEvent)->void:
	if not is_visible_in_tree(): return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.pressed and not event.echo:
			_key(event.physical_keycode if event.physical_keycode else event.keycode)
	elif event is InputEventMouseMotion:
		_hover=get_global_transform_with_canvas().affine_inverse()*event.position
		queue_redraw()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.double_click: return
		var p:Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _select(selected-1)
			MOUSE_BUTTON_WHEEL_DOWN: _select(selected+1)
			MOUSE_BUTTON_LEFT:
				if CLOSE.has_point(p): close_view()
				elif ORDER.has_point(p): _order()
				elif shop==Food.CAFE:
					for page in 3:
						if Cafe.tab_rect(page).has_point(p):
							_select(page*4)
							return
					var start:=(selected>>2)*4
					for slot in mini(4,Food.PLACES[shop].menu.size()-start):
						if Cafe.row_rect(slot).has_point(p):
							_select(start+slot)
							return
				else:
					for i in range(Food.PLACES[shop].menu.size()):
						if _row(i).has_point(p):
							_select(i)
							break

func _box(rect:Rect2,fill:Color,edge:Color,radius:=6)->void:
	var key:=[fill,edge,radius]
	if not _styles.has(key):
		var style:=StyleBoxFlat.new()
		style.bg_color=fill
		style.border_color=edge
		style.set_border_width_all(1)
		style.set_corner_radius_all(radius)
		_styles[key]=style
	draw_style_box(_styles[key],rect)

func _text(s:String,x:float,y:float,w:float,px:int,tint:Color=INK,align:=HORIZONTAL_ALIGNMENT_LEFT)->void:
	while px>10 and _font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(_font,Vector2(x,y),s,align,w,px,tint)

func _gain(v:Vector3i)->String:
	var result:=PackedStringArray()
	if v.x>0: result.append("기력 +%d" % v.x)
	if v.y>0: result.append("체력 +%d" % v.y)
	if v.z>0: result.append("마나 +%d" % v.z)
	return "  ·  ".join(result)

func _store(place:Dictionary)->void:
	var m:int=_farm.minute_of_day
	var night:=Sun.darkness(_farm.day,m)>0.55
	var wet:bool=_farm.weather_name() in ["Rain","Snow"]
	_box(Rect2(38,71,183,163),CREAM,LINE,7)
	var sky:=Color("#31485d") if night else (Color("#a3babe") if wet else Color("#a3cacc"))
	var ground:=Color("#766352") if night else Color("#d5b47c")
	_box(Rect2(42,75,175,103),sky,sky,5)
	for i in range(8):
		draw_rect(Rect2(42,94+i*9,175,9),sky.lerp(Color("#f2aa6b") if night else Color("#fff4c0"),0.08*i))
	if not wet:
		draw_circle(Vector2(190,97),11,GOLD)
		if night: draw_circle(Vector2(185,94),9,sky)
		for i in range(8):
			draw_rect(Rect2(47+(i*71)%158,83+(i*37)%25,1.5 if night else 10,1.5),Color("#fff8d99e"))
	var mountain:=Color("#454655") if night else Color("#8ca69a")
	var hill:=Color("#31464a") if night else Color("#608675")
	var pine:=Color("#1d373c") if night else Color("#37624c")
	for i in range(87):
		var x:=42+i*2
		var high:=29+roundi(12*sin(i*0.17)+3*cos(i*0.45)+sin(i*2.0))
		var low:=15+roundi(8*cos(i*0.14)+2*sin(i*0.5))
		draw_rect(Rect2(x,156-high,3,high),mountain)
		draw_rect(Rect2(x,156-low,3,low),hill)
	for x in [50,58,69,183,194,203,210]:
		var height:int=16+x%15
		draw_rect(Rect2(x,156-height,2,height),pine)
		for j in range(3):
			var width:=j*2+4
			var y:int=158-height+roundi((height-9)*j/3.0)
			draw_rect(Rect2(x-width+2,y,width*2-2,3),pine)
			draw_rect(Rect2(x-width,y+3,width*2+2,2),pine)
	draw_rect(Rect2(42,156,175,20),ground)
	draw_rect(Rect2(55,166,146,4),ground.darkened(0.16))
	Art.sprite(self,"dining_street",shop,Rect2(47,78,164,91))
	_text(place.host,49,193,63,12,BRAND[shop])
	var lines:String=place.wet if wet else place.greeting
	if not Food.is_open(shop,_farm): lines="지금은 쉬는 중이에요.\n영업시간에 들러 주세요."
	_text(lines.get_slice("\n",0),49,210,166,12)
	_text(lines.get_slice("\n",1),49,226,166,12)

# Tiny dish icons in an 18×18 local pixel grid. Home dishes reuse their
# familiar illustrations. Other dishes have individual toppings and vessels.
func _p(x:int,y:int,w:int,h:int,col:String)->void:
	draw_rect(Rect2(x,y,w,h),Color(col))

func _plate(soup:bool,base:String)->void:
	var edge:="#342529" if soup else "#8a5741"
	_p(4,4,10,12,edge)
	_p(2,5,14,9,edge)
	_p(1,7,16,5,edge)
	_p(3,5,12,8,"#77605c" if soup else "#d7b078")
	_p(2,7,14,5,"#ad9680" if soup else "#fff7d9")
	_p(5,13,8,2,"#614449" if soup else "#d7ba95")
	_p(4,5,10,7,base)
	_p(3,7,12,4,base)

func _soup(icon:String)->void:
	var noodles:=icon=="noodles"
	var pale:=icon in ["stew","skewers"]
	_plate(icon in ["stew","kimchi"],"#63372a" if noodles else ("#e6aa61" if pale else "#c14121"))
	if icon=="skewers":
		for i in range(3):
			var x:=4+i*4
			_p(x,1+i%2,1,8,"#82472a")
			for j in range(3):
				_p(x-1+j%2,4+2*j,3,2,"#cd7932")
				_p(x-1+j%2,4+2*j,2,1,"#fff3bd")
	elif icon=="noodles":
		_p(4,6,10,1,"#e2ad4c")
		_p(5,8,7,1,"#ffc661")
		_p(6,10,6,1,"#d88c3a")
		_p(7,5,6,5,"#372124")
		_p(6,7,4,4,"#47272a")
		_p(8,7,4,1,"#8bb83e")
		_p(7,6,4,1,"#c9d953")
	else:
		_p(6,6,7,4,"#fc9b43")
		_p(4,8,3,2,"#ffd785")
		_p(5,5,4,3,"#fff0b3" if pale else "#ee6326")
		_p(9,8,4,3,"#fff1bd" if pale else "#c94d27")
		if icon=="seafood":
			_p(3,4,3,4,"#33283c")
			_p(4,6,2,2,"#ffb857")
			_p(11,4,4,3,"#372932")
			_p(11,6,2,2,"#ffc674")
		elif icon=="kimchi":
			_p(6,5,3,3,"#fff4c5")
			_p(9,8,3,2,"#ffdfad")
			_p(4,9,4,1,"#f48b43")
		_p(7,7,3,2,"#55832f")
		_p(10,6,2,1,"#aace4d")
		_p(6,10,2,1,"#94aa34")

func _pieces(icon:String)->void:
	_plate(false,"#ffeac1")
	var sauce:=icon=="glazed"
	for pos in [Vector2i(3,7),Vector2i(9,5),Vector2i(11,9),Vector2i(6,4),Vector2i(6,8)]:
		var x:int=pos.x
		var y:int=pos.y
		_p(x,y,4,4,"#9f3c14" if sauce else "#b0632c")
		_p(x,y,4,3,"#dc4c1a" if sauce else "#f7ad51")
		_p(x+1,y,2,1,"#ffdc81")
		_p(x+2,y+2,1,1,"#943927" if sauce else "#be652c")
	for x in [5,8,12]:
		_p(x,4+(x%4),2,1,"#ffe654" if sauce else "#7b9629")
		_p(x-1,9+(x%3),1,1,"#fff7bb")

func _icon(icon:String,p:Vector2)->void:
	if TABLE_ICONS.has(icon):
		Art.sprite(self,"bapsang",TABLE_ICONS[icon],Rect2(p,Vector2(36,35)))
		return
	draw_set_transform(p,0.0,Vector2(2,2))
	match icon:
		"chicken":
			_plate(false,"#fff6cb")
			_p(10,6,4,3,"#844124")
			_p(12,3,4,4,"#95562a")
			_p(13,3,2,3,"#fff0ba")
			_p(11,6,2,1,"#ffedb4")
			_p(4,6,7,7,"#873012")
			_p(3,8,6,4,"#9d4518")
			_p(5,5,6,6,"#d67626")
			_p(4,7,6,4,"#ee952d")
			_p(7,6,3,2,"#fff28e")
			_p(5,9,2,1,"#ffd75f")
			_p(8,10,2,1,"#984318")
		"glazed","sweet": _pieces(icon)
		"fries":
			_plate(false,"#fff6cb")
			for i in range(5):
				var y:=3+(i*5%3)
				_p(4+i*2,y,2,7,"#b86621")
				_p(4+i*2,y,1,6,"#ffd34a")
				_p(4+i*2,y,2,1,"#fff294")
			_p(4,9,10,4,"#ab3528")
			_p(5,10,8,2,"#e65023")
		"tofu":
			_plate(false,"#c84221")
			_p(10,6,3,1,"#ffae49")
			_p(10,8,2,2,"#f59b32")
			_p(9,5,2,1,"#7d9227")
			for i in range(3):
				_p(4+i,5+i*2,5,3,"#d69149")
				_p(4+i,5+i*2,5,2,"#fff7d1")
		"sikhye":
			_p(4,4,10,9,"#8c7354")
			_p(5,12,8,3,"#90714b")
			_p(5,4,8,8,"#e9b55b")
			_p(6,12,6,2,"#ecbb79")
			_p(5,4,8,2,"#ffffce")
			_p(5,6,2,5,"#fff3c2")
			_p(8,4,2,2,"#a84530")
			_p(11,4,2,1,"#df9f41")
			for i in range(5): _p(7+i,9+i%3,1,1,"#fff4c5")
		"tteok":
			_plate(false,"#ac3118")
			for i in range(4):
				var y:=4+i%2
				_p(4+2*i,y,2,5,"#ff7d23")
				_p(4+2*i,y,2,1,"#ffd479")
				_p(4+2*i,y+1,1,3,"#f14912")
			_p(6,10,6,1,"#ff862e")
			_p(10,8,2,1,"#98b735")
			_p(5,8,1,1,"#9ab655")
		_: _soup(icon)
	draw_set_transform(Vector2.ZERO)

func _dish(i:int,dish:Dictionary)->void:
	var bounds:=_row(i)
	var y:=bounds.position.y
	var active:=i==selected
	var color:Color=BRAND[shop]
	var bg:=Color("#fff9e9") if not bounds.has_point(_hover) else Color("#ffdfaa")
	_box(bounds,color if active else bg,color if active else LINE)
	_text(str(i+1),240,y+30,16,12,GOLD if active else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	_box(Rect2(260,y+5,41,41),PAPER,LINE,20)
	_icon(dish.icon,Vector2(262,y+7))
	_text(dish.name,311,y+21,193,14,CREAM if active else INK)
	_text("%d원" % dish.price,502,y+21,83,13,GOLD if active else color,HORIZONTAL_ALIGNMENT_RIGHT)
	_text(_gain(dish.gain),311,y+40,277,11,PAPER if active else MUTED)

func _draw()->void:
	if not visible or not is_instance_valid(_farm) or shop<0: return
	if shop==Food.CAFE:
		Cafe.draw(self)
		return
	var place:Dictionary=Food.PLACES[shop]
	var color:Color=BRAND[shop]
	draw_rect(Rect2(0,0,640,360),Color("#251a148f"))
	_box(Rect2(24,14,592,326),PAPER,LINE,11)
	_box(Rect2(30,20,580,39),color,color,7)
	draw_rect(Rect2(40,29,3,20),GOLD)
	_text(place.title,52,46,122,18,CREAM)
	_text(place.hours,180,44,125,12,GOLD)
	_text("보유  %d원" % _farm.coins,312,45,194,14,CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(CLOSE,GOLD if CLOSE.has_point(_hover) else PAPER,LINE,4)
	_text("닫기  Esc",524,44,77,12,color,HORIZONTAL_ALIGNMENT_CENTER)
	_store(place)
	for i in range(place.menu.size()): _dish(i,place.menu[i])
	var receipt:bool=_notice.get("ok",false)
	var quote:Dictionary=_notice if receipt else Food.preview(shop,selected,_farm)
	var caption:="식사 완료" if receipt else "실제 회복량"
	var gain:String=_gain(quote.gain)
	_text(caption+"    "+(gain if gain!="" else "없음"),39,262,384,13,color)
	_text(quote.message,39,282,384,12,MUTED)
	var label:="잘 먹었습니다" if receipt else ("먹기   %d원" % place.menu[selected].price)
	var shade:=color.lightened(0.09) if ORDER.has_point(_hover) else color
	_box(ORDER,shade if quote.ok else Color("#e8ddc3"),color if quote.ok else LINE)
	_text(label if quote.ok else "주문 불가",431,275,170,14,CREAM if quote.ok else MUTED,HORIZONTAL_ALIGNMENT_CENTER)
	draw_line(Vector2(39,300),Vector2(601,300),LINE,1)
	var controls:="↑↓ 또는 1~3   음식 고르기     ·     Enter   %s     ·     Esc   닫기" % ("닫기" if receipt else "주문")
	_text(controls,39,324,562,12,MUTED,HORIZONTAL_ALIGNMENT_CENTER)
