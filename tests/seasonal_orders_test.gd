extends SceneTree
const GameState = preload("res://scripts/game_state.gd")
const SaveStore = preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	test_cycle()
	test_save()
	if failures == 0:
		print("SEASONAL ORDERS TEST PASS: eight recurring commissions, new-year renewal, atomic goods/coins, save and legacy migration, corruption rejection.")
	else:
		printerr("SEASONAL ORDERS TEST FAIL: ", failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func stock_order(state, order: Dictionary) -> void:
	for id in order.needs:
		state.add_item(id, int(order.needs[id]))

func test_cycle() -> void:
	var state := GameState.new()
	var before := state.snapshot()
	state.complete_seasonal_order(-1)
	state.complete_seasonal_order(2)
	state.complete_seasonal_order(0)
	check(state.snapshot() == before and not state.seasonal_order_available(-1) and not state.seasonal_order_available(0), "invalid and under-stocked commissions are atomic")
	var detached: Array = state.seasonal_orders()
	detached[0].needs.clear()
	check(not state.seasonal_orders()[0].needs.is_empty(), "catalog is detached")
	state.add_item("wood",4)
	state.complete_order(2)
	check(state.order_completed(2), "existing permanent commission still works")
	var all_titles: Array[String] = []
	for cycle in range(5):
		state.day = 1 + cycle * 28
		var orders: Array = state.seasonal_orders()
		check(orders.size() == 2, "two commissions each seasonal rotation")
		for index in range(orders.size()):
			var order: Dictionary = orders[index]
			if cycle < 4:
				check(not all_titles.has(order.title), "seasonal title unique")
				all_titles.append(order.title)
			else:
				check(order.title == all_titles[index], "new-year spring commission renews")
			check(not state.seasonal_order_completed(index), "new cycle available even same index")
			stock_order(state, order)
			check(state.seasonal_order_available(index), "stocked commission available")
			var coins_before := state.coins
			var inventory_before: Dictionary = state.snapshot().inventory
			state.complete_seasonal_order(index)
			check(state.seasonal_order_completed(index) and not state.seasonal_order_available(index) and state.coins == coins_before + int(order.reward), "claim exact reward once")
			for id in order.needs:
				check(state.item_count(id) == int(inventory_before[id]) - int(order.needs[id]), "exact goods deduction")
			stock_order(state, order) # enough goods once again
			before = state.snapshot()
			state.complete_seasonal_order(index)
			check(state.snapshot() == before, "no duplicate claim with spare goods")
		check(state.snapshot().seasonal_claims == {"cycle":cycle, "indexes":[0,1]}, "latest cycle stored without unbounded history")
		check(state.order_completed(2), "permanent order not reset on cycle")
		state.day += 27
		check(state.seasonal_order_completed(0) and state.seasonal_order_completed(1), "same season later day retains both claims")
	check(all_titles.size() == 8, "eight distinct provisional commissions")

	var capped := GameState.new()
	var order: Dictionary = capped.seasonal_orders()[0]
	stock_order(capped, order)
	capped.coins = GameState.MAX_COINS - int(order.reward) + 1
	before = capped.snapshot()
	capped.complete_seasonal_order(0)
	check(capped.snapshot() == before and not capped.seasonal_order_available(0), "coin cap and no false claim")
	capped.coins -= 1
	check(capped.seasonal_order_available(0), "exact reward headroom available")
	capped.complete_seasonal_order(0)
	check(capped.coins == GameState.MAX_COINS and capped.seasonal_order_completed(0), "exact cap allowed")

func test_save() -> void:
	var state := GameState.new()
	state.day = 29
	stock_order(state, state.seasonal_orders()[0])
	state.complete_seasonal_order(0)
	state.add_item("wood",4)
	state.complete_order(2)
	var saved := state.snapshot()
	var path := "user://seasonal_orders_test_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	check(SaveStore.save_game(state, Vector2(2,3), path).is_empty(), "v6 save claimed cycle")
	var loaded := GameState.new()
	check(SaveStore.load_game(loaded, path).ok and loaded.snapshot() == saved and loaded.seasonal_order_completed(0), "v6 claim roundtrip")
	stock_order(loaded, loaded.seasonal_orders()[0])
	var before := loaded.snapshot()
	loaded.complete_seasonal_order(0)
	check(loaded.snapshot() == before, "reload no duplicate")
	loaded.day = 57
	check(not loaded.seasonal_order_completed(0) and loaded.snapshot().seasonal_claims.cycle == 1, "past recorded cycle harmless until next claim")
	check(SaveStore.save_game(loaded, Vector2(2,3), path).is_empty(), "save unclaimed new season with older marker")
	var expected := loaded.snapshot()
	check(SaveStore.load_game(loaded, path).ok and loaded.snapshot() == expected, "past-marker save roundtrip")

	for invalid in [
		null, [], {},
		{"cycle":2,"indexes":[0]}, # future
		{"cycle":-2,"indexes":[]},
		{"cycle":-1,"indexes":[0]},
		{"cycle":1,"indexes":[]},
		{"cycle":1,"indexes":[0,0]},
		{"cycle":1,"indexes":[2]},
		{"cycle":1,"indexes":[true]},
		{"cycle":1,"indexes":["0"]},
		{"cycle":1.5,"indexes":[0]},
		{"cycle":"1","indexes":[0]},
		{"cycle":1,"indexes":[0],"extra":true},
	]:
		var bad := saved.duplicate(true)
		bad.seasonal_claims = invalid
		check(not loaded.restore(bad) and loaded.snapshot() == expected, "invalid seasonal claim rejected " + str(invalid))
	var bad := saved.duplicate(true)
	bad.erase("seasonal_claims")
	bad.erase("vitals")
	bad.erase("tilled")
	bad.erase("forage_claims")
	check(not loaded.restore(bad) and loaded.snapshot() == expected, "v6 missing seasonal claims")
	var v5 := saved.duplicate(true)
	for key in ["crop_ids","selected_crop","progress"]:
		v5.erase(key)
	v5.erase("crop_care")
	v5.erase("kitchen")
	v5.erase("fishing")
	v5.schema_version = 5
	v5.day = 8
	v5.industry.livestock.erase("32")
	v5.industry.livestock.erase("33")
	v5.crop_states = v5.crop_states.slice(0,4)
	v5.crop_timers = v5.crop_timers.slice(0,4)
	v5.industry.fertilized = v5.industry.fertilized.slice(0,4)
	check(not loaded.restore(v5) and loaded.snapshot() == expected, "v5 disguised seasonal claim rejected")
	v5.erase("seasonal_claims")
	v5.erase("vitals")
	v5.erase("tilled")
	v5.erase("forage_claims")
	check(loaded.restore(v5) and loaded.snapshot().seasonal_claims == {"cycle":-1,"indexes":[]} and not loaded.seasonal_order_completed(0) and loaded.order_completed(2), "v5 migration defaults seasonal ledger and preserves permanent claims")
	for suffix in ["", ".bak", ".rollback", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
