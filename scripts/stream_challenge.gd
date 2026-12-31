extends Control
## Optional fishing overlay. The host pauses the farm and resolves exactly
## one cast after completed. Cancelling is free. No inventory or RNG here.
signal completed(success: bool)
signal cancelled

const DURATIONS := [4.2, 3.6, 3.9]
const HITS_REQUIRED := 2
const FEEDBACK_TIME := 0.56
const SLOW_RATE := 0.55
const CARD := Rect2(62, 17, 516, 326)
const CREEK := Rect2(81, 69, 478, 154)
const SPEED_BUTTON := Rect2(344, 30, 111, 27)
const CANCEL_BUTTON := Rect2(462, 30, 97, 27)
const PULL_BUTTON := Rect2(81, 270, 478, 36)
const FISH_LEFT := 119.0
const FISH_RIGHT := 521.0
const ZONE_LEFT := 274.0
const ZONE_RIGHT := 366.0
const INK := Color("#173043")
const CREAM := Color("#fff0c8")
const MINT := Color("#b1ebd6")
const AMBER := Color("#ffcc78")

var round_index := 0
var score := 0
var elapsed := 0.0
var slow := false
var _active := false
var _paused := false
var _feedback := 0.0
var _session_time := 0.0
var _hits: Array[bool] = []
var _prior_focus: Control
var _progress: Label
var _speed_label: Label
var _pull_label: Label
var _tip: Label
var _cue: AudioStreamPlayer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	font.allow_system_fallback = true
	var panel_theme := Theme.new()
	panel_theme.default_font = font
	theme = panel_theme
	_label(Rect2(81, 28, 100, 31), "계곡 낚시", 19, CREAM)
	_progress = _label(Rect2(188, 31, 148, 26), "", 13, MINT)
	_speed_label = _label(SPEED_BUTTON, "", 12, CREAM, true)
	_label(CANCEL_BUTTON, "취소  [Esc]", 12, CREAM, true)
	_tip = _label(Rect2(81, 228, 478, 35), "", 15, CREAM, true)
	_pull_label = _label(PULL_BUTTON, "", 14, CREAM, true)
	_label(Rect2(81, 310, 478, 24), "두 번 맞히면 숙련 보너스가 생겨요. 실패해도 일반 낚시로 이어집니다.", 11, MINT, true)
	if DisplayServer.get_name() != "headless":
		_cue = AudioStreamPlayer.new()
		_cue.volume_db = -14.0
		_cue.stream = _make_bite_sound()
		add_child(_cue)
	close_challenge()

func _label(bounds: Rect2, text: String, point_size: int, tint: Color, centered := false) -> Label:
	var label := Label.new()
	label.position = bounds.position
	label.size = bounds.size
	label.text = text
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", tint)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	add_child(label)
	return label

func open_challenge() -> void:
	if _active:
		return
	_prior_focus = get_viewport().gui_get_focus_owner()
	round_index = 0
	score = 0
	elapsed = 0.0
	_session_time = 0.0
	_feedback = 0.0
	_hits.clear()
	_paused = false
	_active = true
	show()
	set_process(true)
	grab_focus()
	_refresh()

func close_challenge() -> void:
	_active = false
	set_process(false)
	if is_instance_valid(_cue):
		_cue.stop()
	if has_focus():
		release_focus()
	hide()
	if is_instance_valid(_prior_focus) and _prior_focus.is_visible_in_tree() and _prior_focus.focus_mode != Control.FOCUS_NONE:
		_prior_focus.grab_focus()
	_prior_focus = null

func round_duration() -> float:
	return DURATIONS[round_index]

func fish_x() -> float:
	var fraction := clampf(elapsed / round_duration(), 0.0, 1.0)
	return lerpf(FISH_LEFT, FISH_RIGHT, 1.0 - fraction if round_index == 1 else fraction)

func in_zone() -> bool:
	var x := fish_x()
	return x >= ZONE_LEFT and x <= ZONE_RIGHT

func _notification(what: int) -> void:
	# Never spend a cast just because the player switched windows.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _active:
		_paused = true
		_refresh()

func _input(event: InputEvent) -> void:
	if not _active or not visible:
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if not event.is_pressed() or event.is_echo():
		return
	var cancel := false
	var change_speed := false
	var pull := false
	if event is InputEventKey:
		var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		cancel = key == KEY_ESCAPE
		change_speed = key == KEY_S
		pull = key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]
	elif event.button_index == MOUSE_BUTTON_LEFT:
		var point: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		cancel = CANCEL_BUTTON.has_point(point)
		change_speed = SPEED_BUTTON.has_point(point)
		pull = PULL_BUTTON.has_point(point) or CREEK.has_point(point)
	if cancel:
		close_challenge()
		cancelled.emit()
	elif change_speed:
		slow = not slow
		_refresh()
	elif pull:
		if _paused:
			_paused = false
			_refresh()
		elif _feedback <= 0.0:
			_judge(in_zone())

