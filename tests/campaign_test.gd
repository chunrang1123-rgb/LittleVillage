extends SceneTree
## A full demo campaign from genuine starting resources: no debug grants,
## arbitrary date edits, or direct manipulation of state.
const GameState = preload("res://scripts/game_state.gd")
const TARGETS := {"milk":7,"egg":12,"wool":13,"goat_milk":14,"duck_egg":15,"angora_wool":16,"alpaca_fiber":17,"truffle":18}
var farm := GameState.new()
var failures := 0
func _initialize() -> void:
	_wood(20)
	for target in range(12,19):
		if not farm.animal_owned(target):
			farm.perform_action(target)
		check(farm.animal_owned(target),"unlock %d" % target)
	farm.perform_action(10)
	farm.perform_action(11)
	check(farm.compost_built and farm.barn_upgraded,"all facilities")
	_wood(24)
	farm.perform_action(5)
	for i in range(GameState.ORDERS.size()):
		var order: Dictionary = GameState.ORDERS[i]
		# Make animal feed first so it cannot accidentally consume the
		# carrots reserved for the customer's delivery.
		for id in order.needs:
			if TARGETS.has(id):
				_animal(TARGETS[id], id, int(order.needs[id]))
		if order.needs.has("compost"):
			while farm.item_count("compost") < int(order.needs.compost):
				if farm.item_count("manure") < 1:
					_animal(7,"milk",farm.item_count("milk")+1)
				farm.perform_action(10)
		if order.needs.has("wood"):
			_wood(int(order.needs.wood))
		if order.needs.has("carrot"):
			_crop(int(order.needs.carrot))
		check(farm.order_available(i),"order %d ready" % i)
		var before := farm.coins
		farm.complete_order(i)
		check(farm.order_completed(i) and farm.coins == before+int(order.reward),"order %d delivered" % i)
		var after := farm.snapshot()
		farm.complete_order(i)
		check(farm.snapshot()==after,"order %d cannot repeat" % i)
	# Reach all conditions by normal sleep/harvest actions.
	for condition in [["Spring","Rain","rainroot"],["Summer","Clear","sunfruit"],["Autumn","Wind","amber_carrot"],["Winter","Snow","frost_carrot"]]:
		if farm.seeds <= 0:
			farm.perform_action(4)
		farm.perform_action(0)
		if farm.crop_states[0] == GameState.CropState.PLANTED:
			farm.perform_action(0)
		farm.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
		var safety := 0
		while (farm.season_name()!=condition[0] or farm.weather_name()!=condition[1]) and safety < 113:
			farm.sleep_until_morning()
			safety += 1
		check(safety<113,"reachable weather "+condition[1])
		var old := farm.item_count(condition[2])
		farm.perform_action(0)
		check(farm.item_count(condition[2])==old+1,"special harvested "+condition[2])
	check(farm.coins>16,"sustainable profitable campaign")
	if failures==0:
		print("CAMPAIGN TEST PASS: initial resources only, all eight animal pens and facilities, all 8 contracts, every seasonal special crop; no reward duplication.")
		quit(0)
	else:
		quit(1)
func _wood(amount:int) -> void:
	var attempts := 0
	while farm.item_count("wood") < amount and attempts<100:
		if farm.vitals.stamina < 25:
			farm.sleep_until_morning()
		farm.perform_action(8)
		farm.perform_action(9)
		farm.tick(GameState.production_real_seconds(10.0))
		farm.perform_action(8)
		farm.perform_action(9)
		attempts+=1
	check(farm.item_count("wood")>=amount,"wood production")
func _crop(amount:int) -> void:
	var attempts := 0
	while farm.carrots<amount and attempts<200:
		if farm.seeds<=0:
			farm.perform_action(4)
		farm.perform_action(0)
		if farm.crop_states[0]==GameState.CropState.PLANTED:
			farm.perform_action(0)
		farm.tick(GameState.production_real_seconds(GameState.GROW_SECONDS))
		farm.perform_action(0)
		attempts+=1
	check(farm.carrots>=amount,"crop production")
func _feed(amount:int) -> void:
	var attempts:=0
	while farm.item_count("feed")<amount and attempts<20:
		_crop(1)
		farm.perform_action(6)
		attempts+=1
	check(farm.item_count("feed")>=amount,"feed production")
func _animal(target:int,product:String,amount:int) -> void:
	var feed:=1 if target==7 else int(GameState.LIVESTOCK[target].feed)
	var seconds:=6.0 if target==7 else float(GameState.LIVESTOCK[target].seconds)
	var attempts:=0
	while farm.item_count(product)<amount and attempts<50:
		_feed(feed)
		farm.perform_action(target)
		farm.tick(GameState.production_real_seconds(seconds))
		farm.perform_action(target)
		attempts+=1
	check(farm.item_count(product)>=amount,"animal production "+product)
func check(condition:bool,description:String) -> void:
	if not condition:
		failures+=1
		printerr("FAIL: "+description)
