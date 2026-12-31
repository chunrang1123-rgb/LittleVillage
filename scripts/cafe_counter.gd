extends RefCounted
## A window seat by the tea counter. The tea seller works from the player's
## own produce only after a second confirmation. No game state lives here.
const Art=preload("res://scripts/minhwa_art.gd")
const Food=preload("res://scripts/eateries.gd")
const Sun=preload("res://scripts/seasonal_light.gd")
const TABS:=["커피와 차","동네 간식","내 재료로 끓이기"]
const INK:=Color("#36271d")
const GREEN:=Color("#214737")
const PALE:=Color("#f9efd9")
const GOLD:=Color("#ffdc8c")
const TAN:=Color("#d5b783")
const TEA:=Color("#7c4426")
const QUIET:=Color("#70583e")
const CREAM:=Color("#fffaf0")
const HIGHLIGHT:=Color("#f8d99e")
const HEADING:=Color("#324e36")
const RIGHT:=260

static func tab_rect(index:int)->Rect2:
	return Rect2(RIGHT+index*104,70,135 if index==2 else 100,27)

static func row_rect(slot:int)->Rect2:
	return Rect2(RIGHT,102+slot*35,343,33)

static func _scene(c,dish:Dictionary,t:float)->void:
	# Mountains through a lattice window. Rain and snow fall behind the glass.
	var farm=c._farm
	var dark:=Sun.darkness(farm.day,farm.minute_of_day)
	var wet:bool=farm.weather_name() in ["Rain","Snow"]
	var sky:=Color("#c2dbe2" if wet else "#92cada").lerp(Color("#30395a"),dark)
	var sun:=Vector2(194,93)
	var quarter:String=farm.season_name()
	var distant:=Color("#90b09a" if not wet else "#91a2a6").lerp(Color("#43546a"),dark)
	var near:Color={"Spring":Color("#8fac67"),"Summer":Color("#537952"),"Autumn":Color("#b76a3a"),"Winter":Color("#e1e8e9")}[quarter]
	near=near.lerp(Color("#344442"),dark*0.8)
	c._box(Rect2(38,70,212,169),Color("#603c2b"),Color("#4d3324"),6)
	c.draw_rect(Rect2(44,76,200,102),sky)
	if not wet:
		c.draw_circle(sun,10,Color("#fff1be"))
		if dark>0.5: c.draw_circle(sun-Vector2(4,3),9,sky)
	for i in 66:
		var x:=44+3*i
		var h:=45+roundi(8*sin(i*0.11)+4*cos(i*0.22)+1.7*sin(i*3))
		var mid:=27+roundi(11*cos(i*0.15)+2.8*sin(i*0.81))
		c.draw_rect(Rect2(x,166-h,4,h+3),distant)
		c.draw_rect(Rect2(x,166-mid,4,mid+3),near)
		if quarter=="Winter": c.draw_rect(Rect2(x,166-h,4,3),Color("#dde6ec"))
		if i%3==0:
			var tint:=near.lightened(0.14 if i%2==0 else 0.03)
			c.draw_rect(Rect2(x,166-mid-4,4,6),tint)
			c.draw_rect(Rect2(x,166-mid-7,2,4),tint)
	if wet:
		for i in 30:
			var snow:bool=farm.weather_name()=="Snow"
			var y:=76+int(fposmod(t*(16 if snow else 67)+i*15.5,83))
			var at:=Vector2(48+(i*71)%187+(roundf(3*sin(i+t)) if snow else 0),y)
			if snow: c.draw_rect(Rect2(at,Vector2(2,2)),Color("#fefaf0ce"))
			else: c.draw_line(at,at+Vector2(-1,6),Color("#ebfffc99"),1)
	for x in [70,101,182,216]:
		c.draw_rect(Rect2(x,76,4,93),Color("#764936"))
	c.draw_rect(Rect2(44,110,200,4),Color("#764936"))
	c.draw_rect(Rect2(44,166,200,5),Color("#523121"))
	for y in [171,187,203]:
		c.draw_rect(Rect2(44,y,200,16),Color("#b77b47" if y!=187 else "#be8853"))
		c.draw_rect(Rect2(44,y,200,1),Color("#6a3c24"))
		c.draw_rect(Rect2(44,y+1,200,1),Color("#dda563"))
		for j in 4: c.draw_rect(Rect2(49+(y*37+j*41)%160,y+4+j*2,19,1),Color("#71391c36"))
	for x in [57,227]:
		c.draw_rect(Rect2(x,74,2,15),INK)
		c.draw_circle(Vector2(x+1,92),14,Color("#ffe99e44"))
		c.draw_rect(Rect2(x-7,86,16,15),Color("#6e381f"))
		c.draw_rect(Rect2(x-6,88,14,11),Color("#ffd178"))
		c.draw_rect(Rect2(x-2,88,5,11),Color("#ffe9b0"))
		c.draw_rect(Rect2(x,101,2,6),Color("#a93b27"))
	# Wild stems and a folded napkin frame the dish without covering the label.
	for i in 4:
		var tip:=Vector2(56+i*6,131+i%3*9)
		c.draw_line(Vector2(65,169),tip,GREEN,1.5)
		c.draw_circle(tip,3,Color("#ffb8b1" if quarter=="Spring" else "#eec877"))
	c.draw_rect(Rect2(58,157,16,18),Color("#efe4c5"))
	c.draw_rect(Rect2(59,160,14,2),Color("#64807e"))
	c.draw_rect(Rect2(199,180,29,14),Color("#ecd9ba"))
	c.draw_rect(Rect2(199,190,29,2),Color("#a35a42"))
	c.draw_set_transform(Vector2(144,195),0.0,Vector2(1.0,0.20))
	c.draw_circle(Vector2.ZERO,52,Color("#38251470"))
	c.draw_set_transform(Vector2.ZERO)
	Art.sprite(c,"cafe",dish.icon,Rect2(90,96,108,108))
	if dish.icon in [2,3,4,8,9,10]:
		for j in 3:
			var wave:=fposmod(t*0.58+j*0.33,1.0)
			var vapour:=PackedVector2Array()
			for k in 6:
				vapour.append(Vector2(130+j*12+roundf(cos(t*3+k*0.9+j)*2),126-wave*25-k*2))
			c.draw_polyline(vapour,Color(1,0.98,0.9,(1-wave)*0.86),1.7)
	c.draw_rect(Rect2(43,212,202,22),Color("#533421"))
	c._text(dish.note,46,227,196,11,PALE,HORIZONTAL_ALIGNMENT_CENTER)

