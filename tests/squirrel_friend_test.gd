extends SceneTree

const Friend = preload("res://scripts/squirrel_friend.gd")
const Farm = preload("res://scripts/game_state.gd")
var failures := 0

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", reason)

func _initialize() -> void:
	var animal := Friend.new()
	var farm := Farm.new()
	var empty := animal.snapshot()
	for day in range(1, Farm.DAYS_PER_YEAR+1):
		farm.day = day
		for minute in [0, 119, 359, 360, 480, 719, 720, 1439]:
			farm.minute_of_day = minute
			var should_meet: bool = day >= 57 and day <= 84 and minute >= 360 and minute < 720 and farm.weather_name() in ["Clear", "Wind"]
			check(animal.eligible(farm) == should_meet, "season/weather/hour window %d %d" % [day,minute])
			if not should_meet:
				animal.encounter(farm)
				check(animal.snapshot() == empty, "ineligible visit must not advance")
	farm.day = 57
	farm.minute_of_day = 480
	var voices: Array[String] = []
	for day in [57,58,60,61]:
		farm.day = day
		var previous := animal.stage
		check(animal.eligible(farm), "valid first visit on day %d" % day)
		var line := animal.encounter(farm)
		check(not line.is_empty() and line not in voices, "distinct Korean events")
		voices.append(line)
		check(animal.stage == previous+1 and animal.last_day == day, "one new stage")
		var clone := Friend.new()
		var parsed = JSON.parse_string(JSON.stringify(animal.snapshot()))
		check(clone.restore(parsed,day) and clone.snapshot() == animal.snapshot(), "JSON roundtrip")
		clone.encounter(farm)
		check(clone.snapshot() == animal.snapshot() and not clone.eligible(farm), "repeat visit after reload")
		if previous < 3:
			check(farm.item_count("moonroot_seed") == 0 and farm.item_count("springbell_seed") == 0, "no early reward")
	check(animal.stage == 4 and animal.gift_claimed, "fourth visit reveals seed store")
	check(farm.item_count("moonroot_seed") == 1 and farm.item_count("springbell_seed") == 1, "gift exactly once")
	farm.day = 57 + Farm.DAYS_PER_YEAR
	animal.encounter(farm)
	check(farm.item_count("moonroot_seed") == 1 and farm.item_count("springbell_seed") == 1, "no new reward next year")

	var full := Farm.new()
	check(full.add_item("springbell_seed",Farm.MAX_ITEM_COUNT), "fill second gift stack")
	var friend := Friend.new()
	for day in [57,58,60,61]:
		full.day = day
		friend.encounter(full)
	check(friend.stage == 4 and not friend.gift_claimed and full.item_count("moonroot_seed") == 0, "full inventory preserves trust and no partial gift")
	var retry := Friend.new()
	check(retry.restore(friend.snapshot(),full.day), "pending state survives load")
	full.remove_item("springbell_seed",1)
	retry.encounter(full)
	check(retry.gift_claimed and full.item_count("moonroot_seed") == 1 and full.item_count("springbell_seed") == Farm.MAX_ITEM_COUNT, "retry after making space")
	retry.encounter(full)
	check(full.item_count("moonroot_seed") == 1, "retry can't duplicate gift")

	var autumn := Farm.new()
	var late := Friend.new()
	for day in [81,82,83,169]:
		autumn.day = day
		late.encounter(autumn)
		check(Friend.new().restore(late.snapshot(),day), "late visits persist between years")
	check(late.stage == 4 and late.gift_claimed, "friendship spans winters")

	var valid := animal.snapshot()
	for invalid in [null, 2, {}, {"stage":1,"last_day":0,"gift_claimed":false},{"stage":0,"last_day":57,"gift_claimed":false},{"stage":2,"last_day":58,"gift_claimed":true},{"stage":4,"last_day":57,"gift_claimed":false},{"stage":4,"last_day":62,"gift_claimed":true},{"stage":1,"last_day":40,"gift_claimed":false},{"stage":2.5,"last_day":58,"gift_claimed":false},{"stage":4,"last_day":61,"gift_claimed":1}]:
		check(not animal.restore(invalid,61) and animal.snapshot() == valid, "invalid payload rejected atomically")
	if not failures:
		print("SQUIRREL FRIEND PASS: 112-day weather sweep, 4 unique visits, year change, atomic gift retry, no replay, JSON restore")
	quit(1 if failures else 0)
