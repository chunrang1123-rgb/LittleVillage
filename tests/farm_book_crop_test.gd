extends SceneTree
## UI-level crop choice, guarded seed purchases, inventory/sale labels, skill
## progression display, and tab geometry. Does not touch any user's save.
const State = preload("res://scripts/game_state.gd")
const Book = preload("res://scripts/farm_book.gd")
var failures := 0
var toast := ""

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var state := State.new()
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640, 360)
	var book := Book.new()
	host.add_child(book)
	book.toast_requested.connect(func(message): toast = message)
	state.coins = 100
	book.open_book(state, 7)
	await process_frame
	await process_frame
	var content: VBoxContainer = book.get("_content")
	check(book.get("_tab_buttons").size() == 8, "eight tabs")
	_check_tab_geometry(book)
	_check_width(book)
	var spring_card := _card(content, "봄종나물")
	check(spring_card != null, "spring crop card shown")
	check(_button(content, "구매") == null, "remote catalog cannot purchase")
	if spring_card:
		var choose := _button(spring_card, "선택")
		check(choose != null, "remote crop selection exists")
		if choose:
			choose.pressed.emit()
	check(state.selected_crop == "springbell" and state.coins == 100, "remote crop selection doesn't charge")
	check(not toast.is_empty(), "selection emits feedback")
	var out_of_season := _card(content, "꿀콩")
	check(out_of_season != null and _contains(out_of_season, "파종 불가"), "out-of-season seed clearly marked")
	book.set_seed_shop_allowed(true)
	await process_frame
	await process_frame
	_check_width(book)
	spring_card = _card(content, "봄종나물")
	var buy := _button(spring_card, "구매")
	var amount := _spin(spring_card)
	check(buy != null and amount != null, "on-site purchase controls")
	if amount and buy:
		amount.value = 2
		buy.pressed.emit()
	check(state.item_count("springbell_seed") == 2 and state.coins == 76, "actual connected UI buys the exact amount")
	spring_card = _card(content, "봄종나물")
	var stale_buy := _button(spring_card, "구매")
	book.set_seed_shop_allowed(false)
	if stale_buy:
		stale_buy.pressed.emit()
	check(state.item_count("springbell_seed") == 2 and state.coins == 76, "stale purchase callback guarded after departure")
	book.open_book(state, 1)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "봄종나물 씨앗  ×2"), "inventory shows crop seed label/count")
	state.add_item("springbell", 3)
	book.set_market_allowed(true)
	book.open_book(state, 5)
	await process_frame
	await process_frame
	var sale := _button(_card(content, "봄종나물"), "판매")
	check(sale != null, "new produce can be sold via actual market UI")
	if sale:
		sale.pressed.emit()
	check(state.item_count("springbell") == 2 and state.coins == 88, "market price/quantity correct")
	state.progress.record("farm", 60)
	state.progress.record("explore", 120)
	book.open_book(state, 0)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "농업  Lv.3"), "farm mastery reflected")
	check(_contains(content, "탐험  Lv.4"), "explore mastery reflected")
	check(_contains(content, "광물 +1 · 기본 공격력 +2"), "explore bonuses displayed")
	check(_contains(content, "추가 수확 +1 · 준비 시간 85%"), "farm bonuses displayed")
	# The seasonal contracts are actual UI transactions, not the persistent
	# one-time orders. Use the first seasonal spec supplied by game state.
	var seasonal: Array = state.seasonal_orders()
	check(seasonal.size() == 2, "two seasonal order cards available")
	var contract: Dictionary = seasonal[0]
	for id in contract.needs:
		var missing: int = int(contract.needs[id]) - state.item_count(id)
		if missing > 0:
			state.add_item(id, missing)
	book.open_book(state, 3)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "이번 계절 주문 · 봄"), "seasonal order header")
	var contract_card := _card(content, str(contract.title))
	var fulfill := _button(contract_card, "계절 납품")
	check(fulfill != null, "seasonal order actual UI button")
	var coins_before := state.coins
	var item_before := {}
	for id in contract.needs:
		item_before[id] = state.item_count(id)
	if fulfill:
		fulfill.pressed.emit()
		check(state.seasonal_order_completed(0), "seasonal UI marks first order complete")
		check(state.coins == coins_before + int(contract.reward), "seasonal order reward credited")
		for id in contract.needs:
			check(state.item_count(id) == int(item_before[id]) - int(contract.needs[id]), "seasonal order consumes exact input")
		fulfill.pressed.emit()
		check(state.coins == coins_before + int(contract.reward), "repeat click does not award again")
	check(_contains(content, "이번 계절 완료"), "seasonal order completion shown")
	state.day += State.DAYS_PER_SEASON
	if fulfill:
		fulfill.pressed.emit()
	check(not state.seasonal_order_completed(0), "old-season button cannot claim new order")
	book.open_book(state, 3)
	await process_frame
	await process_frame
	_check_width(book)
	check(_contains(content, "이번 계절 주문 · 여름"), "seasonal orders rotate on new season")

	if failures == 0:
		print("FARM BOOK CROP TEST PASS: eight tabs, guarded catalog/purchase/sale transactions, crop labels, seasonal order transactions, mastery and layout.")
		quit(0)
	else:
		quit(1)

func _card(content: Node, title: String) -> Node:
	for child in content.get_children():
		if child is PanelContainer and _contains(child, title):
			return child
	return null

func _contains(node: Node, value: String) -> bool:
	if node == null:
		return false
	if (node is Label or node is Button) and node.text.contains(value):
		return true
	for child in node.get_children():
		if _contains(child, value):
			return true
	return false

func _button(node: Node, caption: String) -> Button:
	if node == null:
		return null
	if node is Button and node.text == caption and not node.disabled:
		return node
	for child in node.get_children():
		var button := _button(child, caption)
		if button:
			return button
	return null

func _spin(node: Node) -> SpinBox:
	if node == null:
		return null
	if node is SpinBox:
		return node
	for child in node.get_children():
		var spin := _spin(child)
		if spin:
			return spin
	return null

func _check_tab_geometry(book: Control) -> void:
	var tabs: Array = book.get("_tab_buttons")
	var left: float = tabs[0].position.x
	var right: float = tabs[-1].position.x + tabs[-1].size.x
	check(right - left <= 573, "all eight tabs fit horizontally: %.1f" % (right - left))

func _check_width(book: Control) -> void:
	var content: VBoxContainer = book.get("_content")
	var scroll: ScrollContainer = book.get("_scroll")
	check(content.size.x <= scroll.size.x + 1.0, "page %d fits: %.1f / %.1f" % [book.get("_page"), content.size.x, scroll.size.x])
	_check_labels(book)

func _check_labels(node: Node) -> void:
	if node is Label and node.visible and not node.text.is_empty() and node.autowrap_mode == TextServer.AUTOWRAP_OFF and not node.clip_text:
		var font: Font = node.get_theme_font("font")
		var size: int = node.get_theme_font_size("font_size")
		check(font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= node.size.x + 2.0, "label fits: " + node.text)
	for child in node.get_children():
		_check_labels(child)

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", detail)
