extends SceneTree
## Exercise the diary through real calendar days and the same book buttons the
## player presses. No player files, world clock, or persistent options are used.
const State = preload("res://scripts/game_state.gd")
const Year = preload("res://scripts/homestead_year.gd")
const Book = preload("res://scripts/farm_book.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(value: bool, note: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL: ", note)

func _run() -> void:
	var farm := State.new()
	var dawns := {}
	for day in range(1, State.DAYS_PER_YEAR + 1):
		var before := farm.snapshot()
		var dawn := Year.morning(farm)
		dawns[dawn] = true
		check(dawn.length() <= 35 and not dawn.contains("\n"), "single HUD line on day %d" % day)
		check(not Year.chore(farm).is_empty(), "farm idea on day %d" % day)
		var week := Year.week_index(day)
		check(Year.page(week).season == State.SEASONS.find(farm.season_name()), "season on day %d" % day)
		check(Year.page(week).note != Year.page(week + 16).note, "returning voice")
		check(farm.snapshot() == before, "reading must leave no trace on day %d" % day)
		farm.sleep_until_morning()
	check(dawns.size() == 112, "distinct dawns")
	check(farm.day == 113 and Year.morning(farm).contains("작년"), "winter becomes second spring")
	check(Year.DAWN[78].contains("첫서리") and Year.DAWN[37].contains("장맛비"), "frost and monsoon")
	var s := State.new()
	check(Year.chore(s).contains("다시 E"), "initial planting")
	s.perform_action(0)
	check(Year.chore(s).contains("물을"), "dry seedling")
	s.sleep_until_morning()
	check(Year.chore(s).contains("비가") and not s.crop_needs_care(0), "rain handles water")
	s.sleep_until_morning()
	check(Year.chore(s).contains("물을"), "next dry morning")
	s.perform_action(0)
	s.sleep_until_morning()
	s.sleep_until_morning()
	check(Year.chore(s).contains("수확"), "harvest")
	s.perform_action(0)
	check(Year.chore(s).contains("사료 작업대"), "mill carrot")
	s.perform_action(6)
	check(Year.chore(s).contains("젖소"), "care for cow")
	s.housing_care(7,0)
	check(Year.chore(s).contains("닭장"), "chicken after cow")
	s.sleep_until_morning()
	check(Year.chore(s).contains("우유"), "ready produce")
	s.vitals.stamina = 0
	check(Year.chore(s).contains("보리주먹밥"), "rest with stock")
	s.minute_of_day = 70
	check(Year.chore(s).contains("잠을"), "rest after midnight")
	var pigs := State.new()
	pigs.coins = 4000
	pigs.add_item("wood",12)
	pigs.housing_build("pig")
	pigs.housing_buy(18)
	pigs.housing_buy(18)
	pigs.add_item("feed",4)
	pigs.housing_care(7,0)
	pigs.housing_care(12,0)
	check(not Year.chore(pigs).contains("돼지"),"no individual advice for the pig building")
	pigs.add_item("feed",2)
	check(Year.chore(pigs).contains("축사 앞에서 E. 사료 4개"),"use group feeding at pig building")
	var book := Book.new()
	root.add_child(book)
	var starter := State.new()
	var unchanged := starter.snapshot()
	book.open_book(starter)
	await process_frame
	await process_frame
	var spread := book._content.get_node("Diary") as VBoxContainer
	var buttons := spread.get_child(0)
	check(buttons.get_child(1).disabled, "no dates before settlement")
	for week in range(17):
		await process_frame
		await process_frame
		check(book._diary_week == week, "week %d" % week)
		check(buttons.get_child(0).text.contains(Year.page(week).date), "week's date")
		check(spread.size.x <= book._scroll.size.x and spread.size.y <= book._scroll.size.y, "fits 640x360, week %d %s" % [week,spread.size])
		if week < 16:
			buttons.get_child(3).pressed.emit()
	buttons.get_child(1).pressed.emit()
	check(book._diary_week == 15, "return to winter")
	buttons.get_child(2).pressed.emit()
	check(book._diary_week == 0 and starter.snapshot() == unchanged, "return to today, read-only")
	book.open_book(farm)
	check(book._diary_week == 16, "reopens on current week")
	book.queue_free()
	await process_frame
	if failures == 0:
		print("HOMESTEAD YEAR TEST PASS: 112 dawns, farm chores, read-only calendar, book navigation and year rollover.")
	quit(1 if failures else 0)
