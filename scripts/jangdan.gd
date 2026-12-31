extends Control
## A six-pulse exchange with the players in the market. The farm is read
## only on entry. Sound, animation and visual cues share one local clock.
signal closed
signal toggle_sound
const Art = preload("res://scripts/minhwa_art.gd")
const Synth = preload("res://scripts/outing_sounds.gd")
enum { READY, LISTEN, REPLY, DONE }
enum { BUK, JANGGU, GONG }
const BEAT := 2.0/3.0
const WINDOW := 0.29
const PATTERNS := [[0,1,0,0,1,0], [1,0,1,1,0,0], [0,0,1,0,1,1], [1,1,0,1,0,1]]
const EXIT := Rect2(508,10,118,26)
const PLAY := Rect2(224,290,192,30)
const MUSIC := Rect2(502,243,108,28)
const AGAIN := Rect2(224,321,192,26)
const PADS := [Rect2(32,291,178,51), Rect2(430,291,178,51)]
const INK := Color("#192e32")
const CREAM := Color("#fff0ce")
const HONEY := Color("#ffd47c")
const EDGE := Color("#4f3029")
const DYES := [Color("#b94d36"),Color("#216c7a")]
const LIGHTS := [Color("#ffb391"),Color("#86e7d8")]
var phase := READY
var hits := 0
var elapsed := 0.0
var listening := false
var pattern := 0
var _away := false
var _season := 0
var _time := 0.0
var _pulse := 0
var _caught := 0
var _impact := [0.0,0.0,0.0]
var _voices: Array[AudioStreamPlayer] = []
var _font := SystemFont.new()
var _box := StyleBoxFlat.new()

func _ready() -> void:
	hide()
	set_process(false)
	set_process_input(false)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	texture_filter = TEXTURE_FILTER_NEAREST
	_font.font_names = PackedStringArray(["Malgun Gothic","Noto Sans CJK KR","Apple SD Gothic Neo","Arial"])
	for i in range(3):
		var voice := AudioStreamPlayer.new()
		voice.volume_db = -12.0 if i==GONG else -7.0
		add_child(voice)
		_voices.append(voice)

func open_view(farm, sound_on: bool = true) -> void:
	_season = maxi(0,["Spring","Summer","Autumn","Winter"].find(farm.season_name()))
	pattern = 0
	_time = 0.0
	elapsed = 0.0
	hits = 0
	_caught = 0
	_impact.fill(0.0)
	phase = READY
	show()
	set_listening(sound_on)
	set_process(true)
	set_process_input(true)
	queue_redraw()

func close_view() -> void:
	if not visible: return
	hide()
	set_process(false)
	set_process_input(false)
	set_listening(false)
	closed.emit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_away = true
		for voice in _voices: voice.stop()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		_away = false

func _toggle() -> void:
	if toggle_sound.get_connections().is_empty(): set_listening(not listening)
	else: toggle_sound.emit()

func set_listening(enabled: bool) -> void:
	listening = enabled
	for i in range(_voices.size()):
		if not enabled: _voices[i].stop()
		elif visible and _voices[i].stream == null: _voices[i].stream = make_sample(i)
	queue_redraw()

# Original synthesized strikes. A short pitch fall and wood transient
# give way to the skin tone. The brass has deliberately inharmonic partials.
static func make_sample(kind: int) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8719+kind
	var mix := PackedFloat32Array()
	mix.resize(ceili(Synth.HZ*[0.56,0.37,0.75][kind]))
	match kind:
		BUK:
			Synth._gust(mix,rng,0,0.071,0.85,0.32)
			Synth._tone(mix,0,0.085,0.56,218,96)
			Synth._tone(mix,0,0.54,0.95,121,108)
			Synth._tone(mix,0,0.35,0.30,191,188)
		JANGGU:
			Synth._gust(mix,rng,0,0.06,1.3,0.82)
			Synth._tone(mix,0,0.071,0.44,940,530)
			Synth._tone(mix,0,0.34,0.64,273,241)
			Synth._tone(mix,0,0.22,0.32,455,443)
		GONG:
			Synth._gust(mix,rng,0,0.047,1.2,0.78)
			for hz in [695,711,1128,1601,2548]:
				Synth._tone(mix,0,0.74,660.0/hz,hz,hz-6.0)
	var peak := 0.001
	for sample in mix: peak = maxf(peak,absf(sample))
	var pcm := PackedByteArray()
	pcm.resize(mix.size()*2)
	for i in range(mix.size()): pcm.encode_s16(2*i,roundi(14500.0*mix[i]/peak))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = Synth.HZ
	clip.stereo = false
	clip.data = pcm
	return clip

