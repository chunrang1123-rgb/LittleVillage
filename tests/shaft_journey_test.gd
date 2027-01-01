extends SceneTree
## Follow real move/act transitions. Field time advances in encounter tests,
## not during route search or the peaceful harvesting and sale audit.
const Farm = preload("res://scripts/game_state.gd")
const Shaft = preload("res://scripts/expedition.gd")
const Region = preload("res://scripts/region_map.gd")
const PRICES := {"copper":180, "iron":240, "quartz":320, "silver":390, "gold_ore":490, "jade":600, "obsidian":740}
const PATH_ORE := ["C","I","Q","B","H","J","X","X","X"]

var checks := 0
var failures := 0
var deposits: Array[Vector2i] = []

func check(ok: bool, note: String) -> bool:
	checks += 1
	if not ok:
		if failures < 12: printerr("FAIL ", note)
		failures += 1
	return ok

func walk(m: Shaft, goal: Variant) -> bool:
	var queue: Array[Vector2i] = [m.pos]
	var prev := {m.pos:m.pos}
	var index := 0
	while index < queue.size():
		var p := queue[index]
		index += 1
		var found: bool = (m.tile(p) == goal) if goal is String else (p == goal)
		if found:
			var route: Array[Vector2i] = []
			while p != m.pos:
				route.push_front(p)
				p = prev[p]
			for step in route:
				m.move(step - m.pos)
				if not check(m.pos == step and not m.fighting and not m.exited, "walk "+str(step)): return false
			return true
		for step in Shaft.STEPS:
			var pt: Vector2i = p + step
			if not prev.has(pt) and not m.tile(pt) in ["#", "T"]:
				prev[pt] = p
				queue.append(pt)
	return check(false, "no route on floor %d to %s" % [m.floor_index+1, str(goal)])

func reload_farm(f: Farm) -> Farm:
	var copy := Farm.new()
	check(copy.restore(JSON.parse_string(JSON.stringify(f.snapshot()))), "save with journal and mine")
	check(copy.mine.snapshot() == f.mine.snapshot() and copy.mine.exited, "claims survive but session closes")
	return copy

func fight(source: Farm, level: int) -> void:
	# Independent branch for every encounter. The mining trip can continue
	# without resetting the main farmer's health, mana, experience or loot.
	var f := reload_farm(source)
	var m := f.mine
	m.begin(f)
	if not check(m.lift(level), "fight on a discovered floor"): return
	var foe: Dictionary = m.mobs[0]
	var start := m.hp
	var strength := 30 + (level - 3) * 6
	check(foe.hp == strength and foe.max == strength, "monster health")
	if not walk(m, foe.pos): return
	m.advance_field(0.01)
	check(foe.charge > 0 and foe.aim == m.pos and m.hp == start, "warning")
	for offset in Shaft.STEPS:
		if m.tile(m.pos + offset) not in ["#","T"]:
			m.move(offset)
			break
	m.advance_field(1.0)
	check(m.hp == start and foe.charge == 0, "leave warned square")
	if not walk(m, foe.pos): return
	m.advance_field(1.1)
	m.advance_field(1.0)
	check(m.hp == start - (3 + level), "increasing damage")
	var loot: String = Shaft.ORE[Shaft.DROPS[level]]
	var before := f.item_count(loot)
	var hits := 0
	for i in 12:
		var hit := m.strike(f, false)
		if not check(not hit.is_empty(), "basic attack"): return
		hits += 1
		if hit.killed: break
		check(m.strike(f, false).is_empty(), "weapon cooldown")
		m.advance_field(m.strike_delay + 0.01)
	check(foe.hp == 0 and not m.exited and f.item_count(loot) == before + 1, "one drop")
	check(f.item_count("prism") == 0 and not m.core_available(f), "no guardian prize")
	print("B",level+1," hp=",strength," damage=",level+3," hits=",hits)
	var reloaded := reload_farm(f)
	m = reloaded.mine
	m.begin(reloaded)
	check(m.lift(level) and m.mobs[0].hp == 0 and m.mobs[1].hp > 0, "only defeated patrol exhausted")
	m.end()
	reloaded.sleep_until_morning()
	m.begin(reloaded)
	check(m.lift(level) and m.mobs[0].hp == strength, "patrol returns next morning")

func sell(f: Farm) -> void:
	var town := Region.new()
	root.add_child(town)
	var initial := f.coins
	var proceeds := 0
	var lots := {}
	for ore in PRICES:
		var count := f.item_count(ore)
		check(count > 0 and f.sale_prices().get(ore) == PRICES[ore], "inventory and price "+ore)
		lots[ore] = count
		proceeds += count * PRICES[ore]
	f.sell_goods(lots)
	check(f.coins == initial, "no remote sale")
	check(town.open_region(f,"village"), "visit village")
	town.avatar = town.SHOPS[0][1]
	var key := InputEventKey.new()
	key.keycode = KEY_E
	key.pressed = true
	root.push_input(key, true)
	key.pressed = false
	root.push_input(key, true)
	check(town.serves(f,["seeds"]), "arrived at mart")
	town.trade.selling = true
	for ore in lots: check(ore in town.trade.stock(town), "on shelf "+ore)
	f.sell_goods(lots, town)
	check(f.coins == initial + proceeds, "all ores paid")
	for ore in lots: check(f.item_count(ore) == 0, "cleared "+ore)
	f.sell_goods(lots, town)
	check(f.coins == initial + proceeds, "cannot duplicate sale")
	print("Sale ",lots," = ",proceeds)
	town.close_region()
	town.queue_free()

