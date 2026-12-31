extends RefCounted
## One farm owns one expedition. Ore and guardian claims persist for the day.
## Only explicit actions advance combat. Walking over a guardian is safe.
const MAPS := [
	[
		"###############",
		"#S..C..#....I.#",
		"#.###..#.###..#",
		"#...#....#..C.#",
		"###...##...#..#",
		"#.C.#..#.#.##.#",
		"#.#.#I...#..G.#",
		"#...#..#...#.D#",
		"###############",
	],
	[
		"###############",
		"#S.#...I.#...D#",
		"#..#.#.#...##.#",
		"#C...#.###.I..#",
		"#.####...###..#",
		"#...I..#....#Q#",
		"#.#.##..###.#.#",
		"#G#....C....#.#",
		"###############",
	],
	[
		"###############",
		"#S....#..Q...G#",
		"###.#.#.##.#..#",
		"#Q..#...#..##.#",
		"#.#.#####.#...#",
		"#.#...I...#.#I#",
		"#.###..##.#.#.#",
		"#...Q..#C...#Q#",
		"###############",
	],
]
const Vitals = preload("res://scripts/player_vitals.gd")
const TRAPS := [Vector2i(11,3), Vector2i(13,7), Vector2i(9,4)]
const TRAP_DAMAGE := 4
const MINING_STAMINA := 6
const SKILL_MANA := 8
const SKILL_BONUS := 4
const ORE := {"C": "copper", "I": "iron", "Q": "quartz"}
const LABEL := {"C": "구리", "I": "철", "Q": "석영"}
const WIDTH := 15
const HEIGHT := 9
const AREA := WIDTH * HEIGHT
const MAX_HP := Vitals.MAX_HEALTH
const GUARD_BLOCK := 8
const BASE_DAMAGE := 7
const COUNTER_BONUS := 6

var floor_index := 0
var pos := Vector2i(1, 1)
var _vitals: Vitals
var _unbound_hp := MAX_HP
# The dungeon never owns another copy of active health. Direct writes for
# development/test tools also go through the shared player pool.
var hp: int:
	get:
		return _vitals.health if _vitals != null else _unbound_hp
	set(value):
		if _vitals != null:
			_vitals.health = value
		else:
			_unbound_hp = clampi(value, 0, MAX_HP)
var enemy_hp := 0
var turn := 1
var fighting := false
var exited := true
var message := ""
var empowered := false
var day := 0
var _exhausted: Array[int] = []
var _ore_amount := 2

func _id(p: Vector2i) -> int:
	return floor_index * AREA + p.y * WIDTH + p.x

func tile(p: Vector2i) -> String:
	if p.x < 0 or p.x >= WIDTH or p.y < 0 or p.y >= HEIGHT:
		return "#"
	if _exhausted.has(_id(p)):
		return "."
	var underlying: String = MAPS[floor_index][p.y][p.x]
	return "T" if underlying == "." and p == TRAPS[floor_index] else underlying

func _enter_floor(index: int, marker: String) -> void:
	floor_index = index
	for y in range(HEIGHT):
		var x: int = MAPS[floor_index][y].find(marker)
		if x >= 0:
			pos = Vector2i(x, y)
			break

func _reset_battle() -> void:
	fighting = false
	enemy_hp = 0
	turn = 1
	empowered = false

func bind_vitals(value: Vitals) -> void:
	_vitals = value

func begin(farm) -> void:
	bind_vitals(farm.vitals)
	_reset_battle()
	if hp <= 0:
		exited = true
		message = "체력이 바닥났습니다. 음식이나 휴식으로 회복한 뒤 입장하세요."
		return
	if day != farm.day:
		_exhausted.clear()
		day = farm.day
	_enter_floor(0, "S")
	_ore_amount = ore_yield(farm)
	exited = false
	message = "광맥 E 채굴 (스태미나 %d) · 표시된 함정은 피하세요." % farm.life.cost("explore",MINING_STAMINA,farm.progress)