func _strike(kind: int) -> void:
	_impact[kind] = 1.0
	if listening and DisplayServer.get_name()!="headless": _voices[kind].play()

func _start(next: bool) -> void:
	if next and phase==DONE: pattern = (pattern+1)%PATTERNS.size()
	phase = LISTEN
	elapsed = 0.0
	_caught = 0
	hits = 0
	_pulse = 0
	_impact.fill(0.0)
	_strike(GONG)

func _play(kind: int) -> void:
	if phase==LISTEN: return
	_strike(kind)
	if phase!=REPLY: return
	var i := roundi(elapsed/BEAT)-8
	if i<0 or i>=6 or absf(elapsed-(8+i)*BEAT)>WINDOW: return
	if kind!=PATTERNS[pattern][i] or _caught & (1<<i): return
	_caught |= 1<<i
	hits += 1

func _process(delta: float) -> void:
	if _away or not is_visible_in_tree(): return
	_time += delta
	for i in range(3): _impact[i] = maxf(0.0,_impact[i]-delta*3.5)
	if phase in [LISTEN, REPLY]:
		elapsed += delta
		var pulse := floori(elapsed/BEAT+0.00001)
		# Skip stale sounds after a slow frame instead of bursting them at once.
		if pulse>_pulse:
			_pulse = pulse
			if pulse<=6: _strike(PATTERNS[pattern][pulse-1])
			elif pulse>=14:
				phase = DONE
				_strike(GONG)
			elif phase==LISTEN:
				phase = REPLY
				_strike(GONG)
	queue_redraw()

func _input(event: InputEvent) -> void:
	if _away or not is_visible_in_tree(): return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		match key:
			KEY_ESCAPE: close_view()
			KEY_M: _toggle()
			KEY_SPACE, KEY_ENTER:
				if phase in [READY,DONE]: _start(true)
			KEY_R: _start(false)
			KEY_F: _play(BUK)
			KEY_J: _play(JANGGU)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2 = get_global_transform_with_canvas().affine_inverse()*event.position
		if EXIT.has_point(pos): close_view()
		elif MUSIC.has_point(pos): _toggle()
		elif AGAIN.has_point(pos): _start(false)
		elif PLAY.has_point(pos) and phase in [READY,DONE]: _start(true)
		elif PADS[BUK].has_point(pos) or Rect2(154,111,106,86).has_point(pos): _play(BUK)
		elif PADS[JANGGU].has_point(pos) or Rect2(380,111,106,86).has_point(pos): _play(JANGGU)

func _card(rect: Rect2, fill: Color, border: Color, radius := 6) -> void:
	_box.set_corner_radius_all(radius)
	_box.bg_color = fill
	_box.border_color = border
	_box.set_border_width_all(1)
	draw_style_box(_box,rect)

func _text(x: int, y: int, s: String, size_px: int, color: Color) -> void:
	var w := ceilf(_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x)+4
	draw_string(_font,Vector2(x-w/2,y),s,HORIZONTAL_ALIGNMENT_CENTER,w,size_px,color)

func _line(a: Vector2, b: Vector2, color: Color, width := 2.0) -> void:
	draw_line(a.round(),b.round(),color,width)

func _oval(x: int, y: int, rx: int, ry: int, fill: Color) -> void:
	for dy in range(-ry,ry+1):
		var dx := roundi(rx*sqrt(1.0-pow(float(dy)/(ry+0.25),2)))
		draw_rect(Rect2(x-dx,y+dy,dx*2+1,1),fill)

