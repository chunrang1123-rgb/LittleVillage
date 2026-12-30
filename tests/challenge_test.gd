extends SceneTree
## Deterministic challenge mechanics and layout regression. No save file,
## farm resources, wall time, or player inventory is needed.
const Challenge = preload("res://scripts/work_challenge.gd")
var failures := 0
var results: Array[bool] = []
var cancel_count := 0
var hidden_on_signal := true

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640, 360)
	var challenge := Challenge.new()
	host.add_child(challenge)
	challenge.completed.connect(func(success: bool):
		hidden_on_signal = hidden_on_signal and not challenge.visible
		results.append(success)
	)
	challenge.cancelled.connect(func():
		hidden_on_signal = hidden_on_signal and not challenge.visible
		cancel_count += 1
	)
	check(not challenge.visible, "modal starts closed")
	challenge.start_challenge("unknown")
	check(not challenge.visible, "unknown kind cannot open")

	# Crop: prompts always change, releases and keyboard echoes don't count,
	# one wrong response still allows three correct rounds to qualify.
	challenge.start_challenge("crop")
	check(challenge.visible and challenge.round_count() == 4, "crop opens with four rounds")
	_check_labels(challenge)
	var first_prompt := challenge.prompt_number
	_key(challenge, KEY_1, false)
	_key(challenge, _number_key(first_prompt), true, true)
	_key(challenge, KEY_E)
	check(challenge.round_index == 0 and challenge.score == 0, "release, echo and unrelated key ignored")
	challenge.start_challenge("forest")
	check(challenge.kind == "crop" and challenge.round_index == 0, "active challenge cannot restart")
	_key(challenge, _number_key(first_prompt))
	check(challenge.round_index == 1 and challenge.score == 1 and challenge.prompt_number != first_prompt, "matching number advances and changes prompt")
	_key(challenge, _number_key(challenge.prompt_number % 3 + 1))
	check(challenge.round_index == 2 and challenge.score == 1, "incorrect number advances without point")
	for i in range(2):
		_key(challenge, _number_key(challenge.prompt_number))
	check(results == [true] and not challenge.visible, "three of four crop rounds succeeds exactly once")
	_key(challenge, KEY_1)
	challenge._process(123.0)
	check(results == [true], "closed modal cannot emit duplicate result")

	challenge.start_challenge("crop")
	_key(challenge, _number_key(challenge.prompt_number))
	challenge._process(challenge.round_duration() * 4)
	check(results == [true, false] and not challenge.visible, "three crop timeouts fail with one correct")
	challenge.start_challenge("crop")
	_key(challenge, KEY_ESCAPE)
	check(cancel_count == 1 and results.size() == 2 and not challenge.visible, "crop cancel emits no completion")
	_key(challenge, KEY_ESCAPE)
	check(cancel_count == 1, "closed modal ignores repeated cancel")
	challenge.start_challenge("crop")
	challenge.close_challenge()
	check(cancel_count == 1 and results.size() == 2, "programmatic close is silent")

	# Animal: independent hold/release timing windows on each round.
	challenge.start_challenge("animal")
	check(challenge.visible and challenge.round_count() == 3, "animal opens with three rounds")
	_check_labels(challenge)
	_key(challenge, KEY_SPACE, false)
	check(challenge.round_index == 0, "release without hold ignored")
	_hold_in_zone(challenge)
	check(challenge.round_index == 1 and challenge.score == 1, "animal zone success")
	_key(challenge, KEY_SPACE)
	_key(challenge, KEY_SPACE, false)
	check(challenge.round_index == 2 and challenge.score == 1, "instant release misses")
	_hold_in_zone(challenge)
	check(results == [true, false, true], "two of three animal rounds succeeds")

	challenge.start_challenge("animal")
	_key(challenge, KEY_SPACE)
	challenge._process(challenge.round_duration())
	check(challenge.round_index == 1 and not challenge.holding and challenge.gauge == 0.0, "animal timeout resets hold/gauge and advances")
	_key(challenge, KEY_SPACE, false)
	check(challenge.round_index == 1, "stale release after timeout ignored")
	challenge._process(challenge.round_duration() * 3)
	check(results == [true, false, true, false] and not challenge.visible, "animal inactivity fails without infinite loop")
	challenge.start_challenge("animal")
	_key(challenge, KEY_SPACE)
	challenge._process(0.3)
	_key(challenge, KEY_ESCAPE)
	check(cancel_count == 2 and results.size() == 4 and not challenge.holding, "cancel during active animal hold")

	# Forest: triangular moving marker with distinct target bands.
	challenge.start_challenge("forest")
	check(challenge.marker_position() == 0.0, "forest starts marker at zero")
	_check_labels(challenge)
	_press_in_zone(challenge)
	check(challenge.round_index == 1 and challenge.score == 1, "forest marker in zone succeeds")
	_key(challenge, KEY_SPACE)
	check(challenge.round_index == 2 and challenge.score == 1, "marker outside zone misses")
	_press_in_zone(challenge)
	check(results == [true, false, true, false, true] and not challenge.visible, "two of three forest rounds succeeds")
	challenge.start_challenge("forest")
	challenge._process(1.0 / Challenge.MARKER_SPEED)
	check(is_equal_approx(challenge.marker_position(), 1.0), "marker reaches far edge")
	challenge._process(0.5 / Challenge.MARKER_SPEED)
	check(is_equal_approx(challenge.marker_position(), 0.5), "marker reverses rather than leaving range")
	challenge._process(123.0)
	check(results == [true, false, true, false, true, false], "forest large delta expires all rounds once")
	challenge.start_challenge("forest")
	_key(challenge, KEY_ESCAPE)
	check(cancel_count == 3 and results.size() == 6 and hidden_on_signal, "all three cancellations emit only cancel, signals occur closed")

	if failures == 0:
		print("CHALLENGE TEST PASS: three independent challenges, finite progress, success/failure thresholds, timeout, held-key/reset guards, silent close, cancellation, signal ordering and Korean label metrics.")
		quit(0)
	else:
		quit(1)

func _number_key(number: int) -> int:
	return [KEY_1, KEY_2, KEY_3][number - 1]

func _hold_in_zone(challenge) -> void:
	var zone: Vector2 = challenge.target_band()
	_key(challenge, KEY_SPACE)
	_key(challenge, KEY_SPACE, true, true)
	challenge._process((zone.x + zone.y) / (2.0 * Challenge.HOLD_SPEED))
	_key(challenge, KEY_SPACE, false)

func _press_in_zone(challenge) -> void:
	var zone: Vector2 = challenge.target_band()
	challenge._process((zone.x + zone.y) / (2.0 * Challenge.MARKER_SPEED))
	_key(challenge, KEY_SPACE)

func _key(challenge, key: int, pressed: bool = true, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = pressed
	event.echo = echo
	challenge._input(event)

func _check_labels(node: Node) -> void:
	if node is Label and node.visible and not node.text.is_empty():
		var font: Font = node.get_theme_font("font")
		var size: int = node.get_theme_font_size("font_size")
		var text_width := font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		check(text_width <= node.size.x + 2.0, "text fits label: " + node.text)
		for character in node.text:
			var codepoint: int = character.unicode_at(0)
			if codepoint >= 0xac00 and codepoint <= 0xd7a3:
				check(font.has_char(codepoint), "Korean glyph resolves: " + character)
				break
	for child in node.get_children():
		_check_labels(child)

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", detail)
