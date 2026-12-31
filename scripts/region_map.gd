extends Control
## Small, walkable rural districts. Each edge's trail marker is a deliberate
## transition point. Farm resources and the simulation clock remain with the host.
signal returned(exit_id: String)
signal mining_requested
signal fishing_requested(location: String)
signal rest_requested

const Actor = preload("res://scripts/rural_actor.gd")
const PetArt = preload("res://scripts/guardian_art.gd")
const Light = preload("res://scripts/seasonal_light.gd")

const INK := Color("#182b30")
const CREAM := Color("#fff2d2")
const GOLD := Color("#f2d58e")
const PLAY := Rect2(24,53,592,246)
const REACH := 33.0
const IDS := ["village","coast","creek","reservoir","backmountain","range","westfield","plain","meadow"]
const TITLES := {
	"village":"솔내마을","coast":"동쪽 바닷가","creek":"골짜기 계곡","reservoir":"산울 저수지와 댐",
	"backmountain":"마을 뒷산","range":"태백 산줄기","westfield":"서쪽 경작지","plain":"너른 고원 평야","meadow":"남서쪽 물빛 초원"}
const PALETTES := {
	"village":["#86aa6f","#a5bf7a","#d4bc8e"],
	"coast":["#b9c08d","#d0cc9c","#e4ceb3"],
	"creek":["#75a67c","#96bc86","#caba8f"],
	"reservoir":["#819d8b","#a7b997","#c7ba9c"],
	"backmountain":["#608c6c","#789f75","#b5a47c"],
	"range":["#90998a","#aeb1a0","#bcb19c"],
	"westfield":["#a6ac6c","#c5c58b","#d8bd87"],
	"plain":["#b4ba74","#d1cc8c","#c5ae7f"],
	"meadow":["#8db576","#b1c994","#c5b88b"]}
# Entrances are always open 34-pixel interaction zones. Opposing travel
# endpoints share the same edge or bridge and never spawn inside obstacles.
const GATES := {
	"village":[["farm",Vector2(45,180),"농장"],["coast",Vector2(595,180),"바닷가"]],
	"coast":[["village",Vector2(45,180),"솔내마을"]],
	"creek":[["farm",Vector2(320,67),"농장"],["reservoir",Vector2(320,285),"저수지"],["meadow",Vector2(45,143),"초원"]],
	"reservoir":[["creek",Vector2(320,67),"계곡"]],
	"backmountain":[["farm",Vector2(320,285),"농장"],["range",Vector2(320,67),"산줄기"]],
	"range":[["backmountain",Vector2(320,285),"뒷산"]],
	"westfield":[["farm",Vector2(595,180),"농장"],["plain",Vector2(45,180),"평야"],["meadow",Vector2(320,285),"초원"]],
	"plain":[["westfield",Vector2(595,180),"경작지"]],
	"meadow":[["westfield",Vector2(320,67),"경작지"],["creek",Vector2(595,143),"계곡"],["farm",Vector2(595,76),"농장"]],
}
# Obstacle rectangles mirror drawn solid houses, forests, water and fields.
const BLOCKERS := {
	"village":[Rect2(92,68,106,51),Rect2(266,68,105,51),Rect2(438,68,106,51),Rect2(120,241,116,42)],
	"coast":[Rect2(441,53,175,246),Rect2(544,55,72,244)],
	"creek":[Rect2(24,191,253,43),Rect2(362,191,254,43)],
	"reservoir":[Rect2(144,104,448,133),Rect2(24,267,124,32)],
	"backmountain":[Rect2(49,76,195,89),Rect2(402,77,188,92),Rect2(45,216,145,64),Rect2(462,220,109,59)],
	"range":[Rect2(55,69,207,82),Rect2(377,72,213,75),Rect2(74,215,119,59),Rect2(470,217,126,61)],
	"westfield":[Rect2(83,72,174,70),Rect2(382,71,180,72),Rect2(79,220,176,64),Rect2(384,220,178,65)],
	"plain":[Rect2(49,73,262,74),Rect2(354,76,230,68),Rect2(84,223,454,57)],
	"meadow":[Rect2(124,193,150,42),Rect2(274,211,168,44),Rect2(441,236,175,42)]}