func _market() -> void:
	# A panoramic slice of the valley behind a makeshift plank stage.
	var src := Art.world_source_box("porch",_season)
	src = Rect2(src.position+src.size*Vector2(0.105,0.075),src.size*Vector2(0.79,0.34))
	draw_texture_rect_region(Art.world_texture("porch"),Rect2(0,0,640,156),src)
	Art.tile(self,1,Rect2(0,140,640,73))
	Art.sprite(self,"village_life",7,Rect2(84,32,134,107))
	Art.sprite(self,"village_life",7,Rect2(425,39,114,105))
	Art.sprite(self,"market_life",0,Rect2(-9,29,155,133))
	Art.sprite(self,"village_life",0,Rect2(486,27,167,131))
	draw_rect(Rect2(0,0,640,202),Color("#492f333d"))
	# Strung bunting sways slightly out of step.
	var last := Vector2(0,9)
	for i in range(22):
		var x := (i+1)*30
		var y := 9+roundi(37*sin(PI*x/640.0))
		var next := Vector2(x,y)
		var foot := (next+last)/2+Vector2(roundf(3*sin(_time*2+i*0.63)),14)
		_line(last,next,EDGE)
		draw_colored_polygon(PackedVector2Array([last+Vector2(3,0),next-Vector2(3,0),foot]),[HONEY,Color("#dd5537"),CREAM,Color("#318692"),Color("#243746")][i%5])
		last = next
	for i in range(4):
		var x: int = [57,120,520,585][i]
		var y := 187+roundi(2*sin(_time*4.7+i))
		_oval(x,183,27,5,Color("#381c2766"))
		Art.sprite(self,"neighbors",[7,8,14,5][i],Rect2(x-38,y-80,76,80),Color.WHITE,true,i<2)
	Art.sprite(self,"market_life",3,Rect2(-18,163,89,56))
	Art.sprite(self,"porch_objects",3,Rect2(549,152,102,61))
	_card(Rect2(138,160,364,44),EDGE,EDGE)
	for i in range(4):
		draw_rect(Rect2(142,162+9*i,356,8),[Color("#a55f38"),Color("#bc7949")][i%2])
		draw_rect(Rect2(143,162+9*i,354,1),Color("#dfab69"))
	_card(Rect2(155,169,330,26),Color("#a23d2d"),HONEY)

func _performer(x: int, kind: int, actor: int) -> void:
	var force: float = _impact[kind]
	var bob := roundi(1.5*sin(_time*4.71+kind*0.38)+4*force)
	var y := 151+roundi(3*force)
	_oval(x,183,44,7,Color("#2a11297f"))
	Art.sprite(self,"neighbors",actor,Rect2(x-62,68+bob,124,115),Color.WHITE,true,kind==JANGGU)
	if kind==BUK:
		# Rope-laced barrel with the hide tilted towards the player.
		_card(Rect2(x-33,y-7,67,30),Color("#a43a24"),EDGE)
		for j in range(7):
			var a := Vector2(x-31+j*9,y+2)
			_line(a,a+Vector2(5,19),HONEY)
			_line(a+Vector2(5,19),a+Vector2(9,2),CREAM)
		_oval(x,y+19,33,7,EDGE)
		_oval(x,y+17,32,6,Color("#853629"))
		_oval(x,y-5,35,16,EDGE)
		_oval(x,y-5,33,14,Color("#d58138"))
		_oval(x,y-5,29,11,CREAM)
		_oval(x,y-5,24,9,Color("#eeb86e"))
		_oval(x+2,y-4,22,8,Color("#f6cb8b"))
		for j in range(11):
			var angle := j*PI/10.0
			_oval(x+roundi(31*cos(angle)),y-4+roundi(12*sin(angle)),1,1,EDGE)
	else:
		# Janggu has two different heads and a narrow lacquered waist.
		for s in [-1,1]:
			var half := PackedVector2Array([Vector2(x,y-6),Vector2(x+s*34,y-20),Vector2(x+s*34,y+20),Vector2(x,y+6)])
			draw_colored_polygon(half,Color("#982e24"))
			for dy in [-16,-5,5,16]:
				var end := Vector2(x+s*35,y+dy)
				_line(end,Vector2(x,y+dy*0.61),HONEY)
				_line(end,Vector2(x,y-dy*0.61),Color("#d09b57"),1)
			_line(Vector2(x+s*19,y-14),Vector2(x+s*19,y+14),EDGE,4)
			_line(Vector2(x+s*19,y-14),Vector2(x+s*19,y+14),Color("#448981"),2)
			_oval(x+s*34,y,9,22,EDGE)
			_oval(x+s*34,y,7,20,Color("#efb368"))
			_oval(x+s*34,y,4,17,CREAM)
		draw_rect(Rect2(x-4,y-13,8,26),Color("#224c50"))
	var hand := Vector2(x-28,y-20) if kind==BUK else Vector2(x+21,y-22)
	var tip := Vector2(x-2,y-28+force*23) if kind==BUK else Vector2(x+53-force*15,y-43+force*38)
	_line(hand,tip,EDGE,5)
	_line(hand,tip,Color("#ffc77f"),2)
	_oval(hand.x,hand.y,6,5,EDGE)
	_oval(hand.x,hand.y-1,5,4,Color("#ffcc86"))
	if force>0: _spark(x-19 if kind==BUK else x+38,y-13,force,LIGHTS[kind])

func _spark(x: int, y: int, strength: float, color: Color) -> void:
	for i in range(7):
		var ray := Vector2.from_angle(-PI*(0.1+i*0.135))
		var start := Vector2(x,y)+ray*(12+23*(1-strength))
		_line(start,start+ray*(9*strength),Color(color,strength),3.0)

