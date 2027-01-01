extends Control
## A dawn above the stream. The menu lives entirely outside the simulation.
signal preview_requested
signal visit_requested
signal start_new
signal resume_manual
signal resume_night
signal resume_previous
signal leave
const Homecoming := preload("res://scripts/homecoming.gd")
var prologue: Homecoming
const LIGHT := Color("#fff3ce")
const HONEY := Color("#ffd276")
const INK := Color("#14302f")
var notice: Label
var options: Array[Button] = []
var phase := 0.0
var confirm_until := 0
var has_night := false
var reduced := false
var art: Texture2D
var preview_button: Button
var _previous: Control
var visit_button:Button
var visit_until:=0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if ResourceLoader.exists("res://assets/mountain_dawn.png"):
		art = load("res://assets/mountain_dawn.png")
	var wordmark := _label(Vector2(32, 43), Vector2(274, 60), "LittleVillage", 39, LIGHT)
	var display := SystemFont.new()
	display.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	display.font_weight = 700
	wordmark.add_theme_font_override("font", display)
	_label(Vector2(36, 105), Vector2(275, 22), "강원 산골에서 맞는 첫 아침", 14, HONEY)
	for i in range(5):
		var b := Button.new()
		b.position = Vector2(36, 149 + 36 * i)
		b.size = Vector2(204, 30)
		b.text = ["새로 시작", "자동 저장 이어 하기", "수동 저장 이어 하기", "v0.0.7 기록 가져오기", "게임 종료"][i]
		b.add_theme_font_size_override("font_size", 13)
		b.focus_mode = Control.FOCUS_ALL
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_color_override("font_color", LIGHT)
		b.add_theme_color_override("font_hover_color", INK)
		b.add_theme_color_override("font_pressed_color", INK)
		b.add_theme_color_override("font_disabled_color", Color("#9eb2a7"))
		b.add_theme_stylebox_override("normal", _flat(Color("#142f30e9"),Color("#95a77f")))
		b.add_theme_stylebox_override("hover", _flat(Color("#f5d491"),Color("#fff7cf")))
		b.add_theme_stylebox_override("pressed", _flat(HONEY, LIGHT))
		b.add_theme_stylebox_override("disabled", _flat(Color("#112728c8"),Color("#546e63")))
		var focus := _flat(Color.TRANSPARENT,HONEY)
		focus.set_border_width_all(2)
		b.add_theme_stylebox_override("focus", focus)
		b.pressed.connect(_select.bind(i))
		options.append(b)
		add_child(b)
	preview_button=Button.new()
	preview_button.text="N    사계절 나들이 체험"
	preview_button.position=Vector2(449,309)
	preview_button.size=Vector2(166,33)
	preview_button.add_theme_font_size_override("font_size",13)
	preview_button.add_theme_color_override("font_color",HONEY)
	preview_button.add_theme_stylebox_override("normal",_flat(Color("#153e38ef"),HONEY))
	preview_button.add_theme_stylebox_override("hover",_flat(Color("#395d4b"),HONEY))
	preview_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	preview_button.pressed.connect(_preview)
	add_child(preview_button)
	visit_button=preview_button.duplicate(0) as Button
	visit_button.text="V    솔내 별채 둘러보기"
	visit_button.position.y=269
	visit_button.pressed.connect(_visit)
	add_child(visit_button)
	notice = _label(Vector2(36,294), Vector2(315,43), "", 11, LIGHT)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label(Vector2(36,338), Vector2(310,18), "개발 체험판  ·  v%s" % ProjectSettings.get_setting("application/config/version"), 10, Color("#c3dad2"))
	visibility_changed.connect(_on_visibility)
	set_process(false)

func _input(event: InputEvent) -> void:
	if prologue != null or not visible or not event is InputEventKey or not event.pressed or event.echo: return
	if (event.physical_keycode if event.physical_keycode else event.keycode)==KEY_N:
		get_viewport().set_input_as_handled()
		_preview()
	elif (event.physical_keycode if event.physical_keycode else event.keycode)==KEY_V:
		get_viewport().set_input_as_handled()
		_visit()

func _visit()->void:
	if not visible:return
	confirm_until=0
	if Time.get_ticks_msec()>=visit_until:
		visit_until=Time.get_ticks_msec()+8000
		notice.text="11년 차 여름부터 즐기는 별도 저장 농장입니다.\n후반 내용이 나와요. 한 번 더 누르면 들어갑니다."
		visit_button.grab_focus()
		return
	visit_until=0
	visit_requested.emit()

