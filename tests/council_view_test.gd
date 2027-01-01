extends SceneTree
## In-memory Main scene. Only dates, supplies and walking positions are set up
## by the test. The player earns council standing via real village input.
const Scene = preload("res://scenes/main.tscn")
const Farm = preload("res://scripts/game_state.gd")
const Region = preload("res://scripts/region_map.gd")
const Art = preload("res://scripts/minhwa_art.gd")
var world
var farm: Farm
var area: Region
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ", label)

func key(code: int, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	root.push_input(event, true)

func tap(code: int) -> void:
	key(code, true)
	key(code, false)

func click(box: Rect2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = area.council_view.get_global_transform_with_canvas() * box.get_center()
		event.pressed = down
		root.push_input(event, true)

func enrollment() -> void:
	var ui := area.council_view
	area.open_region(farm, "creek")
	tap(KEY_F4)
	check(not area.browsing() and not ui.visible, "hall only in village")
	area.open_region(farm, "village")
	area.set_process(false)
	farm.minute_of_day = 600
	key(KEY_D, true)
	tap(KEY_F4)
	key(KEY_D, false)
	check(ui.visible and area.browsing() and area.suspended, "F4 suspends the street")
	var before := area.avatar
	world._physics_process(10.0)
	area._process(1.0)
	tap(KEY_F2)
	tap(KEY_M)
	check(farm.minute_of_day == 600 and area.avatar == before, "street and clock paused")
	check(not world.hearts.visible and not area.guide.visible, "other overlays blocked")
	tap(KEY_ENTER)
	check(not ui.confirming and not ui.receipt.is_empty() and not farm.council.joined, "year one preview")
	tap(KEY_F4)
	area._process(0.05)
	world._physics_process(3.0)
	check(not area.browsing() and not area.suspended and area.visible, "F4 closes only the hall")
	check(farm.minute_of_day > 600 and area.avatar == before, "clock resumes without stale direction")
	farm.day = 113
	tap(KEY_F4)
	tap(KEY_ENTER)
	check(ui.confirming and not farm.council.joined, "signup is pending")
	tap(KEY_ESCAPE)
	check(ui.visible and not ui.confirming and not farm.council.joined, "cancel signup")
	tap(KEY_ENTER)
	tap(KEY_ENTER)
	check(farm.council.joined == 113 and not ui.receipt.is_empty(), "confirmed signup")
	tap(KEY_ENTER)
	check(ui.tab == 1 and ui.index == 0, "joined member shortcut")
	tap(KEY_ESCAPE)

func friendships() -> void:
	var greetings := 0
	for day in range(114, 119):
		farm.day = day
		farm.minute_of_day = 840
		for person in area.residents():
			if not person.id in farm.council.RESIDENTS or person.opacity < 0.5:
				continue
			area.avatar = person.pos
			if area._nearest().get("id", "") != person.id:
				continue
			tap(KEY_T)
			tap(KEY_T)
			if day == 114:
				check(farm.council.talks.get(person.id, []) == [1, day], "one daily greeting " + person.id)
				greetings += 1
	check(greetings >= 6 and farm.council.info(farm).network >= 6, "friendships from village conversations")

func service() -> void:
	var ui := area.council_view
	farm.coins = 120000
	farm.add_item("wood", 8)
	# Each shift is in a different week and market work always falls on a market day.
	for i in 12:
		farm.day = 150 + 15 * i
		farm.minute_of_day = 600
		tap(KEY_F4)
		tap(KEY_RIGHT)
		for step in i % 4:
			tap(KEY_DOWN)
		check(ui.tab == 1 and ui.index == i % 4, "service selection %d" % i)
		tap(KEY_ENTER)
		tap(KEY_ENTER)
		check(farm.council.service() == i + 1 and farm.minute_of_day == 660, "one shift %d" % i)
		tap(KEY_ENTER)
		check(not ui.confirming and farm.minute_of_day == 660, "same week blocked")
		tap(KEY_ESCAPE)
	check(farm.council.counts == [3, 3, 3, 3], "all service choices")

func ballot_and_budget() -> void:
	var ui := area.council_view
	farm.day = 323
	tap(KEY_F4)
	tap(KEY_3)
	tap(KEY_ENTER)
	check(ui.tab == 2 and ui.confirming and not farm.council.chief(farm.day), "eligible ballot")
	tap(KEY_ENTER)
	check(farm.council.chief(farm.day) and farm.minute_of_day == 720, "election through hall")
	var balance := farm.council.funds
	var cash := farm.coins
	var offer := farm.council.request(farm.day)
	var price := farm.council.cost(offer, farm.day)
	click(ui._tab_box(3))
	click(ui._row_box(offer))
	click(ui.ACTION)
	check(ui.confirming and ui.index == offer and ui.tab == 3, "resident proposal by mouse")
	click(ui.NO)
	check(not ui.confirming and farm.council.funds == balance, "cancel without payment")
	click(ui.ACTION)
	click(ui.YES)
	check(farm.council.levels[offer] == 1 and farm.council.funds == balance - price, "project debited once")
	check(farm.coins == cash and farm.minute_of_day == 750, "village money only")
	click(ui.ACTION)
	check(not ui.confirming and farm.council.funds == balance - price, "one project per season")
	tap(KEY_TAB)
	check(ui.tab == 4 and ui.index == 0 and ui._pages() > 1, "multi-page minutes")
	click(ui.NEXT)
	check(ui.index == 1, "next page")
	tap(KEY_UP)
	check(ui.index == 0, "keyboard previous page")
	click(ui.CLOSE)
	check(area.visible and not area.browsing() and not area.suspended, "return to village")
	tap(KEY_F4)
	tap(KEY_6)
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(ui.tab==5 and ui.index==1 and ui.confirming and farm.council.direction(farm.day)=="","land decision pending")
	tap(KEY_ESCAPE)
	check(not ui.confirming and farm.council.direction(farm.day)=="","cancel without policy")
	click(ui._row_box(2))
	click(ui.ACTION)
	click(ui.YES)
	check(farm.council.direction(farm.day)=="water" and farm.minute_of_day==780,"water policy by mouse")
	tap(KEY_DOWN)
	tap(KEY_ENTER)
	check(not ui.confirming and farm.council.direction(farm.day)=="water","changing policy blocked")
	tap(KEY_ESCAPE)
	area._talk({"id":"market","name":"옥분","pos":area.avatar,"line":"어서 와요."})
	tap(KEY_1)
	tap(KEY_ENTER)
	check(area.chat.turn==2 and "포구" in area.chat.replies[0][2] and area.chat.replies[1][0]=="장터 소문","fishing village dialogue preserves rumor")
	tap(KEY_ENTER)
	tap(KEY_F4)
	area.close_region()
	check(not ui.visible and not area.browsing() and not area.suspended, "forced exit cleans up")

func run() -> void:
	world = Scene.instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	farm = world.state
	farm.start_farm()
	area = world.regions
	enrollment()
	friendships()
	service()
	ballot_and_budget()
	world.queue_free()
	await process_frame
	await process_frame
	Art.clear_cache()
	print("COUNCIL VIEW ", checks, " checks, ", failures, " failures")
	quit(int(failures != 0))
