extends Control
## The stove previews work until plating. The farm owns the only exchange,
## recipe discovery and eating transaction, shared with the book and porch.
signal returned

const State = preload("res://scripts/game_state.gd")
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const Supper = preload("res://scripts/porch_meal.gd")
const Sounds = preload("res://scripts/hearth_sounds.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Room = preload("res://scripts/interior_art.gd")
const MINUTES := 10
const PAGE := 6
const COLD := ["cook_cucumber_soup","cook_lettuce_salad","cook_olchaengi"]
const INK := Color("#183e36")
const CREAM := Color("#fff3d8")
const GOLD := Color("#ffcd7b")
const SAGE := Color("#bcdcc2")
const RED := Color("#a1492d")
const BUTTON := Rect2(449,287,173,42)
const INGREDIENTS := {
	"potato":["jangteo",8],"corn":["jangteo",9],"buckwheat":["jangteo",10],"frostleaf":["jangteo",11],
	"carrot":["crops",3],"springbell":["supplies",11],"honeybean":["crops",5],"ember_pumpkin":["crops",6],
	"moonroot":["wildfoods",5],"tomato":["supplies",10],"cucumber":["supplies",10],"pepper":["supplies",10],
	"lettuce":["crops",12],"zucchini":["crops",13],"shiitake":["implements",8],"rice_ball":["bapsang",14],
	"old_ginseng":["wildfoods",8],"milk":["supplies",4],"goat_milk":["supplies",4],
	"egg":["implements",7],"duck_egg":["supplies",5],"silkie_egg":["supplies",5]
}
enum { MENU, BOARD, STOVE, SERVED, DONE }
var farm: State
var supper := Supper.new()
var listening := false
var effect := AudioStreamPlayer.new()
var phase := MENU
var pantry := false
var dishes: Array[String] = []
var choice := 0
var dish := ""
var message := ""
var elapsed := 0.0
var started := 0

func _ready() -> void:
	size = Vector2(640,360)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = false
	effect.volume_db = -8.0
	add_child(effect)
	hide()

func open(f: State) -> void:
	farm = f
	supper.setup(f)
	_menu(false)
	show()

func close() -> void:
	hide()
	effect.stop()
	supper.setup(null)
	farm = null
	phase = MENU
	dish = ""

func _sound(id: String) -> void:
	if listening and DisplayServer.get_name() != "headless":
		effect.stream = Sounds.sound(id)
		effect.play()

func _menu(bag: bool, keep := "") -> void:
	phase = MENU
	pantry = bag
	started = farm.day
	dishes.clear()
	if pantry:
		for id in Kitchen.RECIPES.keys()+Supper.READY:
			if farm.item_count(id)>0: dishes.append(id)
	else:
		var later: Array[String] = []
		for id in Kitchen.recipe_ids(farm.day):
			if farm.can_cook_meal(id): dishes.append(id)
			else: later.append(id)
		dishes.append_array(later)
	_select(maxi(0,dishes.find(keep)))

func _select(row: int) -> void:
	choice = 0 if dishes.is_empty() else posmod(row,dishes.size())
	dish = "" if dishes.is_empty() else dishes[choice]
	message = ""
	queue_redraw()

func _stocked(id: String) -> bool:
	for ingredient in Kitchen.RECIPES[id].needs:
		if farm.item_count(ingredient)<Kitchen.RECIPES[id].needs[ingredient]: return false
	return true

func _reason() -> String:
	if dish.is_empty(): return "아직 차릴 음식이 없어요. Tab으로 요리책을 펼쳐요."
	if pantry: return "" if farm.item_count(dish)>0 else "다 먹었어요."
	if dish in Kitchen.MARKET_ART and not farm.kitchen.learned(dish):
		return "첫날과 장날, 8시부터 18시 전에 중앙시장에서 배워요."
	# Lifestyle days continue past midnight. Never roll into morning in a modal.
	if farm._active_offset()+MINUTES>=State.ACTIVE_MINUTES-0.000001:
		return "두 시에 잠들기 전에 다 만들 수 없어요. 내일 다시 와요."
	if not _stocked(dish): return "재료가 모자라요. Tab으로 미리 만든 음식을 볼 수 있어요."
	if not farm.can_cook_meal(dish): return "가방에 음식을 담을 자리를 비워 주세요."
	return ""

func _confirm() -> void:
	message = ""
	if pantry and dish.is_empty():
		_menu(false)
		return
	if phase==DONE:
		_menu(pantry,dish)
		return
	if phase==SERVED:
		var count := farm.item_count(dish)
		message = supper.eat(dish)
		if farm.item_count(dish)<count:
			phase = DONE
			_sound("serve")
		return
	message = _reason()
	if not message.is_empty():
		if phase!=MENU:
			var why := message
			_menu(pantry,dish)
			message = why
		return
	match phase:
		MENU:
			phase = SERVED if pantry else BOARD
			_sound("serve" if pantry else "chop")
		BOARD:
			phase = STOVE
			_sound("chop" if dish in COLD else "fire")
		STOVE:
			if elapsed<_cook_time(): return
			var count := farm.item_count(dish)
			var note := farm.cook_meal(dish)
			if farm.item_count(dish)==count:
				_menu(false,dish)
				message = note
				return
			farm.tick(float(MINUTES)/State.GAME_MINUTES_PER_SECOND)
			phase = SERVED
			_sound("serve")
	elapsed = 0.0

func _cook_time() -> float:
	if dish in COLD: return 0.75
	return 1.6 if dish in Kitchen.TEA_ART else 1.25

func handle(key: int) -> void:
	if not visible or farm==null: return
	if key==KEY_ESCAPE:
		close()
		returned.emit()
		return
	if farm.day!=started:
		_menu(false)
		message = "날이 바뀌어 요리책을 다시 펼쳤어요."
	elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_E,KEY_SPACE]:
		_confirm()
	elif phase==MENU:
		match key:
			KEY_TAB: _menu(not pantry)
			KEY_UP,KEY_W: _select(choice-1)
			KEY_DOWN,KEY_S: _select(choice+1)
			KEY_LEFT,KEY_A: _select(maxi(0,choice-PAGE))
			KEY_RIGHT,KEY_D: _select(mini(dishes.size()-1,choice+PAGE))
	elif key==KEY_BACKSPACE or (phase==SERVED and key==KEY_TAB):
		_menu(pantry,dish)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouseButton or not event.pressed: return
	accept_event()
	if event.button_index==MOUSE_BUTTON_RIGHT: handle(KEY_ESCAPE)
	elif event.button_index==MOUSE_BUTTON_WHEEL_UP: handle(KEY_UP)
	elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: handle(KEY_DOWN)
	elif event.button_index==MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if Rect2(491,0,149,42).has_point(p): handle(KEY_ESCAPE)
		elif BUTTON.has_point(p): handle(KEY_ENTER)
		elif phase==MENU and Rect2(400,43,223,33).has_point(p): handle(KEY_TAB)
		elif phase==MENU and Rect2(400,78,223,PAGE*27).has_point(p):
			var i := choice/PAGE*PAGE+floori((p.y-78)/27)
			if i<dishes.size(): _select(i)