func _judge(hit: bool) -> void:
	_hits.append(hit)
	if hit:
		score += 1
	if _hits.size() == DURATIONS.size():
		var success := score >= HITS_REQUIRED
		close_challenge()
		completed.emit(success)
		return
	_feedback = FEEDBACK_TIME
	_refresh()

func _process(delta: float) -> void:
	if not _active or not visible or _paused or not is_finite(delta) or delta <= 0.0:
		return
	_session_time = fmod(_session_time + delta, 900.0)
	var time_left := delta
	# A bounded loop can consume the remaining animation and rounds in one frame.
	for _step in range(DURATIONS.size() * 2):
		if not _active or time_left <= 0.0:
			break
		if _feedback > 0.0:
			var pause_step := minf(time_left, _feedback)
			_feedback -= pause_step
			time_left -= pause_step
			if _feedback <= 0.0:
				elapsed = 0.0
				round_index += 1
			continue
		var playing_rate := SLOW_RATE if slow else 1.0
		var advance := minf(time_left, (round_duration() - elapsed) / playing_rate)
		var was_in_zone := in_zone()
		elapsed += advance * playing_rate
		time_left -= advance
		if not was_in_zone and in_zone() and is_instance_valid(_cue):
			_cue.play()
		if elapsed >= round_duration() - 0.000001:
			_judge(false)
		else:
			break
	if _active:
		_refresh()

func _refresh() -> void:
	_progress.text = "%d / %d회   ·   성공 %d" % [round_index+1, DURATIONS.size(), score]
	_speed_label.text = "보통 속도  [S]" if slow else "천천히  [S]"
	_pull_label.text = "당기기   [Space]  /  [Enter]  /  클릭"
	_tip.text = "물고기의 중심이 두 깃발 사이에 오면 당기세요."
	var hot := false
	if _paused:
		_tip.text = "잠시 멈췄어요."
		_pull_label.text = "계속하기   [Space]  /  [Enter]  /  클릭"
	elif _feedback > 0.0:
		_tip.text = "타이밍이 좋았어요!" if _hits.back() else "아쉬워요. 다음 입질을 기다려 보세요."
		_pull_label.text = "다음 물고기가 다가옵니다"
	elif in_zone():
		_tip.text = "찌가 쏙! 지금 당겨요!"
		hot = true
	_pull_label.add_theme_color_override("font_color", INK if hot else CREAM)
	_tip.add_theme_color_override("font_color", AMBER if hot else CREAM)
	queue_redraw()

# Pixel-art layers use the same coordinates as the exact timing check.
func _draw() -> void:
	if not _active:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.09, 0.13, 0.82))
	draw_rect(CARD.grow(3), Color("#102332"))
	draw_rect(CARD, Color("#203949"))
	draw_rect(CARD, Color("#d4b177"), false, 2.0)
	draw_rect(CREEK.grow(2), Color("#142c3c"))
	_draw_scenery()
	_draw_bite()
	var hot := not _paused and _feedback <= 0.0 and in_zone()
	_button(SPEED_BUTTON, Color("#3a736e") if slow else Color("#305062"), MINT if slow else Color("#678596"))
	_button(CANCEL_BUTTON, Color("#305062"), Color("#678596"))
	_button(PULL_BUTTON, AMBER if hot else Color("#326564"), CREAM if hot else Color("#629788"))
	if _paused:
		draw_rect(CREEK, Color(0.03, 0.10, 0.14, 0.55))
		for x in [306,324]:
			_box(x,129,10,34,CREAM)

func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x,y,w,h),color)

func _button(bounds: Rect2, fill: Color, outline: Color) -> void:
	draw_rect(bounds, fill)
	draw_rect(bounds, outline, false, 1.0)