func ore_yield(farm) -> int:
	return (3 if farm.item_count("prism_pick") > 0 else 2) + farm.progress.yield_bonus("explore")

func attack_power(farm) -> int:
	var level: int = farm.progress.level("explore")
	return BASE_DAMAGE + int(level >= 2) + int(level >= 4) + (COUNTER_BONUS if empowered else 0) + (farm.guardians.attack_bonus() if farm.get("guardians") != null else 0)

func end() -> void:
	_reset_battle()
	exited = true

# Healthy food can be consumed from carried inventory; familiar milk and
# carrot take priority, followed by other foods with positive health recovery.
func healing_food(farm) -> String:
	for id in ["milk", "carrot"]:
		if farm.item_count(id) > 0:
			return id
	for id in farm.FOODS:
		if int(farm.FOODS[id].health) > 0 and farm.item_count(id) > 0:
			return str(id)
	return ""

func move(dir: Vector2i) -> void:
	if exited or fighting or dir not in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		return
	if tile(pos + dir) == "#":
		return
	pos += dir
	var cell := tile(pos)
	match cell:
		"T":
			var lost := _hurt(TRAP_DAMAGE)
			if not exited:
				message = "함정! 체력 -%d · 표시된 발판은 돌아서 이동하세요." % lost
		"C", "I", "Q": message = "E  %s 채굴  +%d" % [LABEL[cell], _ore_amount]
		"G": message = "E  %s에게 도전  ·  전투는 선택입니다." % enemy_name()
		"D": message = "E  다음 층으로 내려가기"
		"S": message = "E  농장으로 돌아가기" if floor_index == 0 else "E  위층으로 올라가기"
		_: message = "광맥과 수호자는 다음 날 다시 나타납니다."

func _hurt(amount: int) -> int:
	var lost := mini(hp, maxi(0, amount))
	hp -= lost
	if hp <= 0:
		_reset_battle()
		exited = true
		message = "체력이 다해 귀환했습니다. 획득한 재료는 안전합니다."
	return lost

func act(farm) -> void:
	if exited or fighting:
		return
	var cell := tile(pos)
	match cell:
		"S":
			if floor_index == 0:
				exited = true
				message = "채굴한 광물과 함께 농장으로 돌아왔습니다."
			else:
				_enter_floor(floor_index - 1, "D")
				message = "지하 %d층으로 올라왔습니다." % (floor_index + 1)
		"D":
			if floor_index + 1 < MAPS.size():
				_enter_floor(floor_index + 1, "S")
				message = "지하 %d층에 도착했습니다." % (floor_index + 1)
		"C", "I", "Q":
			var cost:int=farm.life.cost("explore",MINING_STAMINA,farm.progress)
			if not farm.vitals.can_spend(cost):
				message = "스태미나가 부족합니다. 농장에서 쉬거나 음식을 드세요."
				return
			var product: String = ORE[cell]
			_ore_amount = ore_yield(farm)
			if farm._exchange({}, {product: _ore_amount}):
				farm.vitals.spend(cost)
				farm.life.record("explore")
				_exhausted.append(_id(pos))
				var old_level: int = farm.progress.level("explore")
				farm.progress.record("explore")
				message = "%s %d개 획득! · 스태미나 -%d · 탐험 숙련도" % [LABEL[cell], _ore_amount, cost]
				if farm.progress.level("explore") > old_level: message += " Lv.%d 달성!" % farm.progress.level("explore")
				_ore_amount = ore_yield(farm)
			else:
				message = "보관함이 가득 찼습니다. 광맥은 그대로 남습니다."
		"G":
			fighting = true
			turn = 1
			empowered = false
			enemy_hp = enemy_max()
			message = "방어하면 피해를 8 줄이고 다음 공격이 강해집니다."
		_: message = "광맥이나 계단, 수호자 위에서 E를 누르세요."

func enemy_name() -> String:
	return ["돌등껍질", "쇠뿔지기", "별수정 파수꾼"][floor_index]

