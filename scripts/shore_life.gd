extends RefCounted
## A working harbour, driven only by the shared clock and weather.
const Art = preload("res://scripts/minhwa_art.gd")
const HOUSE := Rect2(128,94,85,47)
const SHED := Rect2(121,239,50,37)
const RACK := Rect2(265,120,93,13)
const NET := Rect2(250,238,73,14)
const FISHER := Vector2(233,247)
const GREETING := "영수 아저씨 · "
const ROPE := Color("#634935")
const INK := Color("#293f49")
const IVORY := Color("#fff0c9")

static func awake(minute: int) -> bool:
	return minute >= 360 and minute < 1140

static func line(minute: int, weather: String) -> String:
	if not awake(minute): return ""
	if weather == "Rain": return GREETING + "비 오는 날엔 오징어도 쉬지. 저 처마 밑에 널어 뒀어."
	if weather == "Snow": return GREETING + "오늘은 매듭 하나 묶고, 손 한 번 녹이고. 허허."
	if weather == "Wind": return GREETING + "저기 깃발 좀 봐. 오늘은 배를 단단히 묶어 뒀지."
	if minute < 480: return GREETING + "방금 들어왔어. 갈매기들이 포구까지 따라오더라고."
	if minute < 720: return GREETING + "그물코 하나가 풀렸네. 요 녀석부터 꿰매고 밥 먹어야지."
	if minute < 960: return GREETING + "해풍에 꾸덕해진 오징어는 다리부터 뜯어야 제맛이지."
	return GREETING + "이슬 맺히기 전에 다 걷었어. 저녁엔 오징어 한 마리 구울까?"

static func draw(c: CanvasItem, minute: int, weather: String, t: float, dark: float) -> void:
	var windy := weather == "Wind"
	var wet := weather in ["Rain","Snow"]
	var lamps := dark > 0.2 or minute >= 1080 or wet
	var breeze := t * (3.1 if windy else 1.6)
	for b in [HOUSE,SHED,RACK,NET]:
		c.draw_rect(Rect2(b.position.x+1,b.end.y-4,b.size.x+5,7),Color("#4437284b"))
	Art.sprite(c,"homesteads",1,Rect2(112,58,117,85))
	Art.sprite(c,"homesteads",0,Rect2(106,205,79,73))
	Art.sprite(c,"market_life",1,Rect2(182,253,23,21))
	if lamps:
		_lamp(c, Vector2(221,119),t)
		_lamp(c, Vector2(180,250),t)
	_rack(c,breeze,not wet and minute>=480 and minute<960,windy)
	_net(c,t,awake(minute),wet)
	_boat(c,t,breeze,windy,lamps)
	if not wet and dark < 0.5:
		for i in range(3):
			var a := t*0.52+i*0.42
			var p := Vector2(530 + cos(a)*57,95 + i*16 + sin(a*1.6)*15).round()
			var wing := roundf(sin(t*5.2+i)*3.0)-1.0
			for side in [-1,1]:
				var mid := p+Vector2(4*side,wing)
				c.draw_line(p+Vector2.DOWN,mid+Vector2.DOWN,INK,2)
				c.draw_line(p,mid,Color.WHITE,2)
				c.draw_line(mid,p+Vector2(9*side,wing+2),Color.WHITE,1)
	elif wet:
		for i in range(24):
			var p := Vector2(450+posmod(i*43,155),61+fposmod(t*(28 if weather=="Snow" else 94)+i*49,229))
			c.draw_line(p,p+Vector2(-1,2 if weather=="Snow" else 6),Color("#edfbfeb3"),1)

static func _lamp(c: CanvasItem, p: Vector2, t: float) -> void:
	c.draw_circle(p,14+sin(t*3.8+p.x),Color("#ffc6521e"))
	c.draw_circle(p,7,Color("#ffaf3972"))
	c.draw_rect(Rect2(p-Vector2(3,5),Vector2(6,10)),ROPE)
	c.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),Color("#ed763e"))
	c.draw_rect(Rect2(p-Vector2(2,3),Vector2(4,6)),Color("#ffe69a"))

static func _post(c: CanvasItem, p: Vector2) -> void:
	c.draw_rect(Rect2(p-Vector2(2,37),Vector2(5,38)),ROPE)
	c.draw_rect(Rect2(p-Vector2(1,37),Vector2(2,35)),Color("#bc905a"))
	c.draw_rect(Rect2(p-Vector2(3,33),Vector2(7,4)),Color("#e6bc82"))