func explore() -> void:
	var f := Farm.new()
	f.start_farm()
	f.guardians.choose("cheongryong",1)
	f.companion.adopt("dog")
	f.tick(180)
	var m := f.mine
	m.begin(f)
	for i in 9:
		if not check(m.floor_index == i and m.tile(m.pos) == "S" and m.deepest == i, "arrival"): return
		check(not m.lift(i+1) and not m.lift(-1) and not m.lift(i), "locked lift")
		if i < 3:
			if not walk(m,"G"): return
			check(not m.fighting, "guardian remains optional")
			m.act(f)
			check(m.fighting and m.enemy_name() == Shaft.LEGENDS[i], "guardian only on consent")
			m.battle(f,"flee")
			check(not m.fighting and m.tile(m.pos) == "G", "withdraw without claiming")
		else:
			check(not "".join(Shaft.MAPS[i]).contains("G"), "no ordinary legend")
			fight(f,i)
		var sym: String = PATH_ORE[i]
		if not walk(m,sym): return
		deposits.append(m.pos)
		check(not m.lift(0), "must return to stair")
		var ore: String = Shaft.ORE[sym]
		var before := f.item_count(ore)
		var start: int = f.vitals.stamina
		var fee := m.mining_cost(f)
		m.act(f)
		check(m.tile(m.pos) == "." and f.item_count(ore) == before + maxi(i, 2), "yield by depth")
		check(f.vitals.stamina == start-fee, "mining cost")
		var after := f.snapshot()
		m.act(f)
		check(after == f.snapshot(), "cannot repeat spent vein")
		if i < 8:
			if not walk(m,"D"): return
			m.act(f)
	check(f.item_count("prism") == 0 and f.vitals.health == 30, "noncombat route")
	for level in range(8,0,-1):
		if not walk(m,"S"): return
		m.act(f)
		check(m.tile(m.pos) == "D" and m.floor_index == level-1 and m.deepest == 8, "ascend without forgetting")
	m.end()
	check(not m.lift(8), "lift unavailable outside")
	f = reload_farm(f)
	m = f.mine
	m.begin(f)
	for i in 9:
		if i: check(m.lift(i), "unlocked lift")
		check(m.tile(deposits[i]) == ".", "saved ore")
	m.end()
	sell(f)
	f.sleep_until_morning()
	m.begin(f)
	for i in 9:
		if i: check(m.lift(i), "lift after sleep")
		check(m.tile(deposits[i]) == PATH_ORE[i], "vein renewed")

func claims() -> void:
	var m := Shaft.new()
	var expected := {}
	for i in 9:
		for y in 17:
			for x in 31:
				var cell: String = Shaft.MAPS[i][y][x]
				if cell != "G" and not Shaft.ORE.has(cell): continue
				var id := 4096 + (i-3)*527 + y*31 + x
				if i < 3:
					id = (135*i + y*15 + x) if x < 15 and y < 9 else (512 + 527*i + y*31 + x)
				expected[id] = true
		for j in [3,3,3,4,4,5,5,6,6][i]:
			expected[3000+i*3+j if i < 3 else 8192+(i-3)*8+j] = true
	for code in 8241:
		check(m._claimable(code) == expected.has(code), "claim "+str(code))
	check(m.restore({"day":1,"exhausted":expected.keys(),"journal":[8,0]}), "all legal claims")
	var valid := m.snapshot()
	for wrong in [-1,2.5,0,404,405,511,547,3009,4095,4096,8191,8196,8239,8240,"1",null,NAN,INF]:
		check(not m.restore({"day":1,"exhausted":[wrong],"journal":[8,0]}) and valid==m.snapshot(),"invalid claims atomic")
	for wrong in [[8,512],[9,0],[0,-1],[3.5,0],[],null]:
		check(not m.restore({"day":1,"exhausted":[],"journal":wrong}) and valid==m.snapshot(), "invalid journal atomic")
	for bad in [[8192,8192],[8192],[4096+2*31+16]]:
		check(not m.restore({"day":1,"exhausted":bad,"journal":[2,0]}) and valid==m.snapshot(),"claim below lift limit")
	check(not m.restore({"day":1,"exhausted":[8192,8192],"journal":[8,0]}), "duplicate mob")

func _initialize() -> void: run.call_deferred()

func run() -> void:
	claims()
	explore()
	await process_frame
	Region.Art.clear_cache()
	print("SHAFT JOURNEY ",checks," checks, ",failures," failures")
	quit(int(failures > 0))