func enemy_max() -> int:
	return [20, 30, 40][floor_index]

func _incoming() -> int:
	return 10 + floor_index if turn % 3 == 2 else 4 + floor_index

func intent() -> String:
	return "%s  %d 피해" % ["강타" if turn % 3 == 2 else "공격", _incoming()]

func battle(farm, action: String) -> void:
	if exited or not fighting:
		return
	var damage := _incoming()
	var report := ""
	match action:
		"flee":
			_reset_battle()
			message = "후퇴했습니다. 채굴한 광물은 유지됩니다."
			return
		"attack", "skill":
			var skill := action == "skill"
			if skill and not farm.vitals.can_spend(0, SKILL_MANA):
				message = "마나가 부족합니다."
				return
			var dealt := attack_power(farm) + (SKILL_BONUS if skill else 0)
			if dealt >= enemy_hp:
				# No claim is spent if the reward cannot fit. Retreat remains safe.
				if not farm._exchange({}, {"prism": 1}):
					message = "보관함이 가득 찼습니다. 후퇴한 뒤 다시 도전하세요."
					return
				if skill:
					farm.vitals.spend(0, SKILL_MANA)
				_exhausted.append(_id(pos))
				_reset_battle()
				farm.progress.record("explore", 2)
				message = "%s 격파! 무지개 결정 1개 · 탐험 숙련도 +2" % enemy_name()
				var pet = farm.get("guardians")
				if pet != null:
					var note: String = pet.record("baekho",farm.day)
					if not note.is_empty():
						message += " · "+note
				return
			if skill:
				farm.vitals.spend(0, SKILL_MANA)
			enemy_hp -= dealt
			empowered = false
			report = "정령 강타 %d · 마나 -%d" % [dealt, SKILL_MANA] if skill else "공격 %d" % dealt
		"guard":
			damage = maxi(0, damage - GUARD_BLOCK)
			empowered = true
			report = "방어 · 다음 공격 +%d" % COUNTER_BONUS
		"heal":
			if hp >= MAX_HP:
				message = "이미 체력이 가득 찼습니다."
				return
			var food := healing_food(farm)
			if food.is_empty():
				message = "체력을 회복할 음식이 필요합니다."
				return
			var previous_health := hp
			var previous_stock: int = farm.item_count(food)
			farm.eat_food(food)
			if farm.item_count(food) == previous_stock:
				message = "음식을 사용할 수 없습니다."
				return
			report = "%s 회복 +%d" % [str(farm.FOODS[food].label), hp - previous_health]
		_: return
	var actual := _hurt(damage)
	if not exited:
		turn += 1
		message = "%s  ·  받은 피해 %d" % [report, actual]

func snapshot() -> Dictionary:
	return {"day": day, "exhausted": _exhausted.duplicate()}

func _whole(value: Variant, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= 0 and value <= maximum and floorf(float(value)) == float(value)

func restore(data: Dictionary) -> bool:
	# JSON integers can decode as floats. Only claimable cells have valid IDs.
	if data.size() != 2 or not _whole(data.get("day"), 4_000_000) or not (data.get("exhausted") is Array):
		return false
	var claims: Array = data.exhausted
	if claims.size() > AREA * MAPS.size() or (data.day == 0 and not claims.is_empty()):
		return false
	var next_claims: Array[int] = []
	for value in claims:
		if not _whole(value, AREA * MAPS.size() - 1):
			return false
		var id := int(value)
		var level := floori(float(id) / AREA)
		var y := floori(float(id % AREA) / WIDTH)
		var cell: String = MAPS[level][y][id % WIDTH]
		if (cell != "G" and not ORE.has(cell)) or next_claims.has(id):
			return false
		next_claims.append(id)
	day = int(data.day)
	_exhausted = next_claims
	_reset_battle()
	exited = true
	_vitals = null
	_unbound_hp = MAX_HP
	_enter_floor(0, "S")
	message = ""
	return true