static func _rack(c: CanvasItem, breeze: float, drying: bool, windy: bool) -> void:
	_post(c,Vector2(266,133))
	_post(c,Vector2(356,133))
	c.draw_rect(Rect2(260,100,104,4),ROPE)
	c.draw_rect(Rect2(261,100,102,1),Color("#e2b77b"))
	for i in range(7):
		var p := Vector2(275+12*i,104)
		c.draw_rect(Rect2(p-Vector2(1,4),Vector2(3,6)),Color("#bb8453"))
		if not drying: continue
		var drift := roundf(sin(breeze+i*0.52)*(2.5 if windy else 1.0)) + (2.0 if windy else 0.0)
		var tip := p+Vector2(drift,13+i%3)
		c.draw_line(p,tip,Color("#905338"),8)
		c.draw_line(p,tip,Color("#f4cf9e"),6)
		c.draw_line(p+Vector2.RIGHT,tip+Vector2.RIGHT,IVORY,2)
		c.draw_line(tip-Vector2(4,0),tip+Vector2(4,0),Color("#c48159"),3)
		for n in [-3,0,3]:
			c.draw_line(tip+Vector2(n,1),tip+Vector2(n+drift,7-abs(n)),Color("#ffe2ab"),2)

static func _net(c: CanvasItem, t: float, working: bool, wet: bool) -> void:
	_post(c,Vector2(322,252))
	var pull := sin(t*3.5) if working else 0.0
	if working:
		c.draw_circle(FISHER,8,Color("#433e274d"))
		Art.sprite(c,"neighbors",4,Rect2(216,207+roundf(pull),34,40-roundf(pull)))
		if wet:
			c.draw_rect(Rect2(201,204,62,4),ROPE)
			c.draw_rect(Rect2(199,195,66,10),Color("#357c82"))
			for x in range(200,265,10):
				c.draw_rect(Rect2(x,195,4,11),Color("#bfdcc4"))
		c.draw_line(Vector2(237,230),Vector2(248+pull*3,227+pull*3),Color("#435760"),5)
		c.draw_circle(Vector2(248+pull*3,227+pull*3),3,Color("#efb380"))
	var last := Vector2(248+pull*3,227+pull*3)
	if not working:
		_post(c,Vector2(250,252))
		last = Vector2(250,221)
	for i in range(1,13):
		var u := i/12.0
		var end := Vector2(249+73*u,lerpf(227+pull*3 if working else 221,221,u)+9*sin(PI*u))
		c.draw_line(last,end,INK,2)
		for k in range(3):
			var row := Vector2(0,k*5)
			c.draw_line(last+row,end+row+Vector2(0,5),Color("#3e6466"),1)
			c.draw_line(end+row,last+row+Vector2(0,5),Color("#6b817a"),1)
		if i%2==0:
			c.draw_circle(end,2.5,Color("#ca5533"))
			c.draw_circle(end-Vector2(0,1),1.5,IVORY)
		last = end

static func _boat(c: CanvasItem, t: float, breeze: float, windy: bool, lamps: bool) -> void:
	var p := Vector2(529+roundf(sin(t*0.7)*5),212+roundf(sin(breeze)*(3.0 if windy else 1.6)))
	for i in range(7):
		var x := p.x-34+sin(i*5+t*1.9)*7
		c.draw_rect(Rect2(x,p.y+8+i*3,69-6*i,2),Color("#25485f62"))
		if lamps:
			c.draw_rect(Rect2(x+20,p.y+9+i*3,9-i,2),Color("#ffe09c85"))
	c.draw_line(Vector2(438,201),p+Vector2(-39,-5),ROPE,2)
	c.draw_rect(Rect2(434,194,7,12),ROPE)
	c.draw_rect(Rect2(433,196,9,4),Color("#f1c68e"))
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(-45,-13),p+Vector2(47,-13),p+Vector2(34,10),p+Vector2(-36,10)]),INK)
	c.draw_line(p+Vector2(-41,-7),p+Vector2(42,-7),IVORY,8)
	c.draw_line(p+Vector2(-38,-1),p+Vector2(39,-1),Color("#b74333"),5)
	c.draw_line(p+Vector2(-30,7),p+Vector2(31,7),Color("#43879d"),3)
	c.draw_rect(Rect2(p-Vector2(22,34),Vector2(31,21)),IVORY)
	for i in range(3):
		c.draw_rect(Rect2(p+Vector2(-20+i*10,-31),Vector2(8,11)),INK)
		c.draw_rect(Rect2(p+Vector2(-19+i*10,-30),Vector2(6,8)),Color("#ffcf71" if lamps else "#77b5c9"))
	c.draw_rect(Rect2(p-Vector2(25,38),Vector2(37,5)),Color("#ab4433"))
	c.draw_rect(Rect2(p-Vector2(25,38),Vector2(36,1)),Color("#ffd294"))
	c.draw_line(p+Vector2(17,-13),p+Vector2(17,-57),INK,3)
	c.draw_line(p+Vector2(17,-48),p+Vector2(40,-13),ROPE,1)
	c.draw_colored_polygon(PackedVector2Array([p+Vector2(17,-56),p+Vector2(32,-52+sin(breeze*2)*3),p+Vector2(17,-46)]),Color("#ec5a3c"))
	for x in [-27,0,26]:
		var tire := p+Vector2(x,-4)
		c.draw_circle(tire,6,INK)
		c.draw_circle(tire,3,Color("#d49f74"))
		c.draw_line(tire-Vector2(2,4),tire+Vector2(2,-4),Color("#7899a5"),1)
	if lamps: _lamp(c,p+Vector2(-16,-43),t)
