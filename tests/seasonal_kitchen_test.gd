extends SceneTree

const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func _initialize() -> void:
	test_catalog()
	test_recommendations()
	test_restore()
	if failures == 0:
		print("SEASONAL KITCHEN PASS: available crop/animal/fishing ingredients, output capacity, 2/3-day spacing, 8/season, no duplicate messages, cross-season cooldown, permanent cooked collection, strict atomic save validation.")
	quit(0 if failures == 0 else 1)

func stocked() -> Dictionary:
	var inventory := {}
	for recipe in Kitchen.RECIPES.values():
		for id in recipe.needs:
			inventory[id] = 100
	return inventory

func test_catalog() -> void:
	var valid_inputs := ["old_ginseng","shiitake","rice_ball","tomato","cucumber","pepper","lettuce","zucchini","carrot","potato","corn","buckwheat","springbell","honeybean","ember_pumpkin","frostleaf","moonroot","milk","egg","goat_milk","duck_egg","silkie_egg","fish_dark_chub","fish_mountain_trout","fish_pale_chub"]
	for id in Kitchen.RECIPES:
		var r: Dictionary = Kitchen.RECIPES[id]
		check(not r.label.is_empty() and not r.tip.is_empty() and r.stamina > 0 and r.health >= 0 and r.mana >= 0, "dish data " + id)
		for ingredient in r.needs:
			check(ingredient in valid_inputs and r.needs[ingredient] > 0, "existing farm product " + ingredient)
	for day in [1,29,57,85]:
		check(Kitchen.recipe_ids(day).size() > 8, "season catalog sufficient for limit")
	check("cook_naengi_egg_soup" in Kitchen.recipe_ids(1) and not "cook_naengi_egg_soup" in Kitchen.recipe_ids(29), "spring dish only in spring")
	check("cook_cabbage_pancake" in Kitchen.recipe_ids(85) and not "cook_cabbage_pancake" in Kitchen.recipe_ids(57), "winter dish only in winter")
	check(not Kitchen.can_cook("cook_potato_pancake",1,{"potato":1}),"missing ingredients")
	check(not Kitchen.can_cook("cook_potato_pancake",1,{"potato":1,"egg":0.5}),"fractional stock")
	check(Kitchen.can_cook("cook_potato_pancake",1,{"potato":1,"egg":1}),"exact ingredients")
	check(not Kitchen.can_cook("cook_potato_pancake",1,{"potato":1,"egg":1,"cook_potato_pancake":Kitchen.MAX_STACK}),"output cap")
	check(Kitchen.can_cook("cook_river_fish_stew", 1, {"fish_dark_chub":1,"carrot":1}),"actual stream fish used for stew")
	check(Kitchen.can_cook("cook_trout_grill", 85, {"fish_mountain_trout":1,"carrot":1}),"winter trout cooking")
	check(Kitchen.can_cook("cook_river_fish_pancake", 29, {"fish_pale_chub":1,"egg":1}),"fish and animal product integration")
	check(not Kitchen.can_cook("cook_trout_grill", 85, {"carrot":1}),"no phantom ingredients for fish cooking")
	var full := {"potato":2,"egg":2}
	for i in range(126):
		full["filler_%d" % i] = 1
	check(not Kitchen.can_cook("cook_potato_pancake",1,full),"full inventory and inputs remain")
	full.potato = 1
	check(Kitchen.can_cook("cook_potato_pancake",1,full),"consumed input frees output slot")
	check(Kitchen.recipe_ids(0).is_empty() and Kitchen.recipe_ids(Kitchen.MAX_DAY+1).is_empty(),"invalid day")
	check(not Kitchen.has_ingredients("unknown", {}),"unknown dish")

func test_recommendations() -> void:
	var k := Kitchen.new()
	var initial := k.snapshot()
	check(k.take_recommendation(1,{}) == "" and k.snapshot() == initial,"empty inventory cannot consume a notification slot")
	var stock := stocked()
	var expected := k.peek_recommendation(1,stock)
	check(not expected.is_empty() and k.snapshot() == initial,"peek is non-mutating")
	check(k.take_recommendation(1,stock) == expected,"first delivery")
	var once := k.snapshot()
	check(k.take_recommendation(1,stock).is_empty() and k.take_recommendation(2,stock).is_empty() and k.take_recommendation(3,stock).is_empty() and k.snapshot() == once,"same day and cooldown")
	var all: Array[String] = [expected]
	var day := 4
	while day <= 28:
		var id := k.take_recommendation(day,stock)
		if not id.is_empty():
			check(not all.has(id),"recipe cannot repeat in season")
			all.append(id)
		day += 1
	check(all.size() == 8 and k.snapshot().recommended.size() == 8,"exact maximum eight when fully stocked")
	check(k.take_recommendation(28,stock).is_empty(),"season cap prevents further offers")
	check(not k.take_recommendation(29,stock).is_empty() and k.snapshot().cycle == 1 and k.snapshot().recommended.size() == 1,"fresh season resets recipe ledger")
	var near := Kitchen.new()
	check(not near.take_recommendation(28,stock).is_empty(),"late spring first delivery")
	check(near.take_recommendation(29,stock).is_empty() and near.take_recommendation(30,stock).is_empty(),"global cooldown not bypassed by next season")
	check(not near.take_recommendation(31,stock).is_empty(),"cross-season cooldown expiry")
	var single := Kitchen.new()
	for day2 in range(1,29):
		var recipe := single.take_recommendation(day2,{"potato":1,"egg":1})
		if day2 == 1:
			check(recipe == "cook_potato_pancake","only available recipe is chosen")
		else:
			check(recipe.is_empty(),"no repeat if only one available")
	var fish := Kitchen.new()
	check(fish.take_recommendation(1,{"fish_mountain_trout":1,"carrot":1}) == "cook_trout_grill","fish recipe recommended if ingredients present")
	check(fish.take_recommendation(4,{"fish_mountain_trout":1,"carrot":1}).is_empty(),"fish recipe not repeatedly suggested")

