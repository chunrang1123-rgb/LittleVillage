extends Control
## Optional, short original work challenges. This modal owns no farm state.
## The caller alone decides what to harvest after completion.
signal completed(success: bool)
signal cancelled

# Provisional skill balance; all durations are real seconds while the farm
# simulation is frozen by the host's modal guard.
const CROP_ROUNDS := 4
const OTHER_ROUNDS := 3
const CROP_REQUIRED := 3
const OTHER_REQUIRED := 2
const CROP_SECONDS := 2.4
const ANIMAL_SECONDS := 4.0
const FOREST_SECONDS := 3.2
const HOLD_SPEED := 0.68
const MARKER_SPEED := 0.88

const CREAM := Color("#f8e8bd")
const MUTED := Color("#b8c9af")
const GOLD := Color("#efca7f")
const GREEN := Color("#90c894")
const DARK := Color("#22382d")
const CARD := Rect2(44, 28, 552, 304)
const BAR := Rect2(94, 189, 452, 30)
const TIME_BAR := Rect2(68, 272, 504, 8)
const CROP_NAMES := ["새싹", "잎", "열매"]
const CROP_COLORS := [Color("#4f7e5c"), Color("#657e37"), Color("#ab7442")]
const ANIMAL_ZONES := [Vector2(0.48, 0.74), Vector2(0.56, 0.82), Vector2(0.42, 0.68)]
const FOREST_ZONES := [Vector2(0.48, 0.68), Vector2(0.30, 0.52), Vector2(0.60, 0.82)]

var kind := ""
var round_index := 0
var score := 0
var prompt_number := 1
var elapsed := 0.0
var gauge := 0.0
var holding := false
var _active := false
var _feedback := ""
var _feedback_color := MUTED
var _rng := RandomNumberGenerator.new()