func _process(delta: float) -> void:
	if not visible or farm==null: return
	var old := elapsed
	elapsed += delta
	if phase==STOVE and dish not in COLD and old<0.56 and elapsed>=0.56: _sound("boil")
	if phase in [BOARD,STOVE,SERVED]: queue_redraw()

func _line(x:int,y:int,w:int,t:String,px:int,c:Color,center:=false) -> void:
	var font := get_theme_default_font()
	while px>9 and font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w: px-=1
	draw_string(font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func _plate(id: String, box: Rect2) -> void:
	if id in Kitchen.MARKET_ART:
		Art.sprite(self,"jangteo",Kitchen.MARKET_ART[id],box)
	elif id in Kitchen.TEA_ART:
		Art.sprite(self,"cafe",Kitchen.TEA_ART[id],box)
	else:
		var frame := 10
		if id=="cook_shiitake_rice": frame=8
		elif id in ["cook_carrot_omelette","cook_tomato_egg"]: frame=9
		elif id.ends_with("pancake"): frame=11
		elif id=="cook_trout_grill": frame=12
		elif id in ["cook_zucchini_noodles","cook_cucumber_soup"]: frame=13
		elif id=="rice_ball": frame=14
		elif id=="redbean_porridge": frame=15
		elif id in ["cook_lettuce_salad","cook_deodeok_grill","cook_green_bean_snack"]: frame=5
		Art.sprite(self,"bapsang",frame,box)

func _steam(x:int,y:int) -> void:
	for i in 12:
		var t := fposmod(0.53*elapsed+float(i)*0.264,1.0)
		var p := Vector2(x+i%3*11-10+sin(t*5+i)*5,y-t*45)
		draw_circle(p,1.5+t*4.0,Color(1,0.98,0.94,0.55*(1.0-t)))

# Small houses keep their hearth. Remodeled kitchens use a countertop
# burner under a cast iron pan or an enamel soup pot.
func _burner(hot: bool) -> void:
	var pan := dish.ends_with("pancake") or dish.ends_with("grill") or dish in ["cook_carrot_omelette","cook_tomato_egg","cook_jeonbyeong"]
	for row in [[38,180,115,57,0x432927],[40,182,111,43,0x868185],[44,183,103,40,0x242632],[41,227,109,7,0x575160],[44,229,17,3,0xdf8c51],[135,228,8,5,0xf5dfa8]]:
		draw_rect(Rect2(row[0],row[1],row[2],row[3]),Color.hex((int(row[4])<<8)|255))
	for y in [208,205]:
		draw_set_transform(Vector2(96,y),0,Vector2(1,0.33))
		draw_circle(Vector2.ZERO,38,Color("#171926") if y==208 else Color("#423943"))
		if hot:
			draw_arc(Vector2.ZERO,35,0,TAU,42,Color("#62dff0"),5)
			draw_arc(Vector2.ZERO,31,0,TAU,42,Color("#ec834c"),2)
	draw_set_transform(Vector2.ZERO)
	if pan:
		draw_line(Vector2(112,186),Vector2(168,157),Color("#252535"),10)
		draw_line(Vector2(133,173),Vector2(168,155),Color("#c87a3c"),6)
		draw_line(Vector2(133,171),Vector2(168,153),Color("#f5c877"),2)
	else:
		draw_rect(Rect2(42,171,109,9),Color("#3e2e26"))
		draw_rect(Rect2(53,161,87,33),Color("#7d3829"))
		draw_rect(Rect2(57,162,79,31),Color("#c95936"))
		draw_rect(Rect2(62,162,6,30),Color("#f5a14f"))
	var top := 182 if pan else 161
	draw_set_transform(Vector2(96,194),0,Vector2(1,0.35))
	draw_circle(Vector2.ZERO,44,Color("#212332") if pan else Color("#aa4a2a"))
	draw_set_transform(Vector2(96,top),0,Vector2(1,0.39))
	draw_circle(Vector2.ZERO,47,Color("#181b28"))
	draw_circle(Vector2.ZERO,45,Color("#a3adb2") if pan else CREAM)
	draw_circle(Vector2.ZERO,42,Color("#332b34") if pan else Color("#b47e4b"))
	if hot:
		draw_circle(Vector2.ZERO,37,Color("#d79741") if pan else Color("#f4c977"))
		for i in 22:
			var pos := Vector2.RIGHT.rotated(i*2.4)*(4+i*1.31)+Vector2(0,sin(elapsed*6+i*2)*3)
			draw_circle(pos,2+i%4,[Color("#bd4a26"),Color("#4f8037"),CREAM][i%3])
			if i%3==0: draw_circle(pos+Vector2(7,2),1.5+sin(elapsed*12+i),Color("#fff9ecab"))
	draw_set_transform(Vector2.ZERO)
	if hot: _steam(93,top-5)

func _counter() -> void:
	var tier := farm.interior.finish
	Room.room(self,Rect2(16,43,375,225),tier,3,farm._season_index(),farm.minute_of_day)
	for i in 4:
		Room.item(self,["sink","cabinet","stove","cabinet"][i],Rect2(48+80*i,140,75,26),0,mini(tier,2),1.05)
	Room.item(self,"plant",Rect2(31,136,28,36),0,1,1.15)
	Room.item(self,"vase",Rect2(324,136,26,23),0,0,1.25)
	draw_rect(Rect2(26,187,355,71),Color("#472c28"))
	for row in 5:
		var y := 188+12*row
		draw_rect(Rect2(28,y,351,11),Color("#bd7842") if row%2==0 else Color("#ae6538"))
		draw_rect(Rect2(28,y,351,1),Color("#d99a5b"))
		for x in range(40+row*4,339,45):
			draw_rect(Rect2(x,y+4+row%3,32,1),Color("#5b2e2250"))
	draw_rect(Rect2(28,249,351,3),Color("#efae6d"))
	if phase in [SERVED,DONE] or pantry:
		Art.sprite(self,"bapsang",4 if phase==DONE or dish.is_empty() else 5,Rect2(100,152,200,97))
		if phase!=DONE and not dish.is_empty():
			_plate(dish,Rect2(160,139,80,76))
			if phase==SERVED and dish not in COLD: _steam(196,165)
		return
	var hot := phase==STOVE and dish not in COLD
	if tier>0: _burner(hot)
	else:
		var frame := (2 if elapsed>=_cook_time() else 1) if hot else 0
		Art.sprite(self,"bapsang",frame,Rect2(42,123,117,118))
		if hot: _steam(99,150)
	draw_rect(Rect2(169,190,187,49),Color("#78472d"))
	draw_rect(Rect2(169,188,187,46),Color("#ffcd84"))
	draw_rect(Rect2(173,192,179,38),Color("#edb66f"))
	if phase==STOVE:
		if dish in Kitchen.TEA_ART:
			Art.sprite(self,"cafe",12,Rect2(217,148,84,76))
			_steam(256,170)
		else:
			_plate(dish,Rect2(216,146+sin(elapsed*6)*2,91,79))
		return
	var needs: Array = Kitchen.RECIPES[dish].needs.keys()
	for i in needs.size():
		var id: String = needs[i]
		var box := Rect2(180+i*79 if needs.size()>1 else 222,158,76,66)
		if id.begins_with("fish_"): Art.catch_sprite(self,id,Rect2(box.position+Vector2(0,22),Vector2(76,43)))
		else:
			var icon: Array = INGREDIENTS.get(id,["bapsang",3])
			Art.sprite(self,icon[0],icon[1],box)
	if phase==BOARD:
		var lift := absf(sin(elapsed*9))*12
		if needs[0] in ["egg","duck_egg","silkie_egg","milk","goat_milk"] or dish in Kitchen.TEA_ART:
			Art.sprite(self,"jangteo",13,Rect2(273,144-lift,59,57))
		else:
			draw_set_transform(Vector2(232 if needs.size()>1 else 280,177-lift),PI)
			Art.sprite(self,"implements",14,Rect2(-29,-29,58,58))
			draw_set_transform(Vector2.ZERO)

func _recipe_list() -> void:
	draw_rect(Rect2(400,43,224,225),CREAM)
	draw_rect(Rect2(400,43,224,32),Color("#e8cca1"))
	_line(413,65,128,"보관한 음식" if pantry else "제철 요리책",15,INK)
	_line(537,64,77,"Tab  요리책" if pantry else "Tab  가방",12,INK,true)
	for r in PAGE:
		var i := choice/PAGE*PAGE+r
		if i>=dishes.size(): break
		var id := dishes[i]
		var y := 78+r*27
		var selected := i==choice
		if selected: draw_rect(Rect2(405,y,214,26),INK)
		_plate(id,Rect2(410,y+2,25,21))
		_line(442,y+18,122,supper.title(id),13,CREAM if selected else INK)
		var status := "가능" if farm.can_cook_meal(id) else "부족"
		if id in Kitchen.MARKET_ART and not farm.kitchen.learned(id): status="배우기"
		if pantry: status=str(farm.item_count(id))
		elif status=="부족" and _stocked(id): status="가방 꽉 참"
		_line(566,y+18,49,status,11,GOLD if selected else RED if status!="가능" and not pantry else INK,true)
	if dishes.is_empty(): _line(416,152,192,"아직 비어 있어요.",13,INK,true)
	_line(410,258,202,"↑↓ 고르기   ·   ←→ 쪽   %d / %d"%[choice/PAGE+1,maxi(1,ceili(dishes.size()/float(PAGE)))],11,INK,true)

func _steps() -> void:
	var stage := phase-1
	var steps := ["손질하기","불에 익히기","상에 올리기","식사 마침"]
	if dish in COLD: steps[1]="시원하게 차리기"
	if dish in Kitchen.TEA_ART: steps=["차 준비하기","차 우리기","찻잔에 따르기","차 한 잔 마침"]
	draw_rect(Rect2(400,43,224,225),CREAM)
	_line(415,72,194,supper.title(dish),17,INK)
	if pantry:
		_plate(dish,Rect2(466,82,90,65))
	for i in range(2 if pantry else 0,4):
		var y := 93+35*i
		if i==stage: draw_rect(Rect2(410,y-2,204,31),INK)
		_line(421,y+19,178,"%02d    %s"%[i-1 if pantry else i+1,steps[i]],14,GOLD if i==stage else INK)
	if phase==STOVE:
		draw_rect(Rect2(411,246,202,5),Color("#d7c3a2"))
		draw_rect(Rect2(411,246,202*minf(1.0,elapsed/_cook_time()),5),Color("#c66b39"))
	elif phase!=DONE: _line(413,254,198,"Backspace   요리책으로",11,INK,true)

func _ingredients() -> String:
	if pantry or phase in [SERVED,DONE]:
		return "가방에 있는 양    %d%s"%[farm.item_count(dish),"잔" if dish in Kitchen.TEA_ART else "인분"]
	var parts := PackedStringArray()
	for id in Kitchen.RECIPES[dish].needs:
		parts.append("%s %d/%d"%[supper._ingredient(id),farm.item_count(id),Kitchen.RECIPES[dish].needs[id]])
	return "보유 / 필요     "+"    ·    ".join(parts)

func _draw() -> void:
	if not visible or farm==null: return
	draw_rect(Rect2(0,0,640,360),INK)
	_line(18,28,245,"우리 집 부엌    /    "+supper.meal_time()+"상",17,CREAM)
	_line(276,27,198,"%s %d일    ·    %s"%[["봄","여름","가을","겨울"][farm._season_index()],(farm.day-1)%28+1,farm.time_text().right(5)],13,GOLD)
	_line(496,27,123,"Esc   집으로",13,CREAM,true)
	_counter()
	if phase==MENU: _recipe_list()
	else: _steps()
	var prompt := "Enter   상 차리기" if pantry else "Enter   손질하기"
	var hint := ""
	if not dish.is_empty():
		var spec: Dictionary = Kitchen.RECIPES.get(dish,State.FOODS.get(dish))
		_line(18,294,185,supper.title(dish),16,GOLD)
		_line(208,293,220,"기력 +%d    체력 +%d    마나 +%d"%[spec.stamina,spec.health,spec.mana],12,SAGE)
		_line(18,318,409,_ingredients(),13,CREAM)
		hint = "한 끼에 게임 시간 %d분  ·  완성하기 전에는 재료를 쓰지 않아요."%MINUTES
		if pantry: hint="만들어 둔 음식을 꺼내 먹으면 재료와 시간이 들지 않아요."
		if phase==BOARD:
			prompt = "Space   불 켜기"
			if dish in COLD: prompt="Space   시원하게 담기"
			if dish in Kitchen.TEA_ART: prompt="Space   물 끓이기"
			hint = "백년산삼 한 뿌리를 모두 써요." if dish=="cook_ginseng_tea" else spec.tip
		elif phase==STOVE:
			prompt = "Enter   완성하기" if elapsed>=_cook_time() else "조금만 더…"
			hint = "완성하면 재료와 게임 시간 %d분을 사용해요."%MINUTES
		elif phase==SERVED:
			prompt = "Enter   마시기" if dish in Kitchen.TEA_ART else "Enter   먹기"
			hint = "Esc로 나가면 가방에 그대로 보관해요."
		elif phase==DONE:
			prompt = "Enter   목록으로"
		elif not _reason().is_empty():
			hint = _reason()
			prompt = "준비가 필요해요"
			if dish in Kitchen.MARKET_ART and not farm.kitchen.learned(dish): prompt = "장터에서 배우기"
			elif not pantry and not _stocked(dish): prompt = "재료 부족"
	else:
		hint = _reason()
		prompt = "Tab   요리책"
	if not message.is_empty(): hint=message
	_line(18,344,605,hint,13,GOLD if not message.is_empty() else SAGE)
	var blocked := phase==MENU and not dish.is_empty() and not _reason().is_empty()
	draw_rect(BUTTON,SAGE if blocked else GOLD)
	_line(449,314,173,prompt,14,INK,true)
