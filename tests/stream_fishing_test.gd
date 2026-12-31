extends SceneTree

const Fishing = preload("res://scripts/stream_fishing.gd")
const Vitals = preload("res://scripts/player_vitals.gd")

# Narrow fake farm exercises the public transaction protocol independently of
# the kitchen/building integration. Root verifies real farm integration.
class MockFarm extends RefCounted:
	const MAX_ITEM_COUNT := 1_000_000
	var day := 1
	var minute_of_day := 360
	var vitals := Vitals.new()
	var inventory := {}
	func season_name() -> String:
		return ["Spring","Summer","Autumn","Winter"][int((day-1)/28.0)%4]
	func weather_name() -> String:
		return ["Clear","Rain","Clear","Wind","Rain","Snow","Wind"][int((day-1)%7)]
	func add_item(id: String, amount: int) -> bool:
		if item_count(id)+amount > MAX_ITEM_COUNT:
			return false
		inventory[id] = item_count(id)+amount
		return true
	func item_count(id: String) -> int:
		return int(inventory.get(id,0))
	func sleep_until_morning() -> void:
		day += 1
		minute_of_day = 360
		vitals.refill()
	func snapshot() -> Dictionary:
		return {"day":day,"minute":minute_of_day,"inventory":inventory.duplicate(),"vitals":vitals.snapshot()}
	func restore(data:Dictionary) -> bool:
		day=data.day
		minute_of_day=data.minute
		inventory=data.inventory.duplicate()
		return vitals.restore(data.vitals)
var failures := 0

func _initialize() -> void:
	test_habitats()
	test_attempts()
	test_skill()
	test_restore()
	if failures == 0:
		print("STREAM FISHING TEST PASS: six creek fish, season/weather/time pool, guaranteed first catch, deterministic daily limit, stamina/cap atomicity, optional skill, strict save validation.")
	quit(0 if failures == 0 else 1)