var _title: Label
var _summary: Label
var _instruction: Label
var _prompt: Label
var _choice_labels: Array[Label] = []
var _feedback_label: Label
var _time_label: Label
var _footer: Label
var _frame_style: StyleBoxFlat

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Malgun Gothic", "Noto Sans CJK KR", "Apple SD Gothic Neo", "Arial"])
	font.allow_system_fallback = true
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = 12
	theme = t
	_rng.randomize()

	_frame_style = StyleBoxFlat.new()
	_frame_style.bg_color = DARK
	_frame_style.border_color = Color("#a3b084")
	_frame_style.set_border_width_all(2)
	_frame_style.set_corner_radius_all(7)
	_title = _label(Vector2(68, 42), Vector2(504, 29), 20, GOLD)
	_summary = _label(Vector2(68, 75), Vector2(504, 22), 14, CREAM)
	_instruction = _label(Vector2(68, 105), Vector2(504, 30), 13, MUTED)
	_prompt = _label(Vector2(68, 140), Vector2(504, 40), 25, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	for i in range(3):
		var choice := _label(Vector2(95 + i * 157, 184), Vector2(136, 44), 17, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
		choice.text = "%d   %s" % [i + 1, CROP_NAMES[i]]
		_choice_labels.append(choice)
	_feedback_label = _label(Vector2(68, 233), Vector2(504, 31), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_time_label = _label(Vector2(68, 283), Vector2(504, 20), 12, CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_footer = _label(Vector2(68, 305), Vector2(504, 18), 11, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	_footer.text = "하루 첫 성공에 도장 하나  ·  O → T 솜씨 전수  ·  실패해도 기본 수확  ·  Esc 취소"
	close_challenge()

func _label(at: Vector2, extent: Vector2, point_size: int, color: Color, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.position = at
	label.size = extent
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label

func start_challenge(challenge_kind: String) -> void:
	if challenge_kind not in ["crop", "animal", "forest"] or _active:
		return
	kind = challenge_kind
	round_index = 0
	score = 0
	elapsed = 0.0
	gauge = 0.0
	holding = false
	_feedback = "준비 완료. 화면의 안내에 따라 시작하세요."
	_feedback_color = MUTED
	prompt_number = _rng.randi_range(1, 3)
	_active = true
	show()
	set_process(true)
	_refresh()

func close_challenge() -> void:
	# Silent close: only Escape emits cancellation and only a completed
	# challenge emits its result. Closing twice cannot grant two bonuses.
	_active = false
	holding = false
	hide()
	set_process(false)

func round_count() -> int:
	return CROP_ROUNDS if kind == "crop" else OTHER_ROUNDS

func bonus_threshold() -> int:
	return CROP_REQUIRED if kind == "crop" else OTHER_REQUIRED

func round_duration() -> float:
	match kind:
		"crop": return CROP_SECONDS
		"animal": return ANIMAL_SECONDS
		"forest": return FOREST_SECONDS
	return 0.0

func target_band() -> Vector2:
	var index := clampi(round_index, 0, OTHER_ROUNDS - 1)
	if kind == "animal":
		return ANIMAL_ZONES[index]
	if kind == "forest":
		return FOREST_ZONES[index]
	return Vector2.ZERO

func marker_position() -> float:
	var phase := fmod(elapsed * MARKER_SPEED, 2.0)
	return 1.0 - absf(1.0 - phase)

func _finish_round(correct: bool, reason: String) -> void:
	if not _active:
		return
	if correct:
		score += 1
	_feedback = reason
	_feedback_color = GREEN if correct else GOLD
	round_index += 1
	if round_index >= round_count():
		var success := score >= bonus_threshold()
		close_challenge()
		completed.emit(success)
		return
	elapsed = 0.0
	gauge = 0.0
	holding = false
	# Always change the crop prompt from the preceding round.
	if kind == "crop":
		prompt_number = (prompt_number - 1 + _rng.randi_range(1, 2)) % 3 + 1
	_refresh()

func _cancel() -> void:
	if not _active:
		return
	close_challenge()
	cancelled.emit()

func _process(delta: float) -> void:
	if not _active or not visible or not is_finite(delta) or delta <= 0.0:
		return
	# Consume any excess frame time across timeouts. A maximum of four
	# rounds can advance in one frame, so even a huge delta always returns.
	var remaining := delta
	var budget := round_count()
	while _active and remaining > 0.0 and budget > 0:
		budget -= 1
		var duration := round_duration()
		var step := minf(remaining, maxf(0.0, duration - elapsed))
		elapsed += step
		if kind == "animal" and holding:
			gauge = minf(1.0, gauge + step * HOLD_SPEED)
		remaining -= step
		if elapsed >= duration - 0.000001:
			_finish_round(false, "시간 초과. 다음 동작을 시작합니다.")
		else:
			break
	if _active:
		_refresh()

func _input(event: InputEvent) -> void:
	if not _active or not visible or not (event is InputEventKey):
		return
	# Host also checks visible, so menu/interaction keys never leak into
	# the farm even if its input callback runs before this one.
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	var key: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if event.pressed and key == KEY_ESCAPE:
		_cancel()
		return
	if kind == "crop" and event.pressed:
		var number := 0
		match key:
			KEY_1, KEY_KP_1: number = 1
			KEY_2, KEY_KP_2: number = 2
			KEY_3, KEY_KP_3: number = 3
		if number > 0:
			var correct := number == prompt_number
			_finish_round(correct, "좋습니다! 정확하게 선별했어요." if correct else "다른 바구니입니다. 다음 작물을 확인하세요.")
	elif kind == "animal" and key == KEY_SPACE:
		if event.pressed and not holding:
			holding = true
			_refresh()
		elif not event.pressed and holding:
			holding = false
			var band := target_band()
			var correct := gauge >= band.x and gauge <= band.y
			_finish_round(correct, "부드럽게 작업했습니다!" if correct else "표시 구간 밖에서 놓았습니다.")
	elif kind == "forest" and event.pressed and key == KEY_SPACE:
		var marker := marker_position()
		var band := target_band()
		var correct := marker >= band.x and marker <= band.y
		_finish_round(correct, "힘을 알맞게 조절했습니다!" if correct else "타이밍이 조금 어긋났습니다.")

func _refresh() -> void:
	if not _active or not is_instance_valid(_title):
		return
	_summary.text = "%d / %d 라운드   ·   성공 %d회   ·   보너스 조건 %d회" % [round_index + 1, round_count(), score, bonus_threshold()]
	match kind:
		"crop":
			_title.text = "수확 도전  |  작물 선별"
			_instruction.text = "화면에 나타난 작물과 같은 숫자 키를 누르세요."
			_prompt.text = "%d  %s" % [prompt_number, CROP_NAMES[prompt_number - 1]]
		"animal":
			_title.text = "축산 도전  |  돌봄 리듬"
			_instruction.text = "스페이스를 누른 채 유지하고 초록색 구간에서 떼세요."
			_prompt.text = "유지 중  %d%%" % roundi(gauge * 100.0) if holding else "Space를 눌러 시작"
		"forest":
			_title.text = "임업 도전  |  목재 손질"
			_instruction.text = "움직이는 표시가 초록색 구간에 있을 때 Space를 누르세요."
			_prompt.text = "Space  ·  타이밍 맞추기"
	for choice in _choice_labels:
		choice.visible = kind == "crop"
	_feedback_label.text = _feedback
	_feedback_label.add_theme_color_override("font_color", _feedback_color)
	_time_label.text = "남은 시간  %.1f초" % maxf(0.0, round_duration() - elapsed)
	queue_redraw()

func _draw() -> void:
	if not _active or _frame_style == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.09, 0.07, 0.83))
	draw_rect(CARD.grow(4.0), Color("#101e19"))
	draw_style_box(_frame_style, CARD)
	draw_rect(Rect2(68, 98, 504, 1), Color("#4d6754"))
	if kind == "crop":
		for i in range(3):
			var choice := Rect2(95 + i * 157, 184, 136, 44)
			draw_rect(choice, CROP_COLORS[i])
			draw_rect(choice, Color("#a8b88f"), false, 1.0)
	else:
		var band := target_band()
		draw_rect(BAR.grow(2.0), Color("#101e19"))
		draw_rect(BAR, Color("#344e41"))
		if kind == "animal":
			draw_rect(Rect2(BAR.position, Vector2(BAR.size.x * gauge, BAR.size.y)), Color("#e3b56c"))
		var zone := Rect2(BAR.position + Vector2(BAR.size.x * band.x, 0), Vector2(BAR.size.x * (band.y - band.x), BAR.size.y))
		draw_rect(zone, Color(0.3, 0.8, 0.46, 0.7))
		draw_rect(zone, GREEN, false, 2.0)
		var marker := gauge if kind == "animal" else marker_position()
		var mx := BAR.position.x + BAR.size.x * marker
		draw_rect(Rect2(mx - 2.0, BAR.position.y - 4, 4, BAR.size.y + 8), CREAM)
		draw_rect(BAR, Color("#a3b084"), false, 1.0)
	draw_rect(TIME_BAR, Color("#101e19"))
	var fraction := clampf(1.0 - elapsed / round_duration(), 0.0, 1.0)
	draw_rect(Rect2(TIME_BAR.position, Vector2(TIME_BAR.size.x * fraction, TIME_BAR.size.y)), GREEN if fraction > 0.3 else GOLD)
