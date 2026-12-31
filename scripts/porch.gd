extends Control
## Sitting costs nothing and grants nothing. The farm owns the passage of time.
signal closed
signal toggle_sound
const State = preload("res://scripts/game_state.gd")
const Art = preload("res://scripts/minhwa_art.gd")
const Sun = preload("res://scripts/seasonal_light.gd")
const Companion = preload("res://scripts/guardian_art.gd")
const SCENES := ["Spring","Summer","Autumn","Winter"]
const SEASONS := ["봄","여름","가을","겨울"]
const NOTES := ["바람이 한 번 불 때마다 꽃잎이 장독에 내려앉는다.",
	"덩굴손이 처마 끝까지 올라왔다. 어제는 한 뼘 아래였는데.",
	"줄에 꿴 감들이 하루가 다르게 작아진다.",
	"건넛집 굴뚝에 연기가 오른다. 저 집도 불을 땠나 보다."]
const Supper = preload("res://scripts/porch_meal.gd")
const Sounds = preload("res://scripts/hearth_sounds.gd")
const MARKET_STEPS := {
	"cook_ongsimi":["감자 앙금을 섞어 손바닥으로 동글동글 빚는다.", "옹심이가 하나둘 국물 위로 떠오른다.", "옹심이 뜨기"],
	"cook_olchaengi":["옥수수를 곱게 갈아 물에 갠다.", "되직해진 옥수수죽을 구멍 뚫린 바가지에 붓는다.", "찬물에 내리기"],
	"cook_kotdeung":["메밀 반죽을 밀어 굵직하게 썬다.", "표고 향이 우러난 국물에 면을 풀어 넣는다.", "국수 담기"],
	"cook_jeonbyeong":["배추를 송송 썰고 메밀 반죽을 묽게 갠다.", "얇게 부친 메밀전에 배춧소를 얹는다.", "돌돌 말기"],
}
const MEAL_BUTTON := Rect2(174,13,128,24)
const PREV := Rect2(116,32,42,47)
const NEXT := Rect2(482,32,42,47)
const ACTION := Rect2(148,317,344,30)
enum { REST, CHOOSE, CUT, SIMMER, SERVED, FULL }
var supper := Supper.new()
var effect := AudioStreamPlayer.new()
var phase := REST
var since := 0.0
var choice := 0
var dishes: Array[String]=[]
var dish := ""
var reply := ""
var farm: State
var age := 0.0
var reveal := 0.0
var gentle := false
var listening := false
var ambience := AudioStreamPlayer.new()
var sound := ""
var card := StyleBoxFlat.new()
var season := 0
var weather := ""
var note := ""

func _ready() -> void:
	hide()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_STOP
	card.bg_color = Color("#192e2fea")
	card.border_color = Color("#f1d394a8")
	card.set_border_width_all(1)
	card.set_corner_radius_all(7)
	add_child(ambience)
	effect.volume_db=-7.0
	add_child(effect)

func enter(state: State, quiet: bool, music_on: bool) -> void:
	farm = state
	supper.setup(farm)
	phase=REST
	since=0.0
	age = 0.0
	reveal = 4.2
	gentle = quiet
	season = SCENES.find(farm.season_name())
	weather = farm.weather_name()
	note = NOTES[season]
	if weather == "Rain": note = "처마에서 떨어지는 빗물이 돌계단에 작은 웅덩이를 팠다."
	elif weather == "Snow": note = "아침에 쓸어 둔 길이 벌써 하얗다."
	elif _night() and season < 3: note = "집집마다 불이 하나둘 켜지고, 풀벌레 소리가 가까워진다."
	show()
	listening = music_on
	_update_sound()
	queue_redraw()

func leave() -> void:
	if not visible: return
	hide()
	phase=REST
	effect.stop()
	supper.setup(null)
	ambience.stop()
	ambience.stream = null
	sound = ""
	farm = null
	closed.emit()

func has_ambience() -> bool:
	return ambience.stream != null

func set_listening(on: bool) -> void:
	listening = on
	ambience.stream_paused = not on
	if not on: effect.stop()

