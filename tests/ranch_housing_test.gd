extends SceneTree

const State := preload("res://scripts/game_state.gd")
const Save := preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	test_construction()
	test_multiple_animals()
	test_group_capacity()
	test_saving_and_migration()
	if failures == 0:
		print("RANCH HOUSING PASS: starter buildings, explicit construction, shared capacity, expansion, multiple independent animals, atomic batch feeding and collection, legacy migration, save validation.")
		quit()
	else:
		printerr("RANCH HOUSING FAIL: ", failures)
		quit(1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",description)

func test_construction() -> void:
	var s := State.new()
	check(s.housing_built("coop") and s.housing_built("cow"),"starter buildings")
	check(s.housing_count("coop") == 1 and s.housing_capacity("coop") == 4 and s.housing_count("cow") == 1 and s.housing_capacity("cow") == 3,"starter capacities")
	check(not s.housing_built("grazing") and s.housing_capacity("grazing") == 0 and s.animal_count(13) == 0,"unbuilt grazing house")
	var before := s.snapshot()
	s.housing_build("grazing")
	s.housing_buy(13)
	s.housing_upgrade("grazing")
	s.housing_build("unknown")
	s.housing_buy(-1)
	s.housing_feed(-1)
	s.housing_collect(-1)
	check(s.snapshot() == before,"invalid or insufficient actions do not mutate")
	s.add_item("wood",14)
	s.vitals.stamina = 0
	before = s.snapshot()
	s.housing_build("grazing")
	check(s.snapshot() == before,"construction requires stamina")
	s.vitals.refill()
	s.housing_build("grazing")
	check(s.housing_count("grazing") == 0 and s.housing_level("grazing") == 1 and s.item_count("wood") == 8 and s.vitals.stamina == 92,"construction alone does not grant animals")
	s.housing_upgrade("grazing")
	check(s.housing_level("grazing") == 2 and s.housing_capacity("grazing") == 8 and s.item_count("wood") == 0 and s.housing_count("grazing") == 0,"capacity expansion")
	s.add_item("wood",20)
	before = s.snapshot()
	s.housing_upgrade("grazing")
	s.housing_build("grazing")
	check(s.snapshot() == before,"repeat structure actions atomic")
	s.coins = 10000
	s.housing_buy(13)
	s.housing_buy(13)
	s.housing_buy(14)
	s.housing_buy(17)
	check(s.housing_count("grazing") == 4 and s.animal_count(13) == 2 and s.animal_count(14) == 1 and s.animal_count(17) == 1,"multiple species per structure")
	check(s.coins == 10000-2*s.housing_price(13)-s.housing_price(14)-s.housing_price(17),"one purchase cost per head")

func test_multiple_animals() -> void:
	var s := State.new()
	s.coins = 3000
	s.add_item("feed",1)
	s.housing_feed(12)
	s.tick(State.production_real_seconds(2.0))
	s.housing_buy(12)
	check(s.animal_count(12) == 2 and s.animal_members(12)[0].state == 1 and s.animal_members(12)[1].state == 0,"new animal starts hungry independently")
	var before := s.snapshot()
	s.housing_feed(12)
	check(s.snapshot() == before,"feed refuses insufficient stock without mutation")
	s.add_item("feed",1)
	s.housing_feed(12)
	check(s.animal_members(12)[0].timer == 2.0 and s.animal_members(12)[1].timer == 4.0,"feed only hungry animals and timer independently preserved")
	s.tick(State.production_real_seconds(2.0))
	check(s.animal_members(12)[0].state == 2 and s.animal_members(12)[1].state == 1,"first animal ready independently")
	s.housing_collect(12)
	check(s.item_count("egg") == 2 and s.item_count("manure") == 1 and s.animal_members(12)[0].state == 0 and s.animal_members(12)[1].state == 1,"collect only ready members")
	s.tick(State.production_real_seconds(2.0))
	s.housing_collect(12)
	check(s.item_count("egg") == 4 and s.item_count("manure") == 2 and s.progress.xp("ranch") == 2,"second animal produces own resources")
	before = s.snapshot()
	s.housing_collect(12)
	check(s.snapshot() == before,"collection cannot be repeated")
	s.add_item("feed",1)
	before = s.snapshot()
	s.housing_feed(12)
	check(s.snapshot() == before,"two-hungry feeding is all or nothing")
	s.add_item("feed",1)
	s.vitals.stamina = 3
	before = s.snapshot()
	s.housing_feed(12)
	check(s.snapshot() == before,"feeding blocked without enough stamina for both")
	s.vitals.refill()
	s.housing_feed(12)
	check(s.item_count("feed") == 0 and s.vitals.stamina == 96,"two independent animals fed at per-head prices")
	s.sleep_until_morning()
	s.add_item("egg",State.MAX_ITEM_COUNT-s.item_count("egg")-3)
	before = s.snapshot()
	s.housing_collect(12)
	check(s.snapshot() == before,"full inventory blocks entire ready group")
	s.remove_item("egg",1)
	s.housing_collect(12)
	check(s.item_count("egg") == State.MAX_ITEM_COUNT and s.item_count("manure") == 4 and s.vitals.stamina == 94,"batch collect charges per-head stamina")
	# Former global facility yields and sacred companion discounts still apply.
	s.add_item("wood",2)
	s.perform_action(11)
	s.guardians.choose("jujak",s.day)
	s.add_item("feed",2)
	s.vitals.refill()
	s.housing_feed(12)
	check(s.vitals.stamina == 98,"Jujak discount both animals")
	s.sleep_until_morning()
	s.remove_item("egg",10)
	var old_eggs := s.item_count("egg")
	s.housing_collect(12)
	check(s.item_count("egg") == old_eggs+6 and s.item_count("manure") == 6 and s.vitals.stamina == 96,"legacy facility bonus per head, unchanged manure")

func test_group_capacity() -> void:
	var s := State.new()
	s.coins = 10000
	for target in [12,15,32]:
		s.housing_buy(target)
	check(s.housing_count("coop") == 4 and s.animal_count(12) == 2,"coop capacity shared between birds")
	var before := s.snapshot()
	s.housing_buy(33)
	s.housing_buy(12)
	check(s.snapshot() == before,"capacity prevents mixed and duplicate additions")
	s.add_item("wood",4)
	before = s.snapshot()
	s.perform_action(33)
	check(s.snapshot() == before,"legacy path cannot overfill newly managed building")
	s.add_item("wood",2)
	s.housing_upgrade("coop")
	check(s.housing_capacity("coop") == 8 and s.housing_count("coop") == 4,"upgrade retains animals")
	s.housing_buy(33)
	s.housing_buy(15)
	check(s.housing_count("coop") == 6 and s.animal_count(15) == 2 and s.animal_count(33) == 1,"expanded coop admits birds")

func test_saving_and_migration() -> void:
	var s := State.new()
	s.add_item("wood",2)
	s.perform_action(13)
	s.add_item("feed",1)
	s.perform_action(13)
	s.tick(State.production_real_seconds(2.0))
	var old_save := s.snapshot()
	check(not old_save.has("ranch_housing"),"legacy schema exact snapshot")
	var restored := State.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(old_save))) and restored.snapshot() == old_save,"legacy state restores losslessly")
	check(restored.housing_built("grazing") and restored.animal_count(13) == 1 and restored.animal_members(13)[0].timer == 7.0,"legacy purchased species automatically housed")
	s.coins = 3000
	s.add_item("wood",12)
	s.housing_build("rabbit")
	s.housing_upgrade("coop")
	s.housing_buy(12)
	s.housing_buy(12)
	s.add_item("feed",3)
	s.housing_feed(12)
	s.tick(State.production_real_seconds(2.0))
	var new_save := s.snapshot()
	check(new_save.has("ranch_housing"),"optional extension persists")
	check(restored.restore(JSON.parse_string(JSON.stringify(new_save))) and restored.snapshot() == new_save,"extended state JSON roundtrip")
	check(restored.housing_built("rabbit") and restored.housing_count("rabbit") == 0 and restored.housing_capacity("coop") == 8 and restored.animal_members(12)[2].timer == 2.0,"empty buildings, levels and independent timers restored")
	var path := "user://ranch_housing_test_save.json"
	check(Save.save_game(s,Vector2(100,100),path).is_empty(),"full save written")
	var loaded := State.new()
	var result := Save.load_game(loaded,path)
	check(result.ok and loaded.snapshot() == new_save,"full validated save roundtrip")
	for suffix in ["",".bak",".tmp",".rollback"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	var bad := new_save.duplicate(true)
	bad.ranch_housing.levels["coop"] = 3
	reject(restored,bad,"invalid level")
	bad = new_save.duplicate(true)
	bad.ranch_housing.extras["17"] = [{"state":0,"timer":0.0}]
	reject(restored,bad,"extra animals require baseline ownership")
	bad = new_save.duplicate(true)
	bad.ranch_housing.extras["12"][0].timer = 5.0
	reject(restored,bad,"timer exceeds species duration")
	bad = new_save.duplicate(true)
	bad.ranch_housing.extras["12"] = []
	for i in range(8):
		bad.ranch_housing.extras["12"].append({"state":0,"timer":0.0})
	reject(restored,bad,"overfilled room")
	bad = new_save.duplicate(true)
	bad.ranch_housing.extras["12"][0].state = 2
	reject(restored,bad,"ready animal must have stopped timer")
	check(restored.restore(old_save) and restored.animal_count(12) == 1 and restored.housing_level("coop") == 1,"old save removes new rooms and extra animals from current state")

func reject(s, corrupt: Dictionary, label: String) -> void:
	var before: Dictionary = s.snapshot()
	check(not s.restore(corrupt) and s.snapshot() == before,label+" rejected atomically")
