extends SceneTree

const HomeView = preload("res://scripts/home_view.gd")
const State = preload("res://scripts/game_state.gd")

class WorldProbe extends Node:
	var key_presses := 0
	var mouse_presses := 0
	func _unhandled_key_input(event: InputEvent) -> void:
		if event.pressed: key_presses += 1
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed: mouse_presses += 1

var failures := 0
var checks := 0
var changes: Array[String] = []
var close_count := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, description: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", description)

func press_key(code: int, echo := false) -> void:
	for down in [true, false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		key.echo = down and echo
		root.push_input(key, true)

func click(at: Vector2, repeated := false) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	root.push_input(move, true)
	for down in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.position = at
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.double_click = down and repeated
		root.push_input(mouse, true)

func run() -> void:
	var farm := State.new()
	var probe := WorldProbe.new()
	root.add_child(probe)
	var view := HomeView.new()
	root.add_child(view)
	view.changed.connect(func(note: String): changes.append(note))
	view.closed.connect(func(): close_count += 1)
	await process_frame
	check(not view.visible, "panel starts hidden")
	view.open_home(farm)
	await process_frame
	var first := farm.home_offer()
	check(view.visible and view._stage_status[0].text == "지금 사는 집" and view._stage_status[1].text == "다음 모습", "modal highlights current cottage and next stage")
	check(view._rest.text.contains("+6") and view._rest.text.contains("+7"), "preview shows current and next rest benefit")
	check(view._material_amounts[0].text == "%d / %d개" % [farm.item_count("wood"), first.wood], "wood stock and cost use the state offer")
	check(view._material_amounts[1].text == "%d / %d원" % [farm.coins, first.coins], "coin stock and cost use the state offer")
	check(view._upgrade_button.disabled and view._close_button.has_focus(), "unaffordable offer moves focus to close")
	var before := farm.snapshot()
	var upgrade_at := view._upgrade_button.get_global_rect().get_center()
	click(upgrade_at)
	click(Vector2(9, 10))
	press_key(KEY_C)
	press_key(KEY_V)
	check(probe.key_presses == 0 and probe.mouse_presses == 0 and farm.snapshot() == before, "modal traps world inputs and disabled clicks spend nothing")

	var next_farm := State.new()
	next_farm.home_level = 2
	var second := next_farm.home_offer()
	farm.coins = int(first.coins) + int(second.coins)
	farm.add_item("wood", int(first.wood) + int(second.wood))
	var iron_needed := int(first.iron) + int(second.iron)
	if iron_needed > 0: farm.add_item("iron", iron_needed)
	view.open_home(farm)
	before = farm.snapshot()
	check(view._upgrade_button.has_focus(), "affordable offer focuses preview action")
	press_key(KEY_ENTER)
	check(view._confirm_button.visible and view._cancel_button.has_focus() and farm.snapshot() == before, "first Enter previews spending with cancel focused")
	press_key(KEY_ENTER, true)
	check(view._confirm_button.visible and changes.is_empty(), "held Enter cannot activate confirmation")
	press_key(KEY_ESCAPE)
	check(view.visible and not view._confirm_button.visible and farm.snapshot() == before, "Escape dismisses the confirmation without closing or spending")
	for i in range(6):
		click(upgrade_at, i > 0)
	check(not view._confirm_button.visible and farm.snapshot() == before, "rapid clicks at the preview position cannot spend")
	click(upgrade_at)
	click(view._close_button.get_global_rect().get_center())
	check(not view.visible and view._pending_level == 0 and close_count == 1 and root.gui_get_focus_owner() == null, "closing from confirmation clears state and focus")
	press_key(KEY_V)
	check(probe.key_presses == 1, "world keys resume after closing")

	view.open_home(farm)
	check(not view._confirm_button.visible, "reopening starts with a fresh offer")
	press_key(KEY_ENTER)
	press_key(KEY_LEFT)
	check(view._confirm_button.has_focus(), "keyboard can deliberately focus confirmation")
	press_key(KEY_KP_ENTER)
	check(farm.home_level == 2 and farm.coins == second.coins and farm.item_count("wood") == second.wood and farm.item_count("iron") == second.iron, "first upgrade charges the exact coin and material cost")
	check(view.visible and view._stage_status[1].text == "지금 사는 집" and view._stage_status[2].text == "다음 모습" and view._rest.text.contains("+7") and view._rest.text.contains("+8"), "successful transaction keeps modal open with updated preview")
	check(changes.size() == 1 and changes[0].contains("산골집") and changes[0].contains("10분") and changes[0].contains("+7"), "upgrade emits one result for the host")
	var confirm_at := view._confirm_button.get_global_rect().get_center()
	before = farm.snapshot()
	click(confirm_at, true)
	check(farm.snapshot() == before and changes.size() == 1, "repeat confirmation click cannot upgrade the next stage")
	check(view._material_amounts[2].text == "%d / %d개" % [farm.item_count("iron"), second.iron], "second stage displays iron holdings and cost")

	click(upgrade_at)
	farm.remove_item("iron", int(second.iron))
	before = farm.snapshot()
	click(confirm_at)
	check(farm.snapshot() == before and changes.size() == 1 and view._upgrade_button.disabled, "a cost becoming unaffordable during confirmation spends nothing")
	farm.add_item("iron", int(second.iron))
	view.open_home(farm)
	click(upgrade_at)
	click(confirm_at)
	check(farm.home_level == 3 and farm.coins == 0 and farm.item_count("wood") == 0 and farm.item_count("iron") == 0, "second confirmation consumes the full final stage cost")
	check(changes.size() == 2 and view._maxed.visible and not view._upgrade_button.visible and view._rest.text == "기력 +8", "maxed house displays the final rest benefit without further actions")
	press_key(KEY_ESCAPE)
	check(not view.visible and close_count == 2 and root.gui_get_focus_owner() == null, "Escape closes the maxed panel and releases focus")
	print("Home view test: ", checks - failures, "/", checks)
	quit(failures)