func _night() -> bool:
	return Sun.darkness(farm.day,farm.minute_of_day) > 0.48

func _update_sound() -> void:
	var next := "rain" if weather=="Rain" else ("evening" if _night() and season!=3 else "day")
	if next == sound: return
	sound = next
	var path := "res://assets/audio/porch_" + sound + ".ogg"
	if not ResourceLoader.exists(path): return
	var stream = load(path)
	if not stream is AudioStreamOggVorbis: return
	ambience.stop()
	stream.loop = true
	ambience.stream = stream
	ambience.volume_db = -11.0 if season==3 else -1.5
	if DisplayServer.get_name()!="headless":
		ambience.play()
	set_listening(listening)

func advance(delta: float) -> void:
	if not visible: return
	age += delta
	var previous := since
	since += delta
	if phase==SIMMER and previous<0.76 and since>=0.76: _sound("boil")
	reveal = maxf(reveal-delta,0.0)
	_update_sound()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible: return
	if phase!=REST:
		_meal_input(event)
		return
	if event is InputEventMouseMotion:
		if event.relative.length()>1.0: reveal = 2.6
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index==MOUSE_BUTTON_LEFT and reveal>0.0 and MEAL_BUTTON.has_point(event.position):
			_choose_supper()
		elif event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: leave()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		if code in [KEY_Y,KEY_ESCAPE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_W,KEY_S]:
			leave()
		elif code==KEY_F: _choose_supper()
		elif code==KEY_M:
			toggle_sound.emit()
		else: reveal = 3.0

func _outside(t: float, dark: float) -> void:
	var rain := weather=="Rain"
	var snow := weather=="Snow"
	if rain or snow:
		var amount := 105 if rain else 74
		for i in range(amount):
			var speed := (189.0+float(i%7)*18) if rain else 16.0+float(i%5)*5.0
			var y := fposmod(float(i*93)+t*speed,243.0)+21.0
			var drift := -y*0.15 if rain else 8.0*sin(t*1.25+i*7.1)
			var p := Vector2(fposmod(i*169.21+drift,560.0)+40.0,y).round()
			if rain: draw_line(p,p+Vector2(-1,7),Color(0.82,0.94,1,0.40),1.0)
			else: draw_rect(Rect2(p,Vector2.ONE*(1+i%3)),Color(1.0,0.99,0.98,0.82))
	elif season in [0,2]:
		var leaf := Color("#ffe3ec") if season==0 else Color("#e99036")
		for i in range(13):
			var sway := sin(i*1.4+t*2.3)
			var y := fposmod(i*67.9+t*(10+i%5),242.0)
			var x := 44.0+fposmod(i*129.4+y*0.56+10*sway,548.0)
			draw_rect(Rect2(x,20+y,2.5,1.8+sway),leaf)
	if dark > 0.2 and season==1 and not rain:
		for i in range(16):
			var point := Vector2(80+i*31+sin(i+t*0.82)*9,209+sin(i*3.71+t*0.51)*38)
			var strength := (0.52+0.46*sin(t*1.78+i*1.63))*dark
			draw_circle(point,4.0,Color(0.89,1.0,0.29,0.23*strength))
			draw_circle(point,1.35,Color(1.0,1.0,0.53,strength))

func _caption(bounds: Rect2, line: String, shade: Color, font_size: int) -> void:
	draw_style_box(card,bounds)
	draw_string(get_theme_default_font(),bounds.position+Vector2(0,16),line,HORIZONTAL_ALIGNMENT_CENTER,bounds.size.x,font_size,shade)

