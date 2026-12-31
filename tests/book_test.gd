extends SceneTree
## Headless signal, transaction and actual font/layout metric verification for
## the Korean farm ledger. No real player save is used.
const State = preload("res://scripts/game_state.gd")
const Book = preload("res://scripts/farm_book.gd")
var failures := 0
var signal_count := 0
var quit_count := 0
var last_message := ""
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var state := State.new()
	var host := Control.new()
	root.add_child(host)
	host.size = Vector2(640,360)
	var book := Book.new()
	host.add_child(book)
	book.toast_requested.connect(func(message): last_message = message)
	book.resume_requested.connect(func(): signal_count += 1)
	book.save_requested.connect(func(): signal_count += 1)
	book.load_requested.connect(func(): signal_count += 1)
	book.quit_requested.connect(func(): quit_count += 1)
	for page in range(8):
		book.open_book(state, page)
		await process_frame
		await process_frame
		var scroll: ScrollContainer = book.get("_scroll")
		var content: VBoxContainer = book.get("_content")
		check(content.get_child_count() > 0, "page populated %d" % page)
		check(content.size.x <= scroll.size.x + 1.0, "page %d fits scroll width %.2f/%.2f" % [page, content.size.x, scroll.size.x])
		_check_labels(book)
	state.add_item("copper", 2)
	state.add_item("wood", 2)
	book.open_book(state, 6)
	await process_frame
	var craft := _find_enabled_button(book.get("_content"), "제작")
	check(craft != null, "irrigation craft available")
	if craft:
		craft.pressed.emit()
		check(state.item_count("irrigator") == 1 and state.item_count("wood") == 0 and state.item_count("copper") == 0, "gear button atomic cost")
	# Contract goes through actual connected UI button (not the private action).
	state.add_item("carrot", 2)
	state.add_item("egg", 2)
	book.open_book(state, 3)
	await process_frame
	var submit := _find_enabled_button(book.get("_content"), "납품하기")
	check(submit != null, "first order button enabled with exact required stock")
	var before := state.coins
	if submit:
		submit.pressed.emit()
		check(state.order_completed(0) and state.coins == before + int(State.ORDERS[0].reward), "UI button completed order exactly once")
		check(state.item_count("carrot") == 0 and state.item_count("egg") == 0 and not last_message.is_empty(), "UI transaction inputs and notice")
	# Disabled completed action must not award coins again.
	book.open_book(state, 3)
	await process_frame
	check(_find_enabled_button(book.get("_content"), "완료됨") == null, "completed button is disabled")
	book.open_book(state, 4)
	await process_frame
	for caption in ["계속","저장","불러오기"]:
		var button := _find_enabled_button(book.get("_content"), caption)
		check(button != null, "menu button " + caption)
		if button:
			button.pressed.emit()
	check(signal_count == 3, "settings actions signal the world")
	var quit_button := _find_enabled_button(book.get("_content"), "저장 후 종료")
	check(quit_button != null, "save and quit button")
	if quit_button:
		quit_button.pressed.emit()
		check(quit_count == 0, "quit first press requires confirmation")
		quit_button.pressed.emit()
		check(quit_count == 1, "quit second press requests safe save and exit")
	book.close_book()
	check(not book.visible, "book closes")
	# Selling outside the designated market is disabled; inside, one-unit
	# sale leaves the rest of that item and other products for the orders.
	state.add_item("carrot", 3)
	state.add_item("wood", 4)
	book.set_market_allowed(false)
	book.open_book(state, 5)
	await process_frame
	check(_find_enabled_button(book.get("_content"), "판매") == null, "market unavailable away from crate")
	book.set_market_allowed(true)
	book.open_book(state, 5)
	await process_frame
	await process_frame
	var sale := _find_enabled_button(book.get("_content"), "판매")
	var sale_before := state.coins
	check(sale != null, "selective market available at crate")
	if sale:
		sale.pressed.emit()
	check(state.coins == sale_before + int(State.CROPS["carrot"].price) and state.carrots == 2 and state.item_count("wood") == 4, "one carrot sold, reserved materials retained")
	book.open_book(state, 5)
	await process_frame
	var bulk := _find_enabled_button(book.get("_content"), "전량 판매 (다시 확인)")
	check(bulk != null, "bulk sale button")
	if bulk:
		var before_bulk := state.snapshot()
		bulk.pressed.emit()
		check(state.snapshot() == before_bulk, "bulk first press confirms without sale")
		bulk.pressed.emit()
		check(state.carrots == 0 and state.item_count("wood") == 0, "explicit second press sells rest")
	if failures == 0:
		print("BOOK TEST PASS: eight tabs, Korean font/layout metrics, order UI transaction, menu, close signals and guarded selective/bulk sale.")
		quit(0)
	else:
		quit(1)
func _find_enabled_button(node: Node, caption: String) -> Button:
	if node is Button and node.text == caption and not node.disabled:
		return node
	for child in node.get_children():
		var found := _find_enabled_button(child, caption)
		if found:
			return found
	return null
func _check_labels(node: Node) -> void:
	if node is Label and node.visible and node.text.length() > 0:
		var font: Font = node.get_theme_font("font")
		var font_size: int = node.get_theme_font_size("font_size")
		# Verify Korean glyphs can actually resolve on this machine.
		for character in node.text:
			if character.unicode_at(0) >= 0xac00 and character.unicode_at(0) <= 0xd7a3:
				check(font.has_char(character.unicode_at(0)), "Korean font has Hangul glyph")
				break
		if node.autowrap_mode == TextServer.AUTOWRAP_OFF and not node.clip_text:
			check(font.get_string_size(node.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= node.size.x + 2.0, "unwrapped label fits: " + node.text)
	for child in node.get_children():
		_check_labels(child)
func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", detail)