const NPC := {
	"village":["마을 이장님",Vector2(243,184),"이웃과 인사하고 오일장에도 가 보렴. 장은 다섯 날 간격으로 열리지."],
	"coast":["해변지기",Vector2(366,182),"산길 끝에 닿는 동해야. 오늘은 파도 소리만 듣고 가렴."],
	"creek":["계곡 안내인",Vector2(107,103),"물살이 빠른 곳보다 잔잔한 곳에서 물고기를 기다려 보렴."],
	"reservoir":["댐 관리인",Vector2(359,269),"이곳은 산에서 흘러온 물이 모이는 곳이란다. 물가에서는 항상 조심하렴."],
	"backmountain":["산지기",Vector2(347,151),"봄 나물은 어린 싹을 남겨야 다음 해에도 만날 수 있단다."],
	"range":["산악 안내인",Vector2(286,151),"광산에는 위험한 곳이 있으니 체력과 마나를 챙겨 가렴."],
	"westfield":["텃밭 이웃",Vector2(318,170),"서쪽 농지의 흙은 햇빛을 듬뿍 받는다. 씨앗은 마을에서 준비해 오렴."],
	"plain":["고원 농부",Vector2(325,174),"큰 밭에서는 한 해의 수확을 기다리는 농부도 많단다."],
	"meadow":["초원지기",Vector2(357,115),"연못과 꽃밭에는 새와 작은 동물들이 자주 찾아오지. 천천히 걸어 보렴."]}
const SHOPS := [
	["동네 마트·씨앗",Vector2(145,135),"seeds"],
	["철물점·사료",Vector2(318,135),"feed"],
	["편의점·먹거리",Vector2(488,135),"food"],
	["중앙시장 오일장",Vector2(463,244),"market"],
]
const FISHING := {"creek":Vector2(442,172),"reservoir":Vector2(450,86)}
const MINE := Vector2(320,122)
var id := ""
var avatar := Vector2(45,180)
var facing := Vector2.DOWN
var walking := false
var pet_position := Vector2.ZERO
var suspended := false:
	set(value):
		suspended = value
		if value:
			_keys.clear()
			walking = false
var step_phase := 0.0
var message := ""
var _farm
var _font := SystemFont.new()
var _keys: Dictionary = {}
var _shop := ""
var _shop_seed := "carrot"
var _clock := 0.0
var _active := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	_font.allow_system_fallback = true
	close_region()

func open_region(farm, destination: String) -> bool:
	if not IDS.has(destination) or farm == null:
		return false
	_farm = farm
	_active = true
	_keys.clear()
	_shop = ""
	suspended = false
	_change(destination, "farm")
	show()
	set_process(true)
	return true

func close_region() -> void:
	_active = false
	suspended = false
	walking = false
	_shop = ""
	_keys.clear()
	_farm = null
	set_process(false)
	hide()

func market_day() -> bool:
	return _farm != null and _farm.day % 5 == 0

func _change(destination: String, origin: String) -> void:
	id = destination
	# If entering an area from a neighbour, place the player just inside
	# the corresponding trail. E will work again when the player approaches.
	for entry in GATES[id]:
		if entry[0] == origin:
			var gate: Vector2 = entry[1]
			var toward := (PLAY.get_center() - gate).normalized()
			avatar = (gate + toward * 13.0).round()
			pet_position = avatar + toward * 16.0
			message = TITLES[id] + "에 도착했습니다."
			queue_redraw()
			return
	avatar = Vector2(320,180)
	if blocked(avatar):
		avatar = GATES[id][0][1]
	pet_position = avatar
	message = TITLES[id] + "에 도착했습니다."
	queue_redraw()

func blocked(p: Vector2) -> bool:
	if not PLAY.grow(-6.0).has_point(p):
		return true
	for obstacle in BLOCKERS.get(id, []):
		if obstacle.grow(5.0).has_point(p):
			return true
	return false