func check(condition: bool, detail: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",detail)

func test_habitats() -> void:
	check(Fishing.FISH.size() == 20 and Fishing.FISH.keys().filter(func(id):return Fishing.habitat(id) == "creek").size() == 6,"fish catalog")
	var spring_clear := Fishing.available_fish("Spring","Clear",420)
	var spring_rain := Fishing.available_fish("Spring","Rain",420)
	var summer_day := Fishing.available_fish("Summer","Clear",720)
	var winter := Fishing.available_fish("Winter","Snow",1000)
	check("fish_shiner" in spring_clear and "fish_gudgeon" not in spring_clear,"spring sunrise clear")
	check("fish_gudgeon" in spring_rain and "fish_shiner" not in spring_rain,"spring sunrise rain")
	check("fish_dark_chub" in summer_day and "fish_shiner" not in summer_day,"summer day")
	check("fish_mountain_trout" in winter and "fish_pale_chub" not in winter,"winter snow dusk")
	check(Fishing.available_fish("Summer","Clear",10) == ["fish_minnow"],"late night wraps midnight")
	check(Fishing.available_fish("Summer","Clear",120).is_empty(),"02:00 closed")
	check(Fishing.available_fish("Summer","Clear",359).is_empty(),"before 06:00 closed")
	check(Fishing.available_fish("Summer","Clear",-1).is_empty() and Fishing.available_fish("Unknown","Clear",420).is_empty(),"invalid query")

func test_attempts() -> void:
	var farm := MockFarm.new()
	var fish := Fishing.new()
	check(fish.remaining(farm.day) == Fishing.MAX_ATTEMPTS,"fresh day")
	var first := fish.attempt(farm)
	check(first.ok and first.caught and farm.item_count(first.item) == 1 and first.remaining == 2,"guaranteed first fish delivered")
	check(farm.vitals.stamina == 100-Fishing.STAMINA_COST,"stamina paid once")
	check(fish.discovered() == [first.item],"first catch recorded")
	var detached := fish.discovered()
	detached.clear()
	check(fish.discovered() == [first.item],"discovery view is detached")
	var cloned_farm := MockFarm.new()
	var clone := Fishing.new()
	check(cloned_farm.restore(farm.snapshot()) and clone.restore(fish.snapshot()),"clone after first attempt")
	var second := fish.attempt(farm)
	var second_replay := clone.attempt(cloned_farm)
	check(second == second_replay and farm.snapshot() == cloned_farm.snapshot(),"deterministic across reload")
	var third := fish.attempt(farm)
	check(third.ok and third.remaining == 0 and farm.vitals.stamina == 100-Fishing.STAMINA_COST*3,"all valid casts pay stamina")
	var before := fish.snapshot()
	var before_farm := farm.snapshot()
	var fourth := fish.attempt(farm)
	check(not fourth.ok and fish.snapshot() == before and farm.snapshot() == before_farm,"daily cap prevents fourth")
	farm.sleep_until_morning()
	check(fish.remaining(farm.day) == 3 and fish.attempt(farm).ok,"new lifestyle day resets casts")
	check(fish.remaining(farm.day-1) == 0,"prior day cannot rewind claims")

	var limited := MockFarm.new()
	var locked := Fishing.new()
	limited.vitals.stamina = Fishing.STAMINA_COST-1
	before_farm = limited.snapshot()
	check(not locked.attempt(limited).ok and locked.snapshot() == {"day":0,"attempts":0,"discovered":[]} and limited.snapshot() == before_farm,"insufficient stamina atomic")
	limited.vitals.refill()
	# Capacity denial of first guaranteed catch never spends stamina or slot.
	for id in Fishing.FISH:
		limited.add_item(id,MockFarm.MAX_ITEM_COUNT)
	before_farm = limited.snapshot()
	check(not locked.attempt(limited).ok and locked.snapshot() == {"day":0,"attempts":0,"discovered":[]} and limited.snapshot() == before_farm,"full inventory atomic")
	limited.minute_of_day = 125
	check(not locked.attempt(limited).ok and locked.remaining(1) == 3,"closed hours atomic")

func test_skill() -> void:
	# Across a wide deterministic sample, optional timing skill must improve
	# expected catches/rare fishing, never require a minigame to begin.
	var normal_caught := 0
	var skilled_caught := 0
	var normal_rare := 0
	var skilled_rare := 0
	for day in range(1,113):
		var farm := MockFarm.new()
		var other := MockFarm.new()
		farm.day = day
		other.day = day
		farm.minute_of_day = 480
		other.minute_of_day = 480
		var fish := Fishing.new()
		var skill := Fishing.new()
		for _slot in range(Fishing.MAX_ATTEMPTS):
			var result := fish.attempt(farm)
			var skilled := skill.attempt(other,true)
			check(result.ok and skilled.ok,"both modes accepted")
			if result.caught:
				normal_caught += 1
				normal_rare += int(Fishing.FISH[result.item].rare)
			if skilled.caught:
				skilled_caught += 1
				skilled_rare += int(Fishing.FISH[skilled.item].rare)
			check(not result.caught or skilled.caught,"skill never lowers catch chance")
	check(normal_caught >= 112 and skilled_caught > normal_caught,"skill improves success over ordinary casts")
	check(skilled_rare > normal_rare,"skill improves rare catch frequency")

func test_restore() -> void:
	var fish := Fishing.new()
	var saved := {"day":12,"attempts":2,"discovered":["fish_minnow"]}
	check(fish.restore(JSON.parse_string(JSON.stringify(saved)),12) and fish.snapshot() == saved and fish.remaining(12) == 1,"JSON roundtrip")
	for invalid in [null,[],{},{"day":0,"attempts":1,"discovered":[]},{"day":1,"attempts":0,"discovered":["fish_minnow"]},{"day":13,"attempts":1,"discovered":["fish_minnow"]},{"day":-1,"attempts":1,"discovered":["fish_minnow"]},{"day":1.5,"attempts":1,"discovered":["fish_minnow"]},{"day":"12","attempts":2,"discovered":["fish_minnow"]},{"day":true,"attempts":1,"discovered":["fish_minnow"]},{"day":1,"attempts":4,"discovered":["fish_minnow"]},{"day":1,"attempts":-1,"discovered":["fish_minnow"]},{"day":1,"attempts":"2","discovered":["fish_minnow"]},{"day":1,"attempts":true,"discovered":["fish_minnow"]},{"day":1,"attempts":2.5,"discovered":["fish_minnow"]},{"day":12,"attempts":2,"discovered":["fish_minnow"],"extra":0},{"day":12,"attempts":2,"discovered":[]},{"day":12,"attempts":2,"discovered":["fish_minnow","fish_minnow"]},{"day":12,"attempts":2,"discovered":["missing"]},{"day":12,"attempts":2,"discovered":[true]},{"day":0,"attempts":0,"discovered":["fish_minnow"]}]:
		check(not fish.restore(invalid,12) and fish.snapshot() == saved,"invalid snapshot rejected atomically: "+str(invalid))
	check(fish.restore({"day":0,"attempts":0,"discovered":[]},12) and fish.remaining(12) == 3,"default state accepted")