func test_restore() -> void:
	var k := Kitchen.new()
	var stock := stocked()
	k.take_recommendation(1,stock)
	k.take_recommendation(4,stock)
	check(k.mark_cooked("cook_potato_pancake") and k.mark_cooked("cook_potato_pancake") and k.mark_cooked("cook_trout_grill"),"valid cooking unlocks collection once")
	check(not k.mark_cooked("unknown"),"invalid recipe cannot unlock")
	check(k.discovered() == ["cook_potato_pancake","cook_trout_grill"],"distinct successful recipe collection")
	var collection := k.discovered()
	collection.clear()
	check(k.discovered().size() == 2,"collection is detached")
	var original := k.snapshot()
	var clone := Kitchen.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(original)),4) and clone.snapshot() == original,"JSON integer-valued floats accepted")
	check(clone.take_recommendation(4,stock).is_empty() and clone.take_recommendation(5,stock).is_empty(),"reload preserves cooldown")
	check(not clone.take_recommendation(6,stock).is_empty(),"restored sequence continues")
	var before := clone.snapshot()
	for invalid in [null,[],{},{"enabled":true,"last_day":7,"cycle":0,"recommended":["cook_steamed_egg"]},{"enabled":true,"last_day":6,"cycle":1,"recommended":["cook_steamed_egg"]},{"enabled":true,"last_day":1,"cycle":0,"recommended":["cook_steamed_egg","cook_carrot_omelette"]},{"enabled":true,"last_day":6,"cycle":0,"recommended":["cook_steamed_egg","cook_steamed_egg"]},{"enabled":true,"last_day":6,"cycle":0,"recommended":["cook_cabbage_pancake"]},{"enabled":true,"last_day":0,"cycle":-1,"recommended":["cook_steamed_egg"]},{"enabled":true,"last_day":0,"cycle":0,"recommended":[]}]:
		check(not clone.restore(invalid,6) and clone.snapshot() == before,"malformed ledger rejected atomically")
	var bad_collection := before.duplicate(true)
	bad_collection.discovered.append("cook_potato_pancake")
	check(not clone.restore(bad_collection,6) and clone.snapshot() == before,"duplicate collection entry rejected")
	bad_collection.discovered = ["unknown"]
	check(not clone.restore(bad_collection,6) and clone.snapshot() == before,"unknown collection entry rejected")
	bad_collection.discovered = "not an array"
	check(not clone.restore(bad_collection,6) and clone.snapshot() == before,"invalid collection type rejected")
	var legacy := before.duplicate(true)
	legacy.erase("discovered")
	check(Kitchen.new().restore(legacy,6),"pre-collection snapshot still readable")
	var detached := clone.snapshot()
	detached.recommended.clear()
	check(clone.snapshot() == before,"snapshot detached")
	check(clone.last_recommended == before.recommended[-1],"last delivered recipe accessible")
	clone.enabled = false
	var muted := clone.snapshot()
	check(clone.take_recommendation(15,stock).is_empty() and clone.snapshot() == muted,"disabled notification does not consume slot")
	var another := Kitchen.new()
	check(another.restore(muted,15) and not another.enabled and another.last_recommended == clone.last_recommended,"mute and last recipe persist")
	var invalid_enabled := muted.duplicate(true)
	invalid_enabled.enabled = 1
	check(not another.restore(invalid_enabled,15) and another.snapshot() == muted,"mute type strict")
	another.enabled = true
	check(not another.take_recommendation(15,stock).is_empty(),"unmute resumes eligible recommendations")
	check(clone.restore(Kitchen.new().snapshot(),6) and clone.enabled and clone.last_recommended.is_empty() and clone.discovered().is_empty(),"new/legacy empty data valid")