func move(amount: Vector2) -> void:
	if not _active or suspended or not _shop.is_empty() or not amount.is_finite():
		return
	# Subdivision prevents tunnelling at high movement speed or low FPS.
	var dist := minf(amount.length(), 240.0)
	var unit := amount.normalized()
	var count := maxi(1, ceili(dist/4.0))
	var step := unit * dist / float(count)
	for n in range(count):
		var px := avatar + Vector2(step.x,0)

		if not blocked(px):
			avatar.x = px.x
		var py := avatar + Vector2(0,step.y)
		if not blocked(py):
			avatar.y = py.y
	if amount.length_squared() > 0.0:
		facing = amount.normalized()
	queue_redraw()

func _process(delta: float) -> void:
	if not _active or suspended:
		return
	_clock += delta
	var direction := Vector2(
		int(_held([KEY_D,KEY_RIGHT]))-int(_held([KEY_A,KEY_LEFT])),
		int(_held([KEY_S,KEY_DOWN]))-int(_held([KEY_W,KEY_UP])))
	if direction != Vector2.ZERO and _shop.is_empty():
		var previous_position := avatar
		move(direction.normalized() * float(_farm.rider.speed(_held([KEY_SHIFT]))) * delta)
		walking = avatar.distance_squared_to(previous_position) > 0.001
		step_phase += delta * float(_farm.rider.animation_rate(_held([KEY_SHIFT])))
	else:
		walking = false
		step_phase = 0.0
	# Spirits follow at a short trailing distance, including while riding.
	# They are companions, and do not block terrain or gates.
	var pet_goal := avatar - facing * (32.0 if _farm.rider.mounted else 25.0)
	pet_goal = pet_goal.clamp(PLAY.position + Vector2(12,12),PLAY.end - Vector2(12,12))
	pet_position = pet_position.move_toward(pet_goal,maxf(20.0,float(_farm.rider.speed(_held([KEY_SHIFT]))))*delta*1.6)
	queue_redraw()

func _held(keys: Array) -> bool:
	for key in keys:
		if _keys.get(key,false):
			return true
	return false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_keys.clear()

func _input(event: InputEvent) -> void:
	if not visible or not _active or suspended:
		return
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		_keys[key] = event.pressed
		if not event.pressed or event.echo:
			return
		if not _shop.is_empty():
			match key:
				KEY_ESCAPE, KEY_E: _shop = ""
				KEY_LEFT, KEY_A: _cycle_seed(-1)
				KEY_RIGHT, KEY_D: _cycle_seed(1)
				KEY_1: purchase("seeds")
				KEY_2: purchase("feed")
				KEY_3: purchase("food")
			queue_redraw()
			return
		match key:
			KEY_ESCAPE:
				var exit_id := id
				close_region()
				returned.emit(exit_id)
			KEY_E: interact()
			KEY_Z:
				_farm.rider.toggle_run()
				message = "빠른 이동 켜짐" if _farm.rider.running else "보통 이동"
			KEY_H: message = _farm.rider.toggle_mount()
			KEY_U: message = _farm.guardians.care(_farm.day)
			KEY_C: rest_requested.emit()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not _shop.is_empty():
			if Rect2(120,258,400,27).has_point(point):
				_shop = ""
			else:
				if _shop in ["seeds","market"] and Rect2(315,103,196,20).has_point(point):
					_cycle_seed(-1 if point.x<410 else 1)
				else:
					for index in range(3):
						if Rect2(120,125+index*40,400,33).has_point(point):
							purchase(["seeds","feed","food"][index])
			queue_redraw()
		elif point.distance_to(avatar) < REACH:
			interact()

func _near(point: Vector2) -> bool:
	return avatar.distance_to(point) <= REACH

