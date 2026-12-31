extends SceneTree
## Read the actual diary UI, including controls and scroll bounds, without a save.
const State = preload("res://scripts/game_state.gd")
const Year = preload("res://scripts/homestead_year.gd")
const Book = preload("res://scripts/farm_book.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)

func _text(node: Control) -> String:
	if not node.visible:
		return ""
	if node is Label or node is Button:
		return node.text + "\n"
	var lines := ""
	for child in node.get_children():
		lines += _text(child)
	return lines

func _fits(book: Control, spread: Control) -> void:
	await process_frame
	await process_frame
	var viewport: Rect2 = book._scroll.get_global_rect()
	check(viewport.encloses(spread.get_global_rect()), "diary fits 640x360 at week %d" % book._diary_week)
	check(viewport.encloses(book._content.get_child(1).get_global_rect()), "opening controls fit")

func _run() -> void:
	var farm := State.new()
	var before := farm.snapshot()
	var book := Book.new()
	root.add_child(book)
	book.open_book(farm)
	var spread := book._content.get_node("Diary") as Control
	var header := spread.get_child(0)
	var hints := header.get_child(4) as Button
	var idea := Year.chore(farm)
	var opening := _text(spread)
	check(opening.contains(Year.morning(farm)) and opening.contains(Year.page(0).note), "daily and weekly writing")
	check(_text(book._content).contains("E 심기 / 물 주기") and _text(book._content).contains("집 앞 Y 툇마루 · V 집 증축"), "first morning controls")
	for week in range(Year.WEEKS_PER_YEAR + 1):
		await _fits(book, spread)
		var quiet := _text(spread)
		var page := Year.page(week)
		check(quiet.contains(page.note) and quiet.contains(Book.VILLAGE_NOTES[week % Year.WEEKS_PER_YEAR]), "village detail %d" % week)
		check(quiet.contains(Year.dawn_on(week * Year.WEEK + 1)), "dated morning %d" % week)
		check(hints.text == "일손 힌트" and not quiet.contains(page.plan) and not quiet.contains(idea), "no tasks by default")
		hints.pressed.emit()
		await _fits(book, spread)
		check(hints.text == "일기만 보기" and _text(spread).contains(page.plan), "optional plan %d" % week)
		check(_text(spread).contains(idea) == (week == 0), "today's chore belongs only to today")
		hints.pressed.emit()
		check(_text(spread) == quiet, "same page after hiding hints")
		if week < Year.WEEKS_PER_YEAR:
			header.get_child(3).pressed.emit()
	hints.pressed.emit()
	header.get_child(2).pressed.emit()
	check(_text(spread).contains(idea) and book._diary_week == 0, "today keeps hints open")
	book.close_book()
	book.open_book(farm)
	check(_text(book._content.get_node("Diary")) == opening and farm.snapshot() == before, "reopens quietly, no state change")
	farm.sleep_until_morning()
	book.open_book(farm)
	spread = book._content.get_node("Diary")
	await _fits(book, spread)
	check(_text(spread).contains(Year.morning(farm)) and _text(book._content).contains("Y / Esc"), "next day and porch keys")
	farm.day = State.MAX_DAY
	book.open_book(farm)
	spread = book._content.get_node("Diary")
	await _fits(book, spread)
	spread.get_child(0).get_child(1).pressed.emit()
	check(_text(spread).contains("지난 아침"), "past week at the calendar limit")
	await _fits(book, spread)
	book.open_book(farm, 4)
	check(_text(book._content).contains("시간은 그대로 흐르고 따로 보상은 없어요"), "porch is distinct from recovery")
	book.queue_free()
	await process_frame
	if failures == 0:
		print("QUIET JOURNAL TEST PASS: diary text, village details, optional hints, page turns, controls and layout.")
	quit(1 if failures else 0)