func _draw() -> void:
	if farm==null or not visible: return
	var dark := Sun.darkness(farm.day,farm.minute_of_day)
	var dusk := Sun.twilight(farm.day,farm.minute_of_day)
	var t := 0.0 if gentle else age
	var light := Color.WHITE.lerp(Color("#9db2ca"),0.50 if weather=="Rain" else 0.0)
	light = light.lerp(Color("#ffbf89"),dusk*0.38).lerp(Color("#42547f"),dark*0.88)
	draw_rect(Rect2(0,0,640,360),Color("#283d3e"))
	Art.sprite(self,"porch",season,Rect2(0,0,640,360),light,false)
	_outside(t,dark)
	var warm := Color.WHITE.lerp(Color("#c9ae98"),dark*0.88)
	draw_set_transform(Vector2(515,9),sin(t*1.92)* (0.12 if weather=="Wind" else 0.047))
	Art.sprite(self,"porch_objects",2,Rect2(-16,0,32,72),warm)
	draw_set_transform(Vector2.ZERO)
	if phase!=REST:
		_draw_supper(t,warm)
		return
	for i in range(3):
		draw_set_transform(Vector2(289,315),0,Vector2(1,0.2))
		draw_circle(Vector2.ZERO,43-i*5,Color(0.13,0.07,0.09,0.18))
	draw_set_transform(Vector2.ZERO)
	Art.sprite(self,"porch_objects",0,Rect2(249,207,80,110+sin(t*1.75)*0.7),warm)
	var id: String = farm.guardians.active
	if not id.is_empty():
		Companion.draw_pet(self,Vector2(375,312),id,farm.guardians.stage(id),t*1.75,-1,1.5)
	if farm.home_level>=2:
		Art.sprite(self,"porch_objects",1,Rect2(139,247,83,76),warm)
		for i in range(11):
			var progress := fposmod(i*0.27+t*0.47,1.0)
			var x := 159+(i%2)*12+sin(progress*5.0+t*1.45)*3
			draw_rect(Rect2(x,271-24*progress,2.5,3.0),Color(1,0.98,0.91,0.52*(1-progress)))
	if farm.home_level>=3:
		Art.sprite(self,"porch_objects",3,Rect2(504,230,103,96),warm)
	if reveal>0.0:
		_caption(Rect2(16,13,151,24),"%s %d일    %s   ·   툇마루" % [SEASONS[season],farm.season_day(),farm.time_text().right(5)],Color("#ffe8b3"),11)
		_caption(MEAL_BUTTON,"F   "+supper.meal_time()+"상 차리기",Color("#fff2b3"),11)
		_caption(Rect2(507,322,117,24),"Y  /  Esc   일어나기",Color("#fff6df"),11)
	if age<4.2:
		_caption(Rect2(126,321,368,25),note,Color("#fff6df"),11)

func _sound(id: String) -> void:
	if not listening or DisplayServer.get_name()=="headless": return
	effect.stream=Sounds.sound(id)
	effect.play()

func _choose_supper() -> void:
	phase=CHOOSE
	choice=0
	since=0.0
	reply=""
	dishes=supper.options()
	dish=dishes[0] if not dishes.is_empty() else ""
	queue_redraw()

func _rest_again() -> void:
	effect.stop()
	phase=REST
	reveal=3.5
	queue_redraw()

func _cycle(delta: int) -> void:
	if phase!=CHOOSE or dishes.is_empty(): return
	choice=posmod(choice+delta,dishes.size())
	dish=dishes[choice]
	reply=""
	queue_redraw()

func _no_fire() -> bool:
	return dish in ["cook_cucumber_soup","cook_lettuce_salad"]

func _do_meal() -> void:
	if dish.is_empty() or phase==FULL:
		_rest_again()
		return
	if phase==SERVED:
		var stock:=farm.item_count(dish)
		reply=supper.eat(dish)
		if farm.item_count(dish)<stock: phase=FULL
		return
	if phase==CHOOSE and supper.needs_fire(dish):
		phase=CUT
		since=0.0
		_sound("chop")
		return
	if phase==CUT and not _no_fire():
		phase=SIMMER
		since=0.0
		_sound("fire")
		return
	if phase==SIMMER and since<1.35: return
	# This is the only cooking commit. Walking away earlier is free.
	var answer:=supper.prepare(dish)
	if farm.item_count(dish)<1:
		_choose_supper()
		reply=answer
		return
	phase=SERVED
	since=0.0
	_sound("serve")
	reply=""

