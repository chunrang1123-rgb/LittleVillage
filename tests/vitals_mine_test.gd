extends SceneTree

const Vitals = preload("res://scripts/player_vitals.gd")
const State = preload("res://scripts/game_state.gd")
const Mine = preload("res://scripts/expedition.gd")
var failures: Array[String] = []

func _initialize() -> void:
	test_pools()
	test_mine()
	if failures.is_empty():
		print("PASS: independent vitals, strict restore, stamina-paid ore, persistent damage, avoidable traps, mana-paid combat skill and healing.")
	else:
		for why in failures:
			printerr("FAIL: ",why)
	quit(0 if failures.is_empty() else 1)

func check(ok: bool, why: String) -> void:
	if not ok:
		failures.append(why)

func test_pools() -> void:
	var v := Vitals.new()
	check(v.snapshot() == {"stamina":100,"health":30,"mana":40},"full starting pools")
	check(v.spend(6,8) and v.stamina == 94 and v.health == 30 and v.mana == 32,"work/magic spending is separate from health")
	var before := v.snapshot()
	check(not v.spend(95,1) and not v.spend(0,33) and not v.spend(-1,0) and v.snapshot() == before,"atomic failed spends")
	check(v.damage(4) == 4 and v.health == 26 and v.stamina == 94 and v.mana == 32,"health-only damage")
	check(v.damage(-1) == 0 and v.damage(99) == 26 and v.health == 0,"bounded damage")
	v.recover(999,3,999)
	check(v.snapshot() == {"stamina":100,"health":3,"mana":40},"bounded recovery")
	before = v.snapshot()
	for invalid in [null,[],{},{"stamina":101,"health":3,"mana":40},{"stamina":99,"health":-1,"mana":40},{"stamina":true,"health":3,"mana":40},{"stamina":99.5,"health":3,"mana":40},{"stamina":99,"health":3,"mana":INF},{"stamina":99,"health":3,"mana":40,"other":0}]:
		check(not v.restore(invalid) and before == v.snapshot(),"invalid restore atomic")
	check(v.restore({"stamina":12.0,"health":4.0,"mana":7.0}) and v.snapshot() == {"stamina":12,"health":4,"mana":7},"JSON numeric restore")
	v.refill()
	check(v.snapshot() == {"stamina":100,"health":30,"mana":40},"refill all")

func test_mine() -> void:
	var farm := State.new()
	var m = farm.mine
	farm.vitals.stamina = 5
	m.begin(farm)
	m.pos = Vector2i(4,1)
	var before: Dictionary = farm.snapshot()
	m.act(farm)
	check(before == farm.snapshot() and m.tile(m.pos) == "C","insufficient stamina cannot claim ore")
	farm.vitals.stamina = 100
	farm.add_item("copper", State.MAX_ITEM_COUNT)
	before = farm.snapshot()
	m.act(farm)
	check(before == farm.snapshot(),"full inventory does not spend stamina")
	farm.remove_item("copper",State.MAX_ITEM_COUNT)
	m.act(farm)
	check(farm.vitals.stamina == 94 and farm.item_count("copper") == 2 and m.tile(m.pos) == ".","ore transaction pays 6 once")
	m.act(farm)
	check(farm.vitals.stamina == 94 and farm.vitals.health == 30 and farm.vitals.mana == 40,"duplicate ore input free")
	m.pos = Mine.TRAPS[0] + Vector2i(-1,0)
	check(m.tile(m.pos + Vector2i.RIGHT) == "T","warning trap marker")
	m.move(Vector2i.RIGHT)
	check(farm.vitals.health == 26 and m.hp == 26 and farm.vitals.stamina == 94,"trap health only")
	m.end()
	m.begin(farm)
	check(m.hp == 26 and farm.vitals.stamina == 94,"reentry never refills")
	m.pos = Vector2i(12,6)
	m.act(farm)
	farm.vitals.mana = 7
	var turn: int = m.turn
	var enemy: int = m.enemy_hp
	m.battle(farm,"skill")
	check(m.turn == turn and m.enemy_hp == enemy and farm.vitals.mana == 7 and farm.vitals.health == 26,"unaffordable skill no turn/damage")
	farm.vitals.mana = 40
	m.battle(farm,"skill")
	check(m.turn == turn + 1 and m.enemy_hp == enemy - 11 and farm.vitals.mana == 32 and farm.vitals.health == 22,"skill mana cost and counter damage")
	farm.add_item("prism",State.MAX_ITEM_COUNT)
	before = farm.snapshot()
	m.battle(farm,"skill")
	check(m.fighting and before == farm.snapshot() and m.enemy_hp == enemy - 11,"blocked final blow no mana cost")
	farm.remove_item("prism",State.MAX_ITEM_COUNT)
	m.battle(farm,"skill")
	check(not m.fighting and farm.item_count("prism") == 1 and farm.vitals.mana == 24,"successful skill victory pays mana")
	# Traps stay dangerous when deliberately entered again; HP zero prevents entry.
	farm.vitals.health = 1
	m.pos = Mine.TRAPS[0] + Vector2i.LEFT
	m.move(Vector2i.RIGHT)
	check(m.exited and farm.vitals.health == 0,"fatal trap exits")
	m.begin(farm)
	check(m.exited and farm.vitals.health == 0,"zero health entry refused")
	farm.add_item("milk",1)
	farm.eat_food("milk")
	check(farm.vitals.health > 0,"food revives health for next expedition")
	m.begin(farm)
	check(not m.exited and m.hp == farm.vitals.health,"recovered player can return")
