extends SceneTree

const State = preload("res://scripts/game_state.gd")
const Mine = preload("res://scripts/expedition.gd")
const DIRECTIONS := [Vector2i.LEFT, Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN]
var failures := 0

func _initialize() -> void:
	test_routes_and_mining()
	test_battle()
	test_limits_and_saves()
	if failures == 0:
		print("EXPEDITION TEST PASS: 3 walkable floors and return paths, peaceful ore collection, daily renewal, guarded victories, healing, flee, defeat, inventory caps, pick and strict claim validation.")
	quit(0 if failures == 0 else 1)

func check(condition: bool, description: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", description)

# Traverse the real collision and movement APIs rather than teleporting.
func walk(mine, goal: Vector2i) -> void:
	var queue: Array[Vector2i] = [mine.pos]
	var previous := {mine.pos: mine.pos}
	var cursor := 0
	while cursor < queue.size() and not previous.has(goal):
		var current := queue[cursor]
		cursor += 1
		for step in DIRECTIONS:
			var next: Vector2i = current + step
			if not previous.has(next) and mine.tile(next) != "#" and (mine.tile(next) != "T" or next == goal):
				previous[next] = current
				queue.append(next)
	if not previous.has(goal):
		check(false, "unreachable " + str(goal))
		return
	var path: Array[Vector2i] = []
	var at := goal
	while at != mine.pos:
		path.push_front(at)
		at = previous[at]
	for target in path:
		mine.move(target - mine.pos)
		check(mine.pos == target, "walk step " + str(target))

func find_tile(mine, symbol: String) -> Vector2i:
	for y in range(Mine.HEIGHT):
		for x in range(Mine.WIDTH):
			var p := Vector2i(x, y)
			if mine.tile(p) == symbol:
				return p
	check(false, "missing tile " + symbol)
	return Vector2i(1, 1)

func enter(farm, level: int) -> void:
	var m = farm.mine
	m.begin(farm)
	for i in range(level):
		walk(m, find_tile(m, "D"))
		m.act(farm)
	check(m.floor_index == level and m.tile(m.pos) == "S", "arrived at start")

func test_routes_and_mining() -> void:
	var farm := State.new()
	var m = farm.mine
	enter(farm, 0)
	for direction in [Vector2i.UP, Vector2i.LEFT, Vector2i(1,1), Vector2i(2,0), Vector2i.ZERO]:
		m.move(direction)
		check(m.pos == Vector2i(1,1), "wall, diagonal and teleport rejection")
	# Pack enough trail food for the expanded mining route.
	farm.add_item("rice_ball",12)
	var nodes := 0
	for level in range(3):
		check(m.floor_index == level, "floor transition")
		check(Mine.MAPS[level].size() == Mine.HEIGHT, "fixed floor height")
		for y in range(Mine.HEIGHT):
			check(Mine.MAPS[level][y].length() == Mine.WIDTH, "fixed floor width")
			for x in range(Mine.WIDTH):
				var p := Vector2i(x, y)
				var symbol: String = m.tile(p)
				if symbol in ["#","T"]:
					continue
				walk(m, p)
				check(not m.fighting and not m.exited, "walking never triggers a fight or exit")
				if not Mine.ORE.has(symbol):
					continue
				var id: String = Mine.ORE[symbol]
				var before := farm.item_count(id)
				if farm.vitals.stamina < Mine.MINING_STAMINA:
					farm.eat_food("rice_ball")
				var stamina_before := farm.vitals.stamina
				m.act(farm)
				nodes += 1
				m.act(farm)
				check(m.tile(p) == "." and farm.item_count(id) == before + 2 and farm.vitals.stamina == stamina_before - 6, "claim twice yields exactly two ore and spends stamina once")
		if level < 2:
			walk(m, find_tile(m, "D"))
			m.act(farm)
	check(farm.item_count("copper") > 0 and farm.item_count("iron") > 0 and farm.item_count("quartz") > 0 and farm.item_count("prism") == 0, "all basic commodities without combat")
	for i in range(3):
		walk(m, find_tile(m, "S"))
		m.act(farm)
	check(m.exited and m.snapshot().exhausted.size() == nodes, "return to farm through all levels")
	m.begin(farm)
	check(m.tile(Vector2i(4,1)) == ".", "re-entry never respawns ore on the same day")
	farm.sleep_until_morning()
	m.begin(farm)
	check(m.tile(Vector2i(4,1)) == "C" and m.snapshot().exhausted.is_empty(), "fresh day resets depletion")

func test_battle() -> void:
	var farm := State.new()
	var m = farm.mine
	farm.remove_item("rice_ball", farm.item_count("rice_ball"))
	for level in range(3):
		# Prepare a healthy test participant between separate battle scenarios,
		# not via a free heal on mine entry.
		farm.vitals.recover(0,30,0)
		enter(farm, level)
		var guardian := find_tile(m, "G")
		walk(m, guardian)
		m.act(farm)
		m.move(Vector2i.LEFT)
		m.act(farm)
		m.battle(farm, "unknown")
		m.battle(farm, "heal")
		check(m.pos == guardian and m.turn == 1 and m.hp == Mine.MAX_HP and m.enemy_hp == m.enemy_max(), "only a valid battle action advances time")
		m.battle(farm, "attack")
		m.battle(farm, "heal")
		check(m.turn == 2 and m.intent().contains("강타"), "no food, no lost turn")
		m.battle(farm, "guard")
		check(m.empowered, "counterattack prepared")
		m.battle(farm, "flee")
		check(not m.fighting and not m.empowered and m.tile(guardian) == "G" and farm.item_count("prism") == level, "retreat grants no drops")
		var wounded: int = farm.vitals.health
		enter(farm, level)
		check(m.hp == wounded, "wounds persist after leaving and reentering")
		farm.vitals.recover(0,30,0)
		walk(m, guardian)
		m.act(farm)
		for i in range(12):
			if not m.fighting:
				break
			m.battle(farm, "guard" if m.intent().contains("강타") else "attack")
		check(not m.fighting and m.hp > 0 and m.tile(guardian) == ".", "victory with smart guard and no healing items")
		m.battle(farm, "attack")
		m.act(farm)
		check(farm.item_count("prism") == level + 1, "one guardian drop only")
		enter(farm, level)
		check(m.tile(guardian) == ".", "no guardian farm after re-entering")
	farm.sleep_until_morning()
	enter(farm, 2)
	walk(m, find_tile(m, "G"))
	m.act(farm)
	m.battle(farm, "attack")
	m.battle(farm, "attack")
	farm.add_item("milk", 1)
	farm.add_item("carrot", 1)
	m.battle(farm, "heal")
	check(m.hp == 22 and farm.item_count("milk") == 0 and farm.item_count("carrot") == 1, "milk heals 16 before counterattack")
	m.battle(farm, "heal")
	check(m.hp == 24 and farm.item_count("carrot") == 0, "carrot heals to maximum before counterattack")
	for i in range(10):
		m.battle(farm, "attack")
	check(m.exited and not m.fighting and m.hp == 0 and farm.item_count("prism") == 3 and m.tile(m.pos) == "G", "defeat preserves inventory but adds nothing")

func test_limits_and_saves() -> void:
	var farm := State.new()
	var m = farm.mine
	enter(farm, 0)
	walk(m, find_tile(m, "C"))
	farm.add_item("copper", State.MAX_ITEM_COUNT-1)
	var before := farm.snapshot()
	m.act(farm)
	check(before == farm.snapshot() and m.tile(m.pos) == "C", "ore stack cap retains vein")
	farm.remove_item("copper", State.MAX_ITEM_COUNT-1)
	farm.add_item("prism_pick",1)
	m.act(farm)
	check(farm.item_count("copper") == 3, "pick yields one more ore")
	walk(m, find_tile(m,"G"))
	m.act(farm)
	m.battle(farm, "attack")
	m.battle(farm, "guard")
	farm.add_item("prism", State.MAX_ITEM_COUNT)
	m.battle(farm, "attack")
	check(m.fighting and m.turn == 3 and m.empowered and m.tile(m.pos) == "G", "full prism stack keeps victory available")
	farm.remove_item("prism",1)
	m.battle(farm, "attack")
	check(not m.fighting and farm.item_count("prism") == State.MAX_ITEM_COUNT, "retry final hit")
	var snap: Dictionary = m.snapshot()
	var clone := Mine.new()
	check(clone.restore(JSON.parse_string(JSON.stringify(snap))) and clone.exited and clone.snapshot() == snap, "JSON preserves ore and guardian claims")
	clone.begin(farm)
	check(clone.tile(Vector2i(4,1)) == "." and clone.tile(Vector2i(12,6)) == ".", "reload cannot duplicate drops")
	for invalid in [{}, {"day":true,"exhausted":[]}, {"day":0,"exhausted":[19]}, {"day":1,"exhausted":[19,19]}, {"day":1,"exhausted":[0]}, {"day":1,"exhausted":[16]}, {"day":1,"exhausted":[19.1]}, {"day":1,"exhausted":[false]}, {"day":1,"exhausted":[405]}, {"day":1,"exhausted":[-1]}, {"day":1,"exhausted":{}}, {"day":1,"exhausted":[],"extra":1}]:
		check(not clone.restore(invalid) and clone.snapshot() == snap and not clone.exited, "invalid depletion rejected without mutation")