func _preview() -> void:
	visit_until=0
	_previous=get_viewport().gui_get_focus_owner()
	if _previous!=null: _previous.release_focus()
	preview_requested.emit()

func restore_focus() -> void:
	if is_instance_valid(_previous) and _previous.is_visible_in_tree(): _previous.grab_focus()
	else: options[0].grab_focus()

func _flat(fill: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(4)
	s.set_border_width_all(1)
	s.bg_color = fill
	s.border_color = border
	return s

func _label(at: Vector2, bounds: Vector2, caption: String, pixels: int, tint: Color) -> Label:
	var l := Label.new()
	l.position = at
	l.size = bounds
	l.text = caption
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", pixels)
	l.add_theme_color_override("font_color", tint)
	l.add_theme_color_override("font_shadow_color",Color("#0d2226b0"))
	l.add_theme_constant_override("shadow_offset_y",2)
	add_child(l)
	return l

func present(manual: bool, slot: Dictionary, existing_night: bool, previous := false, prefer_manual := false) -> void:
	confirm_until = 0
	has_night = existing_night
	options[3].visible = previous
	options[3].disabled = not previous
	var row := 0
	for button in options:
		if button.visible:
			button.position.y = 139 + row * 31 if previous else 149 + row * 36
			button.size.y = 27 if previous else 30
			row += 1
	options[2].disabled = not manual
	options[1].disabled = not slot.ok
	options[1].text = "자동 저장 이어 하기"
	if slot.ok:
		var idx := posmod(int(slot.day) - 1, 112)
		options[1].text = "%s  ·  %s %d일" % ["백업 복구" if slot.recovered else "자동 저장", ["봄","여름","가을","겨울"][floori(idx / 28.0)], idx % 28 + 1]
	notice.text = "방향키로 선택하고 Enter로 시작하세요." if slot.ok or not existing_night else slot.error
	show()
	var first := 1 if slot.ok else (2 if manual else (3 if previous else 0))
	if manual and prefer_manual:
		first = 2
	if first == 3:
		notice.text = "이전 체험판을 발견했어요. 원본은 그대로 두고\n이 버전에서 이어 할 수 있습니다."
	options[first].grab_focus()

func _select(i: int) -> void:
	visit_until=0
	if prologue != null or not visible or options[i].disabled:
		return
	match i:
		0:
			if has_night and Time.get_ticks_msec() >= confirm_until:
				confirm_until = Time.get_ticks_msec() + 6000
				notice.text = "다음 취침부터 자동 저장이 바뀝니다.\n새로 시작을 한 번 더 누르세요."
				return
			confirm_until = 0
			var focus := get_viewport().gui_get_focus_owner()
			if focus: focus.release_focus()
			prologue = Homecoming.new()
			prologue.reduced = reduced
			prologue.finished.connect(_arrive, CONNECT_ONE_SHOT)
			add_child(prologue)
		1: resume_night.emit()
		2: resume_manual.emit()
		3: resume_previous.emit()
		4: leave.emit()

func _arrive() -> void:
	prologue = null
	if visible: start_new.emit()

func _on_visibility() -> void:
	if not visible and prologue != null:
		prologue.queue_free()
		prologue = null
	set_process(visible)

func _process(delta: float) -> void:
	if prologue != null:
		prologue.reduced = reduced
		return
	if visit_until>0 and Time.get_ticks_msec()>=visit_until:
		visit_until=0
		notice.text="방향키로 선택하고 Enter로 시작하세요."
	if confirm_until > 0 and Time.get_ticks_msec() >= confirm_until:
		confirm_until = 0
		notice.text = "방향키로 선택하고 Enter로 시작하세요."
	if not reduced:
		phase = fmod(phase + delta, 3600.0)
		queue_redraw()

func _draw() -> void:
	if art:
		draw_texture_rect(art, Rect2(0,0,640,360),false)
	else:
		draw_rect(Rect2(0,0,640,360),INK)
	for i in range(80):
		var shade := 0.76 * (1.0 - smoothstep(22.0, 80.0, float(i)))
		draw_rect(Rect2(i * 5, 0, 5, 360), Color(0.025,0.095,0.115,shade))
	draw_rect(Rect2(36,133,204,1),Color("#c9ae6b"))
	for i in range(29):
		var x := 247.0 + posmod(i * 149,380) + 7.0 * sin(phase * 0.6 + i)
		var y := 334.0 - fposmod(float(43*i) + phase * (3 + i%4), 248.0)
		var alpha := (0.5+0.5*sin(i + phase*1.9))*0.8
		draw_rect(Rect2(floorf(x),floorf(y),2 if i%4==0 else 1,2),Color(1,0.97,0.68,alpha))
