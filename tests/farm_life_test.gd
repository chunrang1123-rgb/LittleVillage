extends SceneTree
const GameState = preload("res://scripts/game_state.gd")
var failures := 0
func _initialize() -> void:
	test_crop_days()
	test_clock_and_vitals()
	test_forage_and_migration()
	if failures == 0:
		print("FARM LIFE TEST PASS: 3/4/5-day growth, price/source, stamina/HP/mana, midnight and 04:00 forced sleep, seed claims, v6 migration and v7 corruption guards.")
	quit(0 if failures == 0 else 1)

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ", message)

func test_crop_days() -> void:
	for sample in [["potato",1,3,300],["corn",8,4,420],["ember_pumpkin",15,5,550]]:
		var s := GameState.new()
		s.day = sample[1]
		var id: String = sample[0]
		var spec: Dictionary = GameState.CROPS[id]
		check(spec.price == sample[3] and spec.grow_days == sample[2], "nominal duration/value "+id)
		s.buy_seeds(id,1)
		s.select_crop(id)
		s.use_tool("seed",0)
		if s.crop_states[0] == GameState.CropState.PLANTED:
			s.use_tool("water",0)
		for _day in range(sample[2]-1):
			s.sleep_until_morning()
			check(not s.harvest_ready(0), "no premature maturation "+id)
		# Rest on the final day until 03:59, one minute before forced sleep.
		s.tick(131.9)
		check(not s.harvest_ready(0), "still immature at 03:59 "+id)
		s.tick(0.1)
		check(s.harvest_ready(0) and s.day == sample[1]+sample[2] and s.minute_of_day == 360, "exact day count "+id)
		s.use_tool("sickle",0)
		check(s.item_count(id) == 1,"basic harvest "+id)
		var coins := s.coins
		s.sell_goods({id:1})
		check(s.coins == coins+sample[3], "price paid "+id)

func test_clock_and_vitals() -> void:
	var s := GameState.new()
	check(s.day == 1 and s.minute_of_day == 360 and s.vitals.stamina == 100 and s.vitals.health == 30 and s.vitals.mana == 40,"start")
	s.use_tool("seed",21)
	check(s.vitals.stamina == 100 and not s.tilled[4],"uncultivated field blocks seed")
	s.use_tool("hoe",21)
	s.use_tool("seed",21)
	s.use_tool("water",21)
	check(s.tilled[4] and s.vitals.stamina == 92,"hoe/seed/water consume 8")
	s.vitals.spend(90,10)
	s.vitals.damage(8)
	var before := s.snapshot()
	s.use_tool("hoe",22)
	check(s.snapshot() == before,"insufficient stamina atomic")
	s.eat_food("rice_ball")
	check(s.item_count("rice_ball") == 1 and s.vitals.stamina == 27 and s.vitals.health == 24 and s.vitals.mana == 33,"food restores and consumes")
	s.rest_at_home()
	check(s.minute_of_day == 420 and s.vitals.stamina == 47 and s.vitals.health == 26 and s.vitals.mana == 37,"home rest advances hour")
	s.rest_outside()
	check(s.minute_of_day == 480 and s.vitals.stamina == 57 and s.vitals.health == 26 and s.vitals.mana == 37,"outside rest")
	s.tick(96.0)
	check(s.day == 1 and s.minute_of_day == 0 and s.auto_sleep_serial == 0,"midnight belongs prior lifestyle day")
	s.tick(23.9)
	check(s.day == 1 and s.minute_of_day == 239,"03:59 still active")
	s.tick(0.1)
	check(s.day == 2 and s.minute_of_day == 360 and s.auto_sleep_serial == 1 and s.vitals.stamina == 100 and s.vitals.health == 30 and s.vitals.mana == 40,"04:00 auto sleep/refill")
	s.sleep_until_morning()
	s.sleep_until_morning()
	s.skill_harvest(21,true)
	check(s.vitals.stamina == 97 and s.vitals.mana == 35 and s.item_count("carrot") == 2 and s.tilled[4],"successful skill harvest")
	before = s.snapshot()
	s.skill_harvest(21,true)
	check(s.snapshot() == before,"stale skill no charge")

func test_forage_and_migration() -> void:
	var s := GameState.new()
	var before := s.snapshot()
	s.buy_seeds("moonroot",1)
	check(s.snapshot() == before,"wild seeds unavailable in shop")
	check(s.forage_available(0) and s.forage_available(1) and s.forage_available(2),"spring 1 forage")
	s.collect_seed(0)
	s.collect_seed(2)
	before = s.snapshot()
	s.collect_seed(0)
	check(s.snapshot() == before and s.vitals.stamina == 94 and s.item_count("springbell_seed") == 1 and s.item_count("moonroot_seed") == 1,"once daily forage")
	var clone := GameState.new()
	check(clone.restore(before) and clone.snapshot() == before and not clone.forage_available(0),"v7 claim/vitals preserved")
	clone.sleep_until_morning()
	check(clone.forage_available(0) and not clone.forage_available(2),"rare forage day schedule")
	s.use_tool("seed",0)
	s.use_tool("water",0)
	var old := s.snapshot()
	old.schema_version = 6
	old.industry.livestock.erase("32")
	old.industry.livestock.erase("33")
	old.erase("vitals")
	old.erase("tilled")
	old.erase("forage_claims")
	old.crop_timers[0] = 2.5
	check(clone.restore(old) and is_equal_approx(clone.crop_timers[0],216.0) and clone.tilled.count(true) == 12 and not clone.animal_owned(32) and not clone.animal_owned(33) and clone.vitals.stamina == 100 and clone.forage_available(0),"v6 progress proportional and new fields default")
	var current := clone.snapshot()
	for field in ["vitals","tilled","forage_claims"]:
		var bad := current.duplicate(true)
		bad.erase(field)
		check(not clone.restore(bad) and clone.snapshot() == current,"v7 missing "+field+" rejected")
	var bad := current.duplicate(true)
	bad.tilled[0] = false
	check(not clone.restore(bad) and clone.snapshot() == current,"occupied untilled field invalid")