func _stage() -> void:
	_market()
	_oval(320,179,40,7,Color("#2a11297f"))
	var lift := roundi(_impact[GONG]*6+sin(_time*4.71)*2)
	Art.sprite(self,"neighbors",13,Rect2(264,58-lift,112,120))
	for j in range(5):
		_oval(319,143-lift,21-j*4,21-j*4,[EDGE,HONEY,Color("#e9a23b"),Color("#c7812d"),HONEY][j])
	_line(Vector2(351,156),Vector2(345-lift*4,121+lift*3),EDGE,4)
	_oval(345-lift*4,121+lift*3,5,5,Color("#9a432c"))
	if _impact[GONG]>0: _spark(293,150,_impact[GONG],HONEY)
	_performer(207,BUK,9)
	_performer(433,JANGGU,2)
	_card(Rect2(14,10,118,26),INK,HONEY)
	_text(73,28,"오일장  ·  풍물마당",12,CREAM)
	_card(EXIT,INK,HONEY)
	_text(567,28,"장터로    Esc",12,CREAM)

func _draw() -> void:
	_stage()
	draw_rect(Rect2(0,201,640,159),INK)
	draw_rect(Rect2(0,201,640,2),HONEY)
	var message := "북과 장구를 두드려 보세요. 한 소절 듣고 따라 치면 돼요."
	if phase==LISTEN: message = "우리 장단을 먼저 들어 봐요. 두 번째 꽹과리가 신호예요." if listening else "불이 들어오는 순서를 봐요. 두 번째 꽹과리가 신호예요."
	if phase==REPLY: message = "이제 같이 쳐요!  불이 들어오는 칸에 맞춰 F 또는 J를 눌러요."
	if phase==DONE:
		message = ["꽃잎이 장단에 맞춰 춤을 추네요.", "매미도 한 박자 거드네요.", "저기 감나무도 고개를 까딱하네요.", "북을 치고 나니 손이 다 따뜻하네요."][_season]
		if hits==6: message = "여섯 박자가 꼭 맞았어요. " + message
	_text(320,223,message,13,CREAM)
	var beat := elapsed/BEAT-(8.0 if phase==REPLY else 1.0)
	var current := roundi(beat) if phase==REPLY else floori(beat+0.00001)
	var active := phase in [LISTEN,REPLY]
	var hint: String = ["한 소절","들어 봐요","함께 쳐요","얼쑤!"][phase]
	_text(83,262,hint,13,HONEY)
	_card(MUSIC,Color("#25474a"),Color("#66897f"))
	_text(556,262,"M   소리 꺼짐" if not listening else "M   소리 켜짐",11,Color("#bfdbce"))
	for i in range(6):
		var kind: int = PATTERNS[pattern][i]
		var x := 170+60*i
		var hot := active and i==current and (phase!=REPLY or absf(beat-i)*BEAT<=WINDOW)
		var caught := (_caught & (1<<i))!=0
		var fill: Color = LIGHTS[kind] if hot or caught else DYES[kind]
		var rect := Rect2(x-25,239,50,38)
		if hot: _card(rect.grow(3),HONEY,HONEY)
		_card(rect,fill,LIGHTS[kind])
		var tint := INK if hot or caught else CREAM
		_text(x,255,["쿵","딱"][kind],13,tint)
		_text(x,270,["F","J"][kind],11,tint)
		if caught:
			_line(Vector2(x+9,259),Vector2(x+13,263),INK)
			_line(Vector2(x+13,263),Vector2(x+20,254),INK)
	if active:
		var dot := 170+60*beat
		draw_rect(Rect2(110,231,390,1),Color("#78948b"))
		_oval(roundi(dot),231,4,4,HONEY)
	for kind in range(2):
		var lit: bool = _impact[kind]>0
		var pad: Rect2 = PADS[kind]
		var x := roundi(pad.get_center().x)
		_card(pad,LIGHTS[kind] if lit else DYES[kind],LIGHTS[kind],10)
		_text(x,314,["F    북","J    장구"][kind],16,INK if lit else CREAM)
		_text(x,332,["쿵","딱"][kind],11,INK if lit else LIGHTS[kind])
	_card(PLAY,HONEY if not active else Color("#25474a"),HONEY)
	var action: String = ["Space   같이 놀기","꽹과리 신호 기다리기","F  ·  J    또는 양옆 누르기","Space   다음 장단"][phase]
	_text(320,310,action,12,CREAM if active else INK)
	_text(320,338,"R    같은 장단 다시",11,Color("#b5d6cc"))