static func draw(c)->void:
	var f=c._farm
	var place:Dictionary=Food.PLACES[Food.CAFE]
	var page:int=c.selected>>2
	var dish:Dictionary=place.menu[c.selected]
	var receipt:bool=c._notice.get("ok",false)
	var quote:Dictionary=c._notice if receipt else Food.preview(Food.CAFE,c.selected,f)
	c.draw_rect(Rect2(0,0,640,360),Color("#23190fc4"))
	c._box(Rect2(24,14,592,326),PALE,TAN,10)
	c._box(Rect2(30,20,580,39),GREEN,GREEN,7)
	c._text(place.title,43,46,111,18,CREAM)
	c._text("다온  ·  "+place.hours,159,45,163,12,GOLD)
	c._text("보유  %d원"%f.coins,328,45,181,13,CREAM,HORIZONTAL_ALIGNMENT_RIGHT)
	c._box(c.CLOSE,GOLD if c.CLOSE.has_point(c._hover) else PALE,TAN,5)
	c._text("닫기  Esc",524,44,77,12,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
	_scene(c,dish,c._cafe_clock)
	for i in 3:
		var tab:=tab_rect(i)
		var fill:=GREEN if page==i else (HIGHLIGHT if tab.has_point(c._hover) else Color("#eee0c1"))
		c._box(tab,fill,GREEN if page==i else TAN,5)
		c._text(TABS[i],tab.position.x,88,tab.size.x,12,CREAM if page==i else QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	var start:=page*4
	for i in range(start,mini(start+4,place.menu.size())):
		var row:=row_rect(i-start)
		var meal:Dictionary=place.menu[i]
		var on:bool=c.selected==i
		var y:=row.position.y
		c._box(row,HEADING if on else HIGHLIGHT if row.has_point(c._hover) else CREAM,HEADING if on else TAN,5)
		c._text(str(i-start+1),264,y+21,15,11,GOLD if on else QUIET,HORIZONTAL_ALIGNMENT_CENTER)
		Art.sprite(c,"cafe",meal.icon,Rect2(280,y+1,31,31))
		c._text(meal.name,316,y+21,142,13,CREAM if on else INK)
		var amount:="%d원"%meal.price
		if meal.has("tea"):
			var raw:String=Food.Kitchen.RECIPES[meal.tea].needs.keys()[0]
			amount="%s  %d / 1"%[meal.ingredient,f.item_count(raw)]
		c._text(amount,456,y+21,135,12,GOLD if on else TEA,HORIZONTAL_ALIGNMENT_RIGHT)
	if page==2:
		c._text("다온  “가져오신 재료 한 개면 돼요. 찻값은 제가 낼게요.”",261,230,342,12,GREEN,HORIZONTAL_ALIGNMENT_CENTER)
	var gain:String=c._gain(quote.gain)
	var caption:="회복 완료" if receipt else "실제 회복"
	c._text(caption+"     "+(gain if gain!="" else "없음"),39,262,384,13,GREEN)
	var note:String=quote.message
	if receipt: note="다온  “천천히 쉬다 가세요.”   "+note
	elif c._tea_confirm and quote.ok: note="내 %s 1개를 쓸까요?  Esc로 취소할 수 있어요."%dish.ingredient
	elif quote.ok and page!=2:
		note="다온  “비 그칠 때까지 앉았다 가세요.”" if f.weather_name()=="Rain" else "다온  “솔숲이 보이는 창가 자리로 모실게요.”"
	c._text(note,39,282,384,12,TEA if c._tea_confirm else QUIET)
	var label:="주문   %d원"%dish.price
	if page==2: label="네, 끓여 주세요" if c._tea_confirm else "내 재료 확인"
	if receipt: label="잘 먹었습니다" if page==1 else "잘 마셨습니다"
	var shade:=TEA if c._tea_confirm else GREEN
	c._box(c.ORDER,(shade.lightened(0.1) if c.ORDER.has_point(c._hover) else shade) if quote.ok else Color("#e8ddc3"),shade if quote.ok else TAN)
	c._text(label if quote.ok else "주문 불가",431,274,170,14,CREAM if quote.ok else QUIET,HORIZONTAL_ALIGNMENT_CENTER)
	c.draw_line(Vector2(39,300),Vector2(601,300),TAN,1)
	c._text("← →  메뉴판     ↑ ↓  음료·간식 선택     Enter  확인     Esc  "+("취소" if c._tea_confirm else "닫기"),39,324,562,12,QUIET,HORIZONTAL_ALIGNMENT_CENTER)
