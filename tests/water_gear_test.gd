extends SceneTree
const Farm := preload("res://scripts/game_state.gd")
const Save := preload("res://scripts/save_store.gd")
const Fishing := preload("res://scripts/stream_fishing.gd")
var failures := 0

func check(ok: bool, detail: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",detail)

func _initialize() -> void:
	test_habitats()
	test_deployments()
	test_midnight()
	test_capacity()
	test_validation()
	if failures == 0:
		print("WATER GEAR PASS: seven waters, eight rigs, all 20 fish, location and daily limits, passive discovery, sleep, atomic haul, save/load.")
	quit(0 if failures == 0 else 1)

func test_habitats() -> void:
	var seen := {}
	var expected := {"pond":["pole","float"], "creek":["float","gyeonji"],
		"reservoir":["pole","float","lure"], "coast":["sea_float","surf","lure"], "rocks":["rock_float","surf","lure"], "boat":["boat_jig","sea_float","lure"], "island":["rock_float","sea_float"]}
	var farm := Farm.new()
	check(Fishing.rigs("nowhere").is_empty() and Fishing.habitat("wood") == "", "unknown fish and location")
	for site in expected:
		check(Fishing.rigs(site) == expected[site], "local rigs %s" % site)
		var home: String = "creek" if site == "pond" else site
		var differences := 0
		for day in range(1,113):
			farm.day = day
			if site=="island":
				if not Fishing.island_day(day): continue
				farm.fishing.rod_grade=2 if day>7 else 1
				farm.fishing.bait=3
				farm.fishing.use_bait=true
			for minute in [0,119,360,540,780,1020,1140,1439]:
				farm.minute_of_day = minute
				var pool := Fishing.available_fish(farm.season_name(),farm.weather_name(),minute,site)
				var first: String = farm.fishing.preview_catch(farm,site,expected[site][0])
				var second: String = farm.fishing.preview_catch(farm,site,expected[site][1])
				check(first in pool and second in pool, "fish available during active hours")
				for id in pool:
					check(Fishing.habitat(id) == home and farm.sale_prices()[id] > 0, "habitat and price")
					seen[id] = true
				differences += int(first != second)
		check(differences > 0, "changing rigs affects catch in %s" % site)
		for rig in expected[site]:
			var state := Farm.new()
			if site=="island": state.day=7
			var preview := state.fishing.preview_catch(state,site,rig)
			var catch_data := state.fishing.attempt(state,true,1,site,rig)
			var should_release:bool=Fishing.Lengths.release(preview,catch_data.mm)
			check(catch_data.ok and catch_data.caught and catch_data.item==preview and should_release==catch_data.released,"preview and release threshold")
			check(state.item_count(preview)==int(not should_release),"only legal catches enter inventory")
			var coins := state.coins
			state.sell_goods({preview:1})
			check(state.coins == coins+(0 if should_release else Fishing.FISH[preview].price) and preview in state.fishing.discovered(), "sale and discovery")
	check(seen.size() == 20 and Fishing.RIG_NAMES.size() == 8, "all fish accessible")
	var before := farm.snapshot()
	check(not farm.fishing.attempt(farm,true,1,"creek","surf").ok and not farm.fishing.attempt(farm,true,1,"mine").ok, "wrong rig or location")
	check(farm.snapshot() == before, "illegal cast has no cost")
	for site in ["creek","reservoir","coast"]:
		check(farm.fishing.attempt(farm,true,1,site).caught, "cast %s" % site)
	check(not farm.fishing.attempt(farm,true,1,"pond").ok, "moving cannot reset daily attempts")

func test_deployments() -> void:
	var s := Farm.new()
	var prior := s.snapshot()
	check(not s.fishing.deploy(s,"pond","net").ok and not s.fishing.deploy(s,"creek","rod").ok and s.snapshot() == prior, "invalid equipment or location")
	s.vitals.stamina = 3
	check(not s.fishing.deploy(s,"coast","pot").ok and s.vitals.stamina == 3, "insufficient stamina")
	s.vitals.refill()
	check(s.fishing.deploy(s,"coast","net").ok and s.fishing.deploy(s,"creek","pot").ok and s.vitals.stamina == 91, "one net and one pot")
	s.tick(179.0)
	var pending := s.snapshot()
	check(s.fishing.status(s,"net").remaining == 1 and not s.fishing.haul(s,"coast","net").ok, "early return")
	check(not s.fishing.deploy(s,"reservoir","net").ok and s.snapshot() == pending, "already in use")
	var path := "user://water_gear_%d.json" % OS.get_process_id()
	check(Save.save_game(s, Vector2(320,240), path).is_empty(),"gear save")
	var replay := Farm.new()
	check(Save.load_game(replay,path).ok and replay.snapshot() == pending,"gear load")
	DirAccess.remove_absolute(path)
	s.tick(1.0)
	check(s.fishing.status(s,"net").ready and not s.fishing.haul(s,"reservoir","net").ok, "wrong landing")
	var net := s.fishing.haul(s,"coast","net")
	check(net.ok and s.fishing.discovered().size() > 0 and s.fishing.remaining(1) == 3 and s.career.xp("water") == 1, "passive fishing before first cast")
	check(not s.fishing.haul(s,"coast","net").ok and not s.fishing.deploy(s,"coast","net").ok, "claimed once per day")
	s.tick(180.0)
	var pot := s.fishing.haul(s,"creek","pot")
	check(pot.ok and s.career.xp("water") == 2 and s.vitals.stamina == 91, "pot ready after six hours")
	check(s.restore(s.snapshot()), "passive-only discoveries survive reload")
	for i in 29: replay.sleep_until_morning()
	check(replay.fishing.haul(replay,"coast","net").items == net.items and replay.fishing.haul(replay,"creek","pot").items == pot.items, "same catch next season")
	check(replay.fishing.deploy(replay,"reservoir","net").ok and replay.restore(replay.snapshot()), "re-deployment after overnight collection")

func test_midnight() -> void:
	var s := Farm.new()
	s.minute_of_day = 1320
	check(s.fishing.attempt(s,false,-1).ok and s.fishing.snapshot().has("missed_only"),"missed first cast")
	s.fishing.deploy(s,"reservoir","net")
	s.fishing.deploy(s,"coast","pot")
	s.tick(120)
	check(s.day == 1 and s.minute_of_day == 0 and s.fishing.status(s,"net").remaining == 60, "same day at midnight")
	s.tick(60)
	check(s.fishing.haul(s,"reservoir","net").ok and not s.fishing.snapshot().has("missed_only") and s.restore(s.snapshot()), "first discovery after miss")
	s.tick(60)
	check(s.day == 2 and s.fishing.status(s,"net").can_place and s.fishing.haul(s,"coast","pot").ok, "forced sleep counts elapsed night")
	s.day = s.MAX_DAY
	s.minute_of_day = 119
	check(not s.fishing.deploy(s,"creek","net").ok, "cannot deploy past lifetime")

func test_capacity() -> void:
	var s := Farm.new()
	s.fishing.deploy(s,"coast","net")
	s.tick(180)
	var reference := Farm.new()
	check(reference.restore(s.snapshot()), "pending catch copied")
	var expected := reference.fishing.haul(reference,"coast","net")
	var id: String = expected.items.keys().back()
	s.add_item(id,s.MAX_ITEM_COUNT)
	var before := s.snapshot()
	check(not s.fishing.haul(s,"coast","net").ok and s.snapshot() == before, "capacity failure does not pay out partial catch or consume equipment")
	s.remove_item(id,s.MAX_ITEM_COUNT)
	check(s.fishing.haul(s,"coast","net") == expected and s.snapshot() == reference.snapshot(), "retry gives identical catch and XP")

func test_validation() -> void:
	var s := Farm.new()
	s.fishing.deploy(s,"creek","net")
	var original := s.fishing.snapshot()
	var detached := s.fishing.snapshot()
	detached.gear.net.day = 11
	check(s.fishing.snapshot() == original, "gear snapshot is detached")
	for bad in [{"site":"pond"},{"site":false},{"day":2},{"minute":361},{"minute":200},{"hauls":1},{"hauls":0.5},{"site":""},{"untrusted":true}]:
		var data := original.duplicate(true)
		data.gear.net.merge(bad,true)
		check(not s.fishing.restore(data,1,360) and s.fishing.snapshot() == original,"unsafe gear rejected atomically")
	for bad in [null,{},[],{"basket":original.gear.net},{"net":null}]:
		var data := original.duplicate(true)
		data.gear = bad
		check(not s.fishing.restore(data,1,360) and s.fishing.snapshot() == original, "unknown equipment rejected")
	var old := {"day":1,"attempts":1,"discovered":["fish_minnow"]}
	check(s.fishing.restore(old,1) and s.fishing.snapshot() == old and s.fishing.status(s,"net").can_place, "pre-gear save preserved")