func _meal_input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event.echo or not event.pressed: return
		var key: int=event.physical_keycode if event.physical_keycode else event.keycode
		match key:
			KEY_Y: leave()
			KEY_ESCAPE,KEY_F: _rest_again()
			KEY_M: toggle_sound.emit()
			KEY_LEFT,KEY_A: _cycle(-1)
			KEY_RIGHT,KEY_D: _cycle(1)
			KEY_ENTER,KEY_SPACE,KEY_KP_ENTER: _do_meal()
	elif event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if not event.pressed: return
		if event.button_index==MOUSE_BUTTON_RIGHT: _rest_again()
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if PREV.has_point(event.position): _cycle(-1)
			elif NEXT.has_point(event.position): _cycle(1)
			elif ACTION.has_point(event.position): _do_meal()
			elif Rect2(531,13,99,27).has_point(event.position): _rest_again()
	queue_redraw()

func _icon_for_food() -> int:
	if dish=="cook_shiitake_rice": return 8
	if dish=="rice_ball": return 14
	if dish=="redbean_porridge": return 15
	if dish=="cook_trout_grill": return 12
	if dish in ["cook_zucchini_noodles","cook_cucumber_soup"]: return 13
	if dish.ends_with("pancake"): return 11
	if dish in ["cook_carrot_omelette","cook_tomato_egg"]: return 9
	if "soup" in dish or "stew" in dish or "porridge" in dish or "steamed" in dish: return 10
	return 5

func _steam(p: Vector2,t: float) -> void:
	for i in range(16):
		var f:=fposmod(i*0.219+t*0.51,1.0)
		draw_circle(p+Vector2(i%3*9-10+sin(f*6+i)*5,-34*f),1.3+f*3,Color(1.0,0.98,0.93,0.41*(1-f)))

