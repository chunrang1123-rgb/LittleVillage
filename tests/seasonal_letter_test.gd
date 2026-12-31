extends SceneTree

const Letter = preload("res://scripts/seasonal_letter.gd")
const Light = preload("res://scripts/seasonal_light.gd")
const Farm = preload("res://scripts/game_state.gd")
var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", what)

func _initialize() -> void:
	var calls := Letter.new()
	var farm := Farm.new()
	var count := 0
	var dishes := {14:"cook_naengi_pancake",42:"cook_potato_pancake",70:"cook_buckwheat_pancake",98:"redbean_porridge"}
	for day in range(1, Light.DAYS_PER_YEAR*2 + 1):
		farm.day = day
		var date := Light.year_day(day)
		var before := calls.snapshot()
		var message := calls.details(farm)
		if not dishes.has(date):
			check(message.is_empty(), "no call on day %d" % day)
			calls.claim(farm)
			check(calls.last_claim == before, "no claim on ordinary days")
			continue
		count += 1
		var item: String = dishes[date]
		check(not message.claimed and message.item == item and message.author == "할머니" and message.title.begins_with(Light.term(day)) and not message.body.is_empty(), "fresh term call")
		if date == 98:
			check(message.label == "동지팥죽" and message.body.contains("새알심"), "winter solstice story")
		else:
			check(farm.food_catalog()[item].label == message.label, "seasonal gift in recipe catalog")
		message.label = "수정"
		check(calls.snapshot() == before and calls.details(farm).label != "수정", "detached preview")
		var old := farm.item_count(item)
		calls.claim(farm)
		check(farm.item_count(item) == old+1 and calls.details(farm).claimed and calls.snapshot() == day, "one meal granted")
		var restored := Letter.new()
		check(restored.restore(JSON.parse_string(JSON.stringify(calls.snapshot())),day), "JSON-compatible integer")
		farm.minute_of_day = 119
		restored.claim(farm)
		check(restored.details(farm).claimed and farm.item_count(item) == old+1, "no duplicate claim after midnight or reload")
		farm.minute_of_day = 360
	check(count == 8 and farm.kitchen.discovered().is_empty(), "four term calls per year and no fabricated recipe discovery")

	var full := Farm.new()
	full.day = 98
	full.add_item("redbean_porridge",Farm.MAX_ITEM_COUNT)
	var retry := Letter.new()
	retry.claim(full)
	check(not retry.details(full).claimed and retry.snapshot() == 0, "full bag leaves winter gift available")
	full.remove_item("redbean_porridge",1)
	retry.claim(full)
	check(retry.last_claim == 98 and full.item_count("redbean_porridge") == Farm.MAX_ITEM_COUNT, "retry before bed")
	full.day = 14
	retry.claim(full)
	check(retry.snapshot() == 98 and full.item_count("cook_naengi_pancake") == 0, "rewound dates cannot reclaim old calls")
	for bad in [null, "42", -1, false, 14.5, NAN, INF, 1, 61, 85, 126, {}, []]:
		check(not retry.restore(bad,98) and retry.snapshot() == 98, "reject future, invalid and non-call values atomically")
	check(retry.restore(0,1) and retry.last_claim == 0, "empty initial save")
	if failures == 0:
		print("SEASONAL LETTER PASS: 224-day calendar, one-time food gifts, detached calls, midnight/reload, full bag retry, validation")
	quit(1 if failures else 0)