func interact() -> void:
	if not _active or suspended or not _shop.is_empty():
		return
	for gate in GATES[id]:
		if _near(gate[1]):
			var destination: String = gate[0]
			if destination == "farm":
				var exit_id := id
				close_region()
				returned.emit(exit_id)
			else:
				_change(destination,id)
			return
	if id == "village":
		for shop in SHOPS:
			if _near(shop[1]):
				if shop[2] == "market" and not market_day():
					message = "오일장은 닷새마다 열립니다. 다음 장까지 %d일 남았어요." % (5 - _farm.day % 5)
				else:
					_shop = shop[2]
					_shop_seed = _farm.selected_crop
					if _farm.CROPS[_shop_seed].source != "shop":
						_shop_seed = "carrot"
					message = "구입할 물건을 골라 주세요."
				return
	if id == "range" and _near(MINE):
		close_region()
		mining_requested.emit()
		return
	if FISHING.has(id) and _near(FISHING[id]):
		fishing_requested.emit(id)
		return
	if NPC.has(id) and _near(NPC[id][1]):
		message = "%s: %s" % [NPC[id][0],NPC[id][2]]
		return
	message = "길 표시나 주민, 상점 곁에서 E를 누르세요."

func _cycle_seed(step: int) -> void:
	if _shop not in ["seeds","market"]:
		return
	var items: Array[String] = []
	for crop in _farm.CROPS:
		if _farm.CROPS[crop].source == "shop":
			items.append(crop)
	if not items.is_empty():
		_shop_seed = items[posmod(items.find(_shop_seed)+step,items.size())]
		message = "%s 씨앗 · %s" % [_farm.CROPS[_shop_seed].label,"지금 심을 수 있어요" if _farm.can_plant(_shop_seed) else "이 계절에는 파종할 수 없어요"]
	queue_redraw()

func purchase(type: String) -> bool:
	# Proximity and opening state are checked on every request. No purchases
	# from elsewhere, closed-market purchases, duplicates or negative costs.
	if not _active or suspended or id != "village" or _shop.is_empty():
		return false
	var allowed := false
	for station in SHOPS:
		if station[2] == _shop and _near(station[1]):
			allowed = _shop == "market" or _shop == type
	if not allowed or (_shop == "market" and not market_day()):
		message = "이 가게에서 지금 살 수 있는 물건을 골라 주세요."
		return false
	if type == "seeds":
		var before: int = _farm.coins
		message = _farm.buy_seeds(_shop_seed, 1)
		if _farm.coins < before:
			_farm.select_crop(_shop_seed)
			return true
		return false
	var product := "feed" if type == "feed" else ("rice_ball" if type == "food" else "")
	if product.is_empty():
		return false
	var price := (155 if _shop == "market" else 170) if type == "feed" else (100 if _shop == "market" else 120)
	if _farm.coins < price:
		message = "돈이 부족합니다."
		return false
	if not _farm.add_item(product,1):
		message = "보관함 공간이 부족합니다."
		return false
	_farm.coins -= price
	message = "%s 1개 구입 · -%d원" % ["사료" if type == "feed" else "보리주먹밥",price]
	return true

func hint() -> String:
	for gate in GATES.get(id,[]):
		if _near(gate[1]):
			return "E  %s 길" % gate[2]
	if id == "range" and _near(MINE):
		return "E  산중 광산 입장"
	if FISHING.has(id) and _near(FISHING[id]):
		return "E 낚시 · 기력 6 · 남은 횟수 %d" % _farm.fishing.remaining(_farm.day)
	if id == "village":
		for shop in SHOPS:
			if _near(shop[1]):
				return "E  %s" % shop[0]
	if NPC.has(id) and _near(NPC[id][1]):
		return "E  %s와 대화" % NPC[id][0]
	return "WASD 이동 · Shift 질주 · Z 전환 · H 승마 · Esc 농장 귀환"

func _r(bounds: Rect2, color: String) -> void:
	draw_rect(bounds,Color(color))

