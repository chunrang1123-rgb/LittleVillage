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

func enter(state: State, quiet: bool, music_on: bool) -> void:
	farm = state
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
	reveal = maxf(reveal-delta,0.0)
	_update_sound()
	queue_redraw()

func _input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseMotion:
		if event.relative.length()>1.0: reveal = 2.6
		return
	if event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: leave()
	elif event is InputEventKey:
		get_viewport().set_input_as_handled()
		if not event.pressed or event.echo: return
		var code: int = event.physical_keycode if event.physical_keycode else event.keycode
		if code in [KEY_Y,KEY_ESCAPE,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_W,KEY_S]:
			leave()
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
		_caption(Rect2(507,322,117,24),"Y  /  Esc   일어나기",Color("#fff6df"),11)
	if age<4.2:
		_caption(Rect2(126,321,368,25),note,Color("#fff6df"),11)