func _draw_supper(t: float,warm: Color) -> void:
	var ink:=Color("#fff3d4")
	var honey:=Color("#ffdd90")
	var action:="Space   툇마루로"
	var heading:=supper.meal_time()+"상"
	var sub:="가방에 바로 차릴 음식이 없네요. 바람이나 쐴까요?"
	var served:=phase in [SERVED,FULL]
	var tea := dish in State.Kitchen.TEA_ART
	var market := dish in State.Kitchen.MARKET_ART
	if not dish.is_empty():
		heading+="   ·   "+supper.title(dish)
		sub=supper.detail(dish)
		if phase==CHOOSE:
			heading+="     %d / %d" % [choice+1,dishes.size()]
			action="Space   재료 손질하기" if supper.needs_fire(dish) else "Space   상에 올리기"
		if phase==CUT:
			action="Space   버무려 상에 올리기" if _no_fire() else "Space   아궁이에 불 지피기"
			sub="도마에 내려앉는 칼끝 소리가 경쾌하다."
		if phase==SIMMER:
			sub="타닥타닥, 잔가지에 붙은 불이 솥 아래로 번진다." if since<0.85 else "뚜껑 사이로 고소한 냄새가 새어 나온다."
			action="조금만 더 익히자" if since<1.35 else "Space   한 그릇 만들기  ·  "+supper.detail(dish)
		if served:
			sub="할머니    “"+supper.line(dish)+"”"
			if phase==SERVED: action="Space   먹기      ·      Esc   가방에 두기"
			else: action="Space   툇마루로"
		if tea:
			if phase==CHOOSE:
				action="Space   차 준비하기" if supper.needs_fire(dish) else "Space   찻잔 놓기"
			if phase==CUT:
				action="Space   물 끓이기"
				sub="재료를 손질하고 찻주전자를 꺼냈다."
			if phase==SIMMER:
				sub="따뜻한 김을 따라 차 향기가 퍼진다."
				action="조금 더 우려내자" if since<1.35 else "Space   한 잔 따르기  ·  "+supper.detail(dish)
			if phase==SERVED: action="Space   마시기      ·      Esc   가방에 두기"
		if market:
			if phase==CUT: sub=MARKET_STEPS[dish][0]
			if phase==SIMMER:
				sub=MARKET_STEPS[dish][1]
				if since>=1.35: action="Space   "+MARKET_STEPS[dish][2]+"  ·  "+supper.detail(dish)
	if not reply.is_empty() and phase!=FULL: sub=reply
	draw_rect(Rect2(0,0,640,360),Color(0.08,0.10,0.08,0.10))
	if served:
		Art.sprite(self,"bapsang",6,Rect2(149,173+1.3*sin(t*1.8),128,132),warm)
		Art.sprite(self,"bapsang",7,Rect2(364,172+1.4*sin(t*2.1),125,132),warm)
		Art.sprite(self,"bapsang",5,Rect2(242,198,155,122),warm)
		if phase==SERVED and market:
			Art.sprite(self,"jangteo",State.Kitchen.MARKET_ART[dish],Rect2(284,184,72,72),warm)
			if dish!="cook_olchaengi": _steam(Vector2(318,206),t)
		elif phase==SERVED and tea:
			Art.sprite(self,"cafe",State.Kitchen.TEA_ART[dish],Rect2(292,194,56,56),warm)
			_steam(Vector2(318,206),t)
		elif phase==SERVED and _icon_for_food()!=5:
			Art.sprite(self,"bapsang",_icon_for_food(),Rect2(289,205,60,44),warm)
			if not _no_fire() and dish!="rice_ball": _steam(Vector2(320,207),t)
		if phase==FULL: _caption(Rect2(103,102,434,25),reply,ink,11)
	else:
		var icon:=0 if phase!=SIMMER else (1 if since<0.85 else 2)
		if phase==SIMMER:
			for j in range(6): draw_circle(Vector2(252,272),26+j*10,Color(1,0.55,0.09,0.065+0.02*sin(t*5+j)))
		Art.sprite(self,"bapsang",icon,Rect2(177,158,156,153),warm)
		if icon==2: _steam(Vector2(255,185),t)
		Art.sprite(self,"bapsang",4,Rect2(337,214,142,96),warm)
		var food:=3 if phase!=CHOOSE or dish.is_empty() else _icon_for_food()
		if tea:
			Art.sprite(self,"cafe",State.Kitchen.TEA_ART[dish] if phase==CHOOSE else 12,Rect2(364,168+sin(t*4),88,88),warm)
			if phase==SIMMER: _steam(Vector2(410,177),t)
		elif market:
			# The market's ingredient and utensil frames carry over to the home table.
			var frame: int = State.Kitchen.MARKET_ART[dish]
			if phase==CUT: frame+=8
			elif phase==SIMMER: frame+=12
			Art.sprite(self,"jangteo",frame,Rect2(364,168+2*sin(t*4),88,88),warm)
		else:
			Art.sprite(self,"bapsang",food,Rect2(362,174,94,81),warm)
		if phase==CUT and not tea and not market:
			Art.sprite(self,"implements",14,Rect2(410,158+7*sin(t*15),54,54),warm)
		if phase==CHOOSE and dishes.size()>1:
			_caption(Rect2(116,46,42,25),"◀",honey,13)
			_caption(Rect2(482,46,42,25),"▶",honey,13)
	if not farm.guardians.active.is_empty():
		Companion.draw_pet(self,Vector2(535,299),farm.guardians.active,farm.guardians.stage(farm.guardians.active),t*1.5,-1,1.45)
	_caption(Rect2(18,13,90,24),farm.time_text().right(5),ink,11)
	_caption(Rect2(531,13,94,24),"Esc   툇마루",ink,11)
	draw_style_box(card,Rect2(162,17,316,71))
	draw_string(get_theme_default_font(),Vector2(168,45),heading,HORIZONTAL_ALIGNMENT_CENTER,304,15,honey)
	draw_string(get_theme_default_font(),Vector2(166,71),sub,HORIZONTAL_ALIGNMENT_CENTER,308,11,ink)
	_caption(Rect2(148,319,344,26),action,honey,11)