func _t(txt: String, pos: Vector2, w: float, pixels: int, color := CREAM, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(_font,pos,txt,align,w,pixels,color)

func _box(bounds: Rect2, fill: String, line: String) -> void:
	_r(bounds,fill)
	draw_rect(bounds,Color(line),false,1)

func _water(bounds: Rect2, sea := false) -> void:
	_r(bounds.grow(2),"#b6c4a0" if not sea else "#ebd6ac")
	_r(bounds,"#3a8093" if not sea else "#327a98")
	for i in range(36):
		var x := bounds.position.x + posmod(i*67, maxi(1,int(bounds.size.x)-14))
		var y := bounds.position.y + posmod(i*83,int(bounds.size.y)-4)
		var shimmer := 4 + posmod(i*37,10)
		_r(Rect2(x,y,shimmer,1),"#70bdc4" if sea else "#77b8b9")
		if (i + int(_clock*2.0)) % 5 == 0:
			_r(Rect2(x+3,y+2,3,1),"#c4d9cb")
	if sea:
		for y in range(int(bounds.position.y)+7,int(bounds.end.y),25):
			_r(Rect2(bounds.position.x,y,7,2),"#d8e4d8")

func _house(b: Rect2, i: int) -> void:
	_r(Rect2(b.position+Vector2(3,4),b.size),"#455f4b")
	_r(Rect2(b.position+Vector2(5,21),b.size-Vector2(10,21)),"#f0d2a0")
	var roof: String = ["#685249","#526b68","#736451","#786053"][i%4]
	_r(Rect2(b.position,Vector2(b.size.x,24)),roof)
	for x in range(int(b.position.x),int(b.end.x),8):
		_r(Rect2(x,b.position.y+3,2,17),"#414e48")
	_r(Rect2(b.position+Vector2(0,21),Vector2(b.size.x,3)),"#283e40")
	_r(Rect2(b.get_center().x-7,b.end.y-20,14,20),"#785843")
	for x in [b.position.x+14,b.end.x-31]:
		_box(Rect2(x,b.end.y-21,14,11),"#a8d7cb","#4b5f50")
		_r(Rect2(x+6,b.end.y-21,2,11),"#4b5f50")

func _pine(p: Vector2, kind: int) -> void:
	_r(Rect2(p+Vector2(-9,0),Vector2(19,4)),"#385744")
	_r(Rect2(p+Vector2(-2,-12),Vector2(5,17)),"#725640")
	for i in range(4):
		var hw := 3+i*3
		var y := -35+i*7
		_r(Rect2(p+Vector2(-hw,y),Vector2(hw*2+1,9)),["#2b5b49","#39795a","#47865f","#376b55"][i])
		_r(Rect2(p+Vector2(-hw+1,y),Vector2(hw+2,2)),"#a0b97e" if kind%3==0 else "#6a9b7a")

func _rock(b: Rect2, index: int) -> void:
	_r(Rect2(b.position+Vector2(3,7),b.size-Vector2(3,4)),"#5d665f")
	for y in range(int(b.position.y),int(b.end.y)-5,7):
		var inset := 10 if y < b.position.y+10 else 3
		_r(Rect2(b.position.x+inset,y,b.size.x-inset*2,7),["#777f77","#98a194","#b3b6a6"][posmod(y+index,3)])
	for n in range(7):
		_r(Rect2(b.position.x+4+posmod(n*47,int(b.size.x)-10),b.position.y+4+posmod(n*23,int(b.size.y)-8),8,2),"#c1c3ac")

func _field(b: Rect2) -> void:
	_box(b,"#8c684e","#d3ba88")
	for y in range(int(b.position.y)+5,int(b.end.y),12):
		_r(Rect2(b.position.x+4,y,b.size.x-8,2),"#c29b70")
		for x in range(int(b.position.x)+9,int(b.end.x)-5,12):
			_r(Rect2(x,y+2,3,4),"#3b7752")
			_r(Rect2(x-2,y+3,7,2),"#8bb25c")

func _person(p: Vector2, role: int, player := false) -> void:
	var swing := roundi(sin(step_phase)*2.0) if player else 0
	var color: String = ["#d7b474","#ae7073","#73aa99","#6d88a9"][role%4]
	_r(Rect2(p+Vector2(-7,0),Vector2(16,3)),"#4a6658")
	_r(Rect2(p+Vector2(-5,-7+swing),Vector2(4,8)),"#32484d")
	_r(Rect2(p+Vector2(1,-7-swing),Vector2(4,8)),"#32484d")
	_r(Rect2(p+Vector2(-7,-17),Vector2(14,12)),color)
	_r(Rect2(p+Vector2(-5,-26),Vector2(11,10)),"#edbd88")
	_r(Rect2(p+Vector2(-7,-29),Vector2(15,6)),"#654e3e")
	_r(Rect2(p+Vector2(-9,-26),Vector2(19,3)),"#d6b05d" if player else "#80765d")
	_r(Rect2(p+Vector2(3,-21),Vector2(2,2)),"#352e2e")

func _tag(p: Vector2, text: String, width := 96.0) -> void:
	_box(Rect2(p.x-width*0.5,p.y-16,width,16),"#243d36","#8ba17b")
	_t(text,Vector2(p.x-width*0.5,p.y-4),width,10,CREAM,HORIZONTAL_ALIGNMENT_CENTER)

func _draw() -> void:
	if not _active or id.is_empty():
		return
	var palette: Array = PALETTES[id].duplicate()
	match _farm.season_name():
		"Winter":
			palette[0] = "#c2cfc7" if id=="coast" else "#d1ddd3"
			palette[1] = "#ecf0dc"
			palette[2] = "#bbb8a1"
		"Autumn":
			palette[0] = "#" + Color(palette[0]).lerp(Color("#c1ad5f"),0.4).to_html(false)
			palette[1] = "#dbbd78"
		"Summer":
			palette[1] = "#a7c372"
	_r(Rect2(0,0,640,360),"#243831")
	_r(PLAY,palette[0])
	for y in range(57,298,16):
		for x in range(28,614,16):
			var mix := posmod(x*37+y*43+x*y,23)
			if mix % 3 == 0:
				_r(Rect2(x,y+2,4+mix%5,2),palette[1])
			if id in ["meadow","plain"] and mix==8 and _farm.season_name() != "Winter":
				_r(Rect2(x,y+4,2,5),"#68895c")
				_r(Rect2(x-1,y+2,4,2),"#f5dc9f" if x%3==0 else "#d9b9b7")
	# Worn tracks lead between landmarks.
	_r(Rect2(24,164,592,38),palette[2])
	_r(Rect2(301,53,38,246),palette[2])
	for b in BLOCKERS[id]:
		if id in ["coast","creek","reservoir","meadow"] and not (id=="reservoir" and b.position.y>250):
			_water(b,id=="coast")
		elif id=="village":
			_house(b,int(b.position.x))
		elif id in ["westfield","plain"]:
			_field(b)
		elif id=="backmountain":
			for x in range(int(b.position.x)+9,int(b.end.x)-6,19):
				for y in range(int(b.position.y)+22,int(b.end.y)-4,24):
					_pine(Vector2(x,y),x+y)
		else:
			_rock(b,int(b.position.x))
	if id=="creek":
		_box(Rect2(280,190,81,45),"#af8a59","#755b44")
		for y in range(194,235,5):
			_r(Rect2(280,y,81,1),"#796347")
	if id=="reservoir":
		_box(Rect2(144,237,448,12),"#aaa695","#635f60")
		for x in range(148,591,13):
			_r(Rect2(x,240,11,3),"#dbd0ab")
	if id=="village":
		_person(Vector2(145,137),0)
		_person(Vector2(318,137),1)
		_person(Vector2(488,137),2)
		for shop in SHOPS:
			_tag(shop[1]+Vector2(0,-33),shop[0],84)
		_box(Rect2(434,210,58,17),"#bf7b55" if market_day() else "#6b7562","#e4bd8c")
		_r(Rect2(440,227,46,10),"#806747")
		if market_day(): _person(Vector2(463,244),0)
		else: _tag(Vector2(463,262),"오늘은 휴장",78)
	if id=="range":
		_box(Rect2(MINE-Vector2(20,36),Vector2(40,38)),"#3f4948","#a6aea1")
		_r(Rect2(MINE-Vector2(12,27),Vector2(24,29)),"#172b31")
		_tag(MINE-Vector2(0,39),"산중 광산",80)
	if FISHING.has(id):
		var p: Vector2 = FISHING[id]
		_r(Rect2(p-Vector2(10,4),Vector2(20,8)),"#bd9a63")
		_tag(p-Vector2(0,4),"민물 낚시",76)
	if NPC.has(id):
		_person(NPC[id][1],2)
		_tag(NPC[id][1]-Vector2(0,31),NPC[id][0],88)
	for gate in GATES[id]:
		var p: Vector2 = gate[1]
		_box(Rect2(p-Vector2(10,10),Vector2(20,20)),"#a7986b","#f4e6a4")
		var arrow := (p-PLAY.get_center()).normalized()
		draw_colored_polygon(PackedVector2Array([p+arrow*7,p-arrow*5+arrow.orthogonal()*5,p-arrow*5-arrow.orthogonal()*5]),GOLD)
		_tag(p+Vector2(0,-12 if p.y>91 else 27),gate[2],78)
	if pet_position.y < avatar.y:
		_draw_pet()
	Actor.draw_actor(self,avatar.round(),facing,walking,step_phase,_farm.rider.mounted,_farm.rider.running or _held([KEY_SHIFT]))
	if pet_position.y >= avatar.y:
		_draw_pet()
	var darkness: float = Light.darkness(_farm.day,_farm.minute_of_day)
	if darkness>0.0:
		draw_rect(PLAY,Color(0.12,0.21,0.38,darkness*0.23))
	_box(Rect2(10,7,620,39),"#1c332c","#78926e")
	_t(TITLES[id],Vector2(22,23),190,17)
	_t("산골 둘레길",Vector2(22,39),170,10,Color("#9fc6ac"))
	_t("%s · %s원  ·  기력 %d" % [_farm.time_text(),_farm.coins,_farm.vitals.stamina],Vector2(285,30),331,12,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	_box(Rect2(10,304,620,48),"#203b33","#78926e")
	_t(hint(),Vector2(22,320),596,11,GOLD)
	_t(message,Vector2(22,338),596,12,CREAM)
	if not _shop.is_empty():
		_draw_shop()

func _draw_pet() -> void:
	var spirit: String = _farm.guardians.active
	if not spirit.is_empty():
		PetArt.draw_pet(self,pet_position.round(),spirit,_farm.guardians.stage(spirit),_clock*4.6,1 if avatar.x>=pet_position.x else -1)

func _draw_shop() -> void:
	_r(Rect2(0,0,640,360),"#0b211bb8")
	_box(Rect2(108,74,424,221),"#244635","#d9bf84")
	var header: String = "오늘의 오일장" if _shop=="market" else {"seeds":"동네 마트·씨앗","feed":"철물점·사료","food":"편의점·먹거리"}.get(_shop,"상점")
	_t(header,Vector2(126,100),380,16,GOLD)
	_t("보유금 %d원" % _farm.coins,Vector2(126,117),380,11,CREAM)
	if _shop in ["seeds","market"]:
		_t("← → 씨앗 종류",Vector2(315,117),196,11,GOLD,HORIZONTAL_ALIGNMENT_RIGHT)
	var crop: Dictionary = _farm.CROPS[_shop_seed]
	var rows: Array[String] = [
		"%s 씨앗 × 1 · %d원" % [crop.label,crop.seed_price],
		"사료 × 1 · %d원" % (155 if _shop=="market" else 170),
		"보리주먹밥 × 1 · %d원" % (100 if _shop=="market" else 120)]
	for i in range(3):
		var sold: bool = _shop=="market" or _shop==["seeds","feed","food"][i]
		_box(Rect2(120,125+40*i,400,33),"#45674b" if sold else "#35483d","#7e966d")
		_t("%d   %s" % [i+1,rows[i]] if sold else "이 가게에서는 판매하지 않습니다.",Vector2(132,147+40*i),376,12,CREAM if sold else Color("#a4b0a2"))
	_t(message,Vector2(120,253),400,10,GOLD)
	_box(Rect2(120,258,400,27),"#335449","#8ba17b")
	_t("Esc / E  상점 닫기",Vector2(120,276),400,11,CREAM,HORIZONTAL_ALIGNMENT_CENTER)
