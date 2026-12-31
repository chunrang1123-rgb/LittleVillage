extends SceneTree
## Isolated timing, focus, layout and input tests. No game resources are read or spent.
const Challenge = preload("res://scripts/stream_challenge.gd")
var failures := 0
var completions: Array[bool] = []
var cancels := 0

class InputObserver extends Node:
	var key_count := 0
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey or event is InputEventMouseButton:
			key_count += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var host := Control.new()
	host.size = Vector2(640,360)
	root.add_child(host)
	var observer := InputObserver.new()
	host.add_child(observer)
	var source := Button.new()
	host.add_child(source)
	source.grab_focus()
	var modal := Challenge.new()
	host.add_child(modal)
	modal.completed.connect(func(result: bool):
		check(not modal.visible, "modal closes before completion callback")
		completions.append(result)
	)
	modal.cancelled.connect(func():
		check(not modal.visible, "modal closes before cancel callback")
		cancels += 1
	)
	check(not modal.visible and not modal.is_processing(), "modal starts inactive")
	modal.open_challenge()
	check(modal.visible and modal.has_focus(), "modal traps focus")
	check(modal.round_index == 0 and modal.score == 0 and not modal.in_zone(), "first round starts outside zone")
	_check_layout(modal)
	modal._process(0.72)
	modal.open_challenge()
	check(is_equal_approx(modal.elapsed, 0.72), "double open never restarts game")
	_key(KEY_SPACE, false)
	_key(KEY_SPACE, true, true)
	_key(KEY_E)
	_click(Vector2(25,55))
	_click(Challenge.CREEK.get_center(),MOUSE_BUTTON_RIGHT)
	check(not modal._feedback and modal.score == 0, "key repeats, key release, unrelated keys and outside clicks ignored")
	_key(KEY_S)
	check(modal.slow, "keyboard speed toggle")
	modal._process(1.0)
	check(is_equal_approx(modal.elapsed,0.72 + Challenge.SLOW_RATE), "slow rate relative to ordinary play")
	_click(Challenge.SPEED_BUTTON.get_center())
	check(not modal.slow and not modal._feedback, "mouse speed toggle never pulls")
	modal._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var paused := modal.elapsed
	modal._process(127.0)
	check(is_equal_approx(modal.elapsed,paused) and modal.visible, "switching windows does not spend a cast")
	_key(KEY_SPACE)
	check(not modal._paused and modal.score == 0 and not modal._feedback, "resume press never pulls")
	modal._process(modal.round_duration()*0.5-modal.elapsed)
	check(modal.in_zone() and is_equal_approx(modal.fish_x(),320.0), "fish centre matches timing")
	_check_layout(modal)
	_key(KEY_SPACE)
	_click(Challenge.PULL_BUTTON.get_center())
	check(modal.score == 1 and modal.round_index == 0, "feedback blocks accidental second hit")
	modal._process(Challenge.FEEDBACK_TIME)
	check(modal.round_index == 1 and modal.fish_x() == Challenge.FISH_RIGHT, "round two reverses course")
	modal._process(modal.round_duration()*0.5)
	_click(Challenge.CREEK.get_center())
	check(modal.score == 2, "click in scene matches fish")
	modal._process(Challenge.FEEDBACK_TIME)
	_key(KEY_ENTER)
	check(completions == [true] and not modal.visible and source.has_focus(), "two hits earn one result and return focus")
	modal._process(99.0)
	check(completions == [true], "finished modal cannot re-award")
	modal.open_challenge()
	modal._process(modal.round_duration()*0.5)
	_key(KEY_KP_ENTER)
	modal._process(99.0)
	check(completions == [true, false] and not modal.visible, "one hit and two timeouts give ordinary cast")
	modal.open_challenge()
	modal._process(-1.0)
	modal._process(INF)
	modal._process(NAN)
	check(modal.elapsed == 0.0, "invalid and negative frame deltas ignored")
	modal._process(99.0)
	check(completions == [true,false,false], "large delta terminates safely")
	modal.open_challenge()
	_key(KEY_ESCAPE)
	check(cancels == 1 and completions.size() == 3 and not modal.visible, "Escape cancellation emits no cast")
	modal.open_challenge()
	_click(Challenge.CANCEL_BUTTON.get_center())
	check(cancels == 2 and completions.size() == 3 and not modal.visible, "click cancellation emits no cast")
	modal.open_challenge()
	modal.close_challenge()
	check(cancels == 2 and completions.size() == 3 and not modal.visible, "programmatic close is silent")
	check(observer.key_count == 0, "all active key and mouse events consumed by modal")
	var stream := modal._make_bite_sound()
	check(stream.mix_rate == 22050 and stream.data.size() > 1000, "bite cue generates a short PCM clip")
	# Exercise a rendered cycle before teardown on display-enabled test machines.
	modal.open_challenge()
	await process_frame
	await process_frame
	modal.close_challenge()
	host.queue_free()
	await process_frame
	if failures == 0:
		print("STREAM CHALLENGE PASS: skill/ordinary result, timing and slow mode, Korean label fit, focus pause/restore, sound cue, no input leaks, keyboard and click cancellation")
	quit(0 if failures == 0 else 1)

func _key(code: int, pressed := true, echo := false) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	e.echo = echo
	root.push_input(e, true)

func _click(where: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.position = where
	e.button_index = button
	e.pressed = true
	root.push_input(e, true)

func _check_layout(panel: Control) -> void:
	for child in panel.get_children():
		if child is Label and not child.text.is_empty():
			var font: Font = child.get_theme_font("font")
			var font_size: int = child.get_theme_font_size("font_size")
			var width := font.get_string_size(child.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
			check(width <= child.size.x, "label fits horizontal bounds: " + child.text)
			check(Challenge.CARD.encloses(child.get_rect()), "label is inside frame")
			for character in child.text:
				var code: int = character.unicode_at(0)
				if code >= 0xac00 and code <= 0xd7a3:
					check(font.has_char(code), "Hangul glyph available")
					break

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)