func _draw_scenery() -> void:
	for i in range(10):
		_box(81,69+i*6,478,6,Color("#7fb8c2").lerp(Color("#ffddaa"), i / 9.0))
	# The lit gap between the slopes and faint, drifting mist.
	for i in range(-8,9):
		var radius := roundi(sqrt(68.0 - i*i))
		_box(386-radius,92+i,radius*2,1,Color("#fff1ad"))
	for i in range(4):
		var mist_x := 126 + i * 109 + roundi(8.0 * sin(_session_time*0.28+i))
		_box(mist_x, 82 + (i%3)*9, 35, 2, Color("#ffe7c680"))
		_box(mist_x+6, 80 + (i%3)*9, 15, 2, Color("#ffe7c680"))
	for layer in range(3):
		var shade: Color = [Color("#698e96"),Color("#436f72"),Color("#28535a")][layer]
		for k in range(119):
			var x := 81 + k * 4
			var fx := float(x - 344)
			var y := 112 + layer*6 - roundi(absf(fx)*0.105 + 6.0*sin(fx/29.0+layer*4.0) + 3.0*sin(fx/11.0+layer))
			_box(x, y, 6 if k==118 else 4, 131-y, shade)
	# Small, dark Korean pine forms along both banks.
	for x in [92,107,127,172,193,467,492,526,548]:
		var height := 20 + posmod(x * 5, 17)
		_box(x-1, 131-height, 3, height,Color("#233e40"))
		for branch in range(3):
			var top := 125-height+branch*7
			var half := 3 + branch*3
			_box(x-half,top+3,half*2,4,Color("#244d49"))
			_box(x-half+2,top+1,half*2-3,3,Color("#477b5b"))
			_box(x,top,2,2,Color("#79a073"))
	_box(81,130,478,3,Color("#a9ad76"))
	for i in range(15):
		_box(81,133+i*6,478,6,Color("#629f9c").lerp(Color("#184964"),i / 14.0))
	for i in range(34):
		var x := 91 + posmod(i*67 + floori(_session_time*(5+i%5)), 438)
		var y := 135 + posmod(i*13,81)
		_box(x,y,6+i%6*3,1,Color("#ccf1d349"))
	for i in range(8):
		var x := 382 + roundi(12.0*sin(_session_time*1.6 + i * 6.4))
		_box(x,135+3*i,10+i%4*2,2,Color("#ffe7aa8a"))

func _draw_bite() -> void:
	var hot := in_zone() and _feedback <= 0.0
	_box(int(ZONE_LEFT),153,int(ZONE_RIGHT-ZONE_LEFT),64, Color("#fbde8530") if hot else Color("#9fe8db22"))
	for x in [int(ZONE_LEFT), int(ZONE_RIGHT)]:
		_box(x-1,141,2,76,CREAM)
		_box(x-2,140,4,3,INK)
		var side := -1 if x == int(ZONE_LEFT) else 1
		for i in range(5):
			var w := 12-i*2
			_box(x-w-1 if side<0 else x+1,143+i*2,w,2,AMBER)
	# Float bobs on the line, then dips and throws up a spray at the bite.
	var bob := (11 if hot else 0) + roundi(sin(_session_time*4.3)*1.5)
	draw_line(Vector2(251,72), Vector2(320,144+bob), Color("#ffffff90"), 1)
	_box(319,138+bob,2,27,INK)
	_box(317,143+bob,6,12,Color("#cc5c46"))
	_box(316,148+bob,8,4,CREAM)
	_box(318,154+bob,4,3,Color("#d5453a"))
	if hot:
		for i in range(6):
			var side := -1 if i<3 else 1
			_box(318+side*(9+i%3*5),147-i%3*3+roundi(2.0*sin(_session_time*15+i)),3,3,CREAM)
	# The fish's centre and the visible band govern the actual hit, regardless of direction.
	var x := roundi(fish_x())
	var y := 187 + roundi(4.0*sin(_session_time*3.9))
	var facing := -1 if round_index==1 else 1
	var tail := x - facing*(22 + roundi(2.0*sin(_session_time*16.0)))
	_box(x-16,y+8,32,4,Color("#193e53"))
	_box(tail-4,y-7,8,15,Color("#b87140"))
	_box(tail-2,y-4,6,9,Color("#f3ba55"))
	_box(x-18,y-5,36,10,Color("#573e33"))
	_box(x-15,y-9,30,18,Color("#563e37"))
	_box(x-14,y-7,28,14,Color("#e39b44"))
	_box(x-17,y-4,34,8,Color("#e9a34d"))
	_box(x-11,y+3,24,4,Color("#ffe2a0"))
	_box(x-6,y-11,10,5,Color("#d38540"))
	_box(x-7,y-5,13,3,Color("#ffd16b"))
	_box(x-3,y,6,4,Color("#b66b3c"))
	_box(x+facing*10-2,y-4,5,5,INK)
	_box(x+facing*10,y-4,2,2,CREAM)
	if hot:
		_box(x-2,y+14,5,4,AMBER)
		_box(x-1,y+18,3,2,AMBER)

# A brief original water drop cue supplements the text and float movement.
func _make_bite_sound() -> AudioStreamWAV:
	var out := AudioStreamWAV.new()
	out.format = AudioStreamWAV.FORMAT_16_BITS
	out.mix_rate = 22050
	var pcm := PackedByteArray()
	var n := int(0.13 * out.mix_rate)
	pcm.resize(n*2)
	for i in range(n):
		var t := float(i)/out.mix_rate
		var sample := sin(TAU*(430.0*t+1250.0*t*t)) * exp(-t*30.0)
		pcm.encode_s16(i*2,roundi(sample*21500.0))
	out.data = pcm
	return out
