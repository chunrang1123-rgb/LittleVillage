extends SceneTree

const State := preload("res://scripts/game_state.gd")
const Save := preload("res://scripts/save_store.gd")
var failures := 0

func _initialize() -> void:
	test_mixed_flock()
	test_refusals()
	test_batch_parity()
	if failures == 0:
		print("INDIVIDUAL CARE PASS: mixed timers, save/load, resource checks, all species and batch parity.")
	else:
		printerr("INDIVIDUAL CARE FAIL: ",failures)
	quit(1 if failures else 0)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",description)

func unchanged(s: State, target: int, index: int, expected: String) -> void:
	var before := s.snapshot()
	var message := s.housing_care(target,index)
	check(message.contains(expected) and s.snapshot() == before,"refusal %d/%d expected %s, got %s" % [target,index,expected,message])

func test_mixed_flock() -> void:
	var s := State.new()
	s.coins = 1000
	s.housing_buy(12)
	s.housing_buy(12)
	s.add_item("feed",2)
	check(s.housing_care(12,2).contains("달걀"),"feed identifies product")
	s.tick(State.production_real_seconds(2.0))
	s.housing_care(12,0)
	s.tick(State.production_real_seconds(2.0))
	var flock := s.animal_members(12)
	check(flock[0].state == State.CowState.PROCESSING and flock[0].timer == 2.0 and flock[1].state == State.CowState.HUNGRY and flock[2].state == State.CowState.READY,"independent states including original animal")
	check(s.item_count("feed") == 0 and s.vitals.stamina == 96,"only selected birds fed")
	unchanged(s,12,0,"달걀 생산 중")
	var path := "user://individual_care_test_save.json"
	check(Save.save_game(s,Vector2(100,100),path).is_empty(),"mixed flock saved")
	var loaded := State.new()
	var result := Save.load_game(loaded,path)
	check(result.ok and loaded.snapshot() == s.snapshot(),"mixed states and order restored")
	for suffix in ["",".bak",".tmp",".rollback"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	loaded.tick(State.production_real_seconds(2.0))
	check(loaded.housing_care(12,2).contains("달걀 2개"),"collect only one of two ready birds")
	check(loaded.animal_state(12) == State.CowState.READY and loaded.animal_members(12)[2].state == State.CowState.HUNGRY,"other ready bird untouched")
	check(loaded.item_count("egg") == 2 and loaded.item_count("manure") == 1 and loaded.progress.xp("ranch") == 1 and loaded.vitals.stamina == 93,"one harvest charged and rewarded")
	unchanged(loaded,12,2,"사료")
	loaded.housing_collect(12)
	check(loaded.item_count("egg") == 4 and loaded.item_count("manure") == 2 and loaded.progress.xp("ranch") == 2,"batch collects remainder")

func test_refusals() -> void:
	var s := State.new()
	s.coins = 2000
	s.add_item("wood",6)
	s.housing_build("pig")
	s.housing_buy(18)
	s.housing_buy(18)
	s.add_item("feed",1)
	unchanged(s,-1,0,"가축")
	unchanged(s,13,0,"가축")
	unchanged(s,18,-1,"가축")
	unchanged(s,18,2,"가축")
	unchanged(s,18,1,"사료 2개")
	s.add_item("feed",1)
	s.vitals.stamina = 1
	unchanged(s,18,1,"기력 2")
	s.vitals.stamina = 2
	s.housing_care(18,1)
	check(s.vitals.stamina == 0 and s.item_count("feed") == 0 and s.animal_state(18) == State.CowState.HUNGRY,"exact resources sufficient for one pig")
	s.tick(State.production_real_seconds(14.0))
	s.vitals.stamina = 2
	unchanged(s,18,1,"기력 3")
	s.vitals.stamina = 3
	for i in range(State.MAX_ITEM_TYPES):
		if not s.add_item("filler_%d" % i,1):
			break
	unchanged(s,18,1,"보관함")
	s.remove_item("filler_0",1)
	unchanged(s,18,1,"보관함") # One open slot cannot fit both outputs.
	s.remove_item("filler_1",1)
	s.add_item("truffle",State.MAX_ITEM_COUNT)
	unchanged(s,18,1,"보관함")
	s.remove_item("truffle",1)
	s.add_item("manure",State.MAX_ITEM_COUNT-1)
	unchanged(s,18,1,"보관함")
	s.remove_item("manure",1)
	check(s.housing_care(18,1).contains("송로버섯 1개 · 분뇨 2개"),"pig output and manure")
	check(s.item_count("truffle") == State.MAX_ITEM_COUNT and s.item_count("manure") == State.MAX_ITEM_COUNT and s.vitals.stamina == 0,"exact available space and stamina")

func test_batch_parity() -> void:
	# Two of the same species, including the legacy cow and a purchased cow.
	# Keep mastery and guardian growth away from level changes between actions.
	for target in State.Housing.NAMES:
		var s := State.new()
		s.coins = 5000
		s.add_item("wood",10)
		s.perform_action(11)
		var group := State.Housing.group_for(target)
		if not s.housing_built(group):
			s.housing_build(group)
		if not s.animal_owned(target):
			s.housing_buy(target)
		s.housing_buy(target)
		s.progress.record("ranch",120)
		s.guardians.choose("jujak",s.day)
		for i in range(3):
			s.guardians.care(s.day)
			s.sleep_until_morning()
		s.add_item("feed",4)
		var batch := State.new()
		check(batch.restore(s.snapshot()) and s.animal_count(target) == 2,"pair ready for test %d" % target)
		batch.housing_feed(target)
		s.housing_care(target,1)
		s.housing_care(target,0)
		check(s.snapshot() == batch.snapshot() and s.vitals.stamina == 98,"feed parity and guardian discount %d" % target)
		if target == 7:
			check(is_equal_approx(s.cow_timer,State.COW_SECONDS*0.70),"cow mastery speed")
		s.tick(State.production_real_seconds(14.0))
		batch.tick(State.production_real_seconds(14.0))
		batch.housing_collect(target)
		var message := s.housing_care(target,1)
		check(message.contains(State.HOUSING_PRODUCTS[target]) and s.animal_state(target) == State.CowState.READY,"first harvest identifies product and leaves original ready %d" % target)
		s.housing_care(target,0)
		check(s.snapshot() == batch.snapshot() and s.vitals.stamina == 94,"collection parity %d" % target)
		check(s.guardians.xp("jujak") == 7 and s.progress.xp("ranch") == 122,"one daily guardian award and two ranch XP %d" % target)
		if target == 7:
			check(s.item_count("milk") == 8 and s.item_count("manure") == 2,"cow base, upgrade, mastery and guardian bonuses")
