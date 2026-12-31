extends RefCounted
## The old rooms retain their exact coordinates. Roaming threats stay beyond
## the lanterns. MineView confirms each story before acting on a seal.
const MAPS := [
	[
		"###############################",
		"#S..C..#....I.#.....##.......I#",
		"#.###..#.###..#.....##.####...#",
		"#...#....#..C..LC...##......A.#",
		"###...##...#..#.....##...####.#",
		"#.C.#..#.#.##.#..........####.#",
		"#.#.#I...#..G..####....R......#",
		"#...#..#...#.D#####.###...#...#",
		"###.##.###.####......#....#..R#",
		"#.C.......L..........#....#...#",
		"#.####......###..#.R..........#",
		"#...........###..#...I......#.#",
		"#..#...I.........#..####L..C#.#",
		"#..#..#..........#..####....#.#",
		"#..#....######.....C..###...#.#",
		"#R.....A......................#",
		"###############################",
	],
	[
		"###############################",
		"#S.#...I.#...D####........#..Q#",
		"#..#.#.#...##.####...###..#...#",
		"#C...#.###.I...LI....###..#.A.#",
		"#.####...###..#.....##........#",
		"#...I..#....#Q#.....##.###....#",
		"#.#.##..###.#...##..##.R...####",
		"#G#....C....#.#.##.....##.....#",
		"###.##.###.####.##.....##....R#",
		"#.I.......L.........#..##..##.#",
		"#....##.#####......R#......##.#",
		"###..##......###....#Q........#",
		"###..#.Q..#..###....#...L..I..#",
		"#....#....#.........#..##.....#",
		"#....#....#.......#I...##.##..#",
		"#R.....A..........#...........#",
		"###############################",
	],
	[
		"###############################",
		"#S....#..Q...G##....###......Q#",
		"###.#.#.##.#..##....###.......#",
		"#Q..#...#..##..LQ.......##..A.#",
		"#.#.#####.#...#....####.##....#",
		"#.#...I...#.#I#.........##....#",
		"#.###..##.#.#.........#R......#",
		"#...Q..#C...#Q######..#...###.#",
		"###.##.###.#########..#......R#",
		"#.Q.......L......#....####..#.#",
		"#.......#####....#.R...###..#.#",
		"#...##...............Q......#.#",
		"#...##.Q...##.###...####L..Q#.#",
		"#.#...........###...####....#.#",
		"#.#...#####...###..Q####.##...#",
		"#R.....A......................#",
		"###############################",
	],
]
const Arms = preload("res://scripts/combat_arms.gd")
const Vitals = preload("res://scripts/player_vitals.gd")
const TRAPS := [Vector2i(11,3), Vector2i(13,7), Vector2i(9,4)]
const TRAP_DAMAGE := 4
const MINING_STAMINA := 6
const SKILL_MANA := 8
const SKILL_BONUS := 4
const ORE := {"C": "copper", "I": "iron", "Q": "quartz"}
const LABEL := {"C": "구리", "I": "철", "Q": "석영"}
const WIDTH := 31
const HEIGHT := 17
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
var stumbled := false
var day := 0
var _exhausted: Array[int] = []
var _ore_amount := 2

# IDs 0..404 keep their v0.2.5 meanings. Never reinterpret that range
# using the new width. Mob claims use another range and do not erase ore.
const EXTENSION_ID := 512
const MOB_ID := 3000
const HOMES := [Vector2i(18,3),Vector2i(26,12),Vector2i(8,12)]
const BEASTS := ["잿빛 바위령","푸른 광맥귀","보랏빛 수정령"]
const DROPS := ["C","I","Q"]
const STEPS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const WARNING_TIME := 0.95
var mobs:Array[Dictionary]=[]
var cooldown:=0.0
var strike_delay:float=Arms.DELAY[0]
var invulnerable:=0.0

func _id(p: Vector2i) -> int:
	if p.x<15 and p.y<9:
		return floor_index*135+p.y*15+p.x
	return EXTENSION_ID+floor_index*AREA+p.y*WIDTH+p.x

func _mob_id(index:int)->int:
	return MOB_ID+floor_index*HOMES.size()+index

func field_zone(p:Vector2i)->bool:
	return p.x>=17 or p.y>=10

func _spawn()->void:
	mobs.clear()
	cooldown=0.0
	invulnerable=0.0
	for i in HOMES.size():
		var strength:=16+floor_index*4
		mobs.append({"index":i,"pos":HOMES[i],"prev":HOMES[i],"aim":HOMES[i],
			"hp":0 if _mob_id(i) in _exhausted else strength,"max":strength,"step":0.65+i*0.14,
			"charge":0.0,"recover":0.0,"flash":0.0,"travel":0.0,"heading":i})

# A short path search keeps the bolt and pursuit from cutting through rock.
# Return (first direction, distance). Ignore all paths outside the deep shafts.
func _path(start:Vector2i,goal:Vector2i,reach:int)->Vector2i:
	if start==goal: return Vector2i(0,0)
	var line:=[start]
	var visit:={start:Vector2i(-1,0)}
	var k:=0
	while k<line.size():
		var cell:Vector2i=line[k]
		k+=1
		var trail:Vector2i=visit[cell]
		if trail.y>=reach: continue
		for i in STEPS.size():
			var point:Vector2i=cell+STEPS[i]
			if visit.has(point) or not field_zone(point) or tile(point)=="#": continue
			var result:=Vector2i(i if trail.x<0 else trail.x,trail.y+1)
			if point==goal: return result
			visit[point]=result
			line.append(point)
	return Vector2i(-1,-1)

func _clear_step(cell:Vector2i)->bool:
	if cell==pos or not field_zone(cell) or tile(cell)=="#": return false
	for other in mobs:
		if other.hp>0 and other.pos==cell: return false
	return true

func _patrol(m:Dictionary)->void:
	var here:Vector2i=m.pos
	var home:Vector2i=HOMES[m.index]
	var track:=Vector2i(-1,-1)
	if here.distance_squared_to(pos)<=36 and home.distance_squared_to(pos)<=49:
		track=_path(here,pos,6)
	if track.y<=0 and here.distance_squared_to(home)>9:
		track=_path(here,home,10)
	var direction:int=m.heading if track.y<=0 else track.x
	for i in 4:
		var candidate:Vector2i=here+STEPS[(direction+i)%4]
		if not _clear_step(candidate): continue
		if track.y<=0 and candidate.distance_squared_to(home)>9: continue
		m.prev=here
		m.pos=candidate
		m.heading=(direction+i)%4
		m.travel=0.26
		break
	m.step=0.66-floor_index*0.06

func advance_field(delta:float)->void:
	if exited or fighting or delta<=0 or not is_finite(delta): return
	cooldown=maxf(0.0,cooldown-delta)
	invulnerable=maxf(0.0,invulnerable-delta)
	for m in mobs:
		if m.hp<=0: continue
		m.flash=maxf(0.0,m.flash-delta)
		m.travel=maxf(0.0,m.travel-delta)
		m.recover=maxf(0.0,m.recover-delta)
		if m.charge>0:
			m.charge=maxf(0.0,m.charge-delta)
			if m.charge>0: continue
			m.recover=1.05
			if pos==m.aim and field_zone(pos):
				if invulnerable>0: continue
				var lost:=_hurt(3+floor_index)
				if exited: return
				message="%s의 강타 · 체력 −%d" % [BEASTS[floor_index],lost]
				invulnerable=0.7
			elif field_zone(pos):
				message="회피 성공! 빈틈을 노려 보세요."
			continue
		if not field_zone(pos) or m.recover>0: continue
		var here:Vector2i=m.pos
		if here.distance_squared_to(pos)<=1:
			m.charge=WARNING_TIME
			m.aim=pos
			message="바닥이 붉게 빛나요! 표시된 칸을 벗어나세요."
			continue
		m.step-=delta
		if m.step<=0: _patrol(m)

func strike(farm,skill:bool)->Dictionary:
	if exited or fighting or cooldown>0: return {}
	var reach:int=3 if skill else Arms.TILES[farm.weapon]
	var target:Dictionary={}
	var best:=reach+1
	if field_zone(pos):
		for m in mobs:
			if m.hp<=0 or pos.distance_squared_to(m.pos)>reach*reach: continue
			var distance:=_path(pos,m.pos,reach).y
			if distance>=0 and distance<best:
				best=distance
				target=m
	if target.is_empty():
		message="주변에 공격할 상대가 없어요. 동쪽과 남쪽 깊은 갱도를 살펴보세요."
		return {}
	if skill and not farm.vitals.can_spend(0,SKILL_MANA):
		message="마나가 부족합니다."
		return {}
	var damage:=mini(target.hp,attack_power(farm)+(SKILL_BONUS if skill else 0))
	var drop:String=DROPS[floor_index]
	if damage==target.hp:
		if not farm.add_item(ORE[drop],1):
			message="가방이 가득 찼어요. 자리를 비우고 다시 공격하세요."
			return {}
		_exhausted.append(_mob_id(target.index))
		farm.progress.record("explore")
		farm.train_class("hunt",2)
		farm.guardians.record("baekho",farm.day)
		message="%s 퇴치 · %s +1 · 탐험 숙련도 +1" % [BEASTS[floor_index],LABEL[drop]]
	else:
		message="%s · 피해 %d" % [Arms.SKILLS[farm.weapon] if skill else Arms.STRIKES[farm.weapon],damage]
	if skill: farm.vitals.spend(0,SKILL_MANA)
	target.hp-=damage
	target.flash=0.16
	strike_delay=Arms.DELAY[farm.weapon]
	cooldown=strike_delay
	return {"pos":target.pos,"damage":damage,"killed":target.hp==0,"drop":drop}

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
			_spawn()
			break

func _reset_battle() -> void:
	fighting = false
	enemy_hp = 0
	turn = 1
	empowered = false
	stumbled = false

func health_cap() -> int:
	return _vitals.max_health if _vitals!=null else MAX_HP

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
	return (3 if farm.item_count("prism_pick") > 0 else 2) + farm.progress.yield_bonus("explore") + farm.career.bonus("mine")

func attack_power(farm) -> int:
	var level: int = farm.progress.level("explore")
	return BASE_DAMAGE + Arms.BONUS[farm.weapon] + farm.career.bonus("hunt") + int(level >= 2) + int(level >= 4) + (COUNTER_BONUS if empowered else 0) + (farm.guardians.attack_bonus() if farm.get("guardians") != null else 0)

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
		"G": message = "봉인석이 공명합니다. E 키로 %s의 이야기를 들어 보세요." % enemy_name()
		"D": message = "E  다음 층으로 내려가기"
		"S": message = "E  농장으로 돌아가기" if floor_index == 0 else "E  위층으로 올라가기"
		"L": message = "갱등 너머는 위험합니다. %s의 공격을 피하거나 맞서세요." % BEASTS[floor_index]
		"A": message = "광부들이 소원을 빌던 돌탑이에요."
		"R": message = "오래된 갱목 곁에 바위가 무너져 있어요."
		_: message = "붉은 칸은 피하세요! Space 공격 · Q 기술" if field_zone(pos) else "채굴한 광맥과 풀린 봉인은 다음 날 되돌아옵니다."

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
				farm.train_class("mine",2)
				message = "%s %d개 획득! · 스태미나 -%d · 탐험 숙련도" % [LABEL[cell], _ore_amount, cost]
				if farm.progress.level("explore") > old_level: message += " Lv.%d 달성!" % farm.progress.level("explore")
				_ore_amount = ore_yield(farm)
			else:
				message = "보관함이 가득 찼습니다. 광맥은 그대로 남습니다."
		"G":
			cooldown = 0.0
			fighting = true
			turn = 1
			empowered = false
			stumbled = false
			enemy_hp = enemy_max()
			message = "방어하면 피해를 8 줄이고 다음 공격이 강해집니다."
		_: message = "광맥이나 계단, 봉인석 위에서 E를 누르세요."

# Each story has an original combat rhythm. Battle-only state is never
# persisted; G markers and their daily prism claims retain their old IDs.
const LEGENDS := ["어둑시니", "타락한 이무기", "타락한 호랑이"]
const CORE_IDS := ["shadow_core","dragon_core","tiger_core"]
const CORE_NAMES := ["어둑시니의 혼불","이무기 내단","산군의 내단"]
const SEAL := ["솔방울 일곱 개", "잠든 물길", "고갯마루의 방울"]
const OMENS := [
	["주머니에 든 솔방울을 하나씩 세어 보았다.", "일곱 번째를 꺼내니 발밑에 그림자가 하나 더 늘었다."],
	["돌 틈에 맺힌 물방울이 하늘로 거슬러 오른다.", "논에 물을 대 주던 그 이무기일까. 못에서 울음이 들린다."],
	["구멍 난 방울이 울린다. 길 잃은 아이가 매어 준 방울이다.", "바위 너머에서 보랏빛 불씨와 함께 범의 숨소리가 번진다."]
]
const HEAVY := ["그림자 삼키기", "물살 휘감기", "범의 도약"]
const NORMAL := ["검은 안개", "꼬리치기", "앞발치기"]
const NOTES := [
	["그림자가 짙어지면", "2턴부터 세 턴마다", "강타가 날아옵니다."],
	["짝수 턴마다 몰려오는", "물살을 기술로 끊으면", "피해를 받지 않아요."],
	["2턴에 한 번 뛰고", "5턴부터 네 턴마다", "연달아 덮쳐 옵니다."]
]

# Daily crystals and seasonal trophies have separate clocks. The stamp is
# absolute across years, so first spring of year 2 differs from year 1.
func _season_stamp(farm) -> int:
	return 1 + floori(float(farm.day - 1) / farm.DAYS_PER_SEASON)

func core_available(farm, level:int=-1) -> bool:
	return farm.boss_seasons[floor_index if level<0 else level] < _season_stamp(farm)

func enemy_name() -> String:
	return LEGENDS[floor_index]

func enemy_max() -> int:
	return [20, 30, 40][floor_index]

func first_pounce() -> bool:
	return floor_index == 2 and turn >= 5 and turn % 4 == 1

func heavy_attack() -> bool:
	match floor_index:
		0: return turn % 3 == 2
		1: return turn % 2 == 0
		_: return not stumbled and (first_pounce() or turn % 4 == 2)

func _incoming() -> int:
	if stumbled: return 0
	return 10 + floor_index if heavy_attack() else 4 + floor_index

func intent() -> String:
	if stumbled: return "휘청거림  ·  피해 없음"
	var title:String = NORMAL[floor_index]
	if heavy_attack():
		title = "강타  " + ("연속 도약" if floor_index == 2 and turn > 2 else HEAVY[floor_index])
	return "%s  ·  피해 %d" % [title, _incoming()]

func advice(farm) -> String:
	if stumbled: return "호랑이가 균형을 잃었어요. 1 공격으로 반격하세요."
	if heavy_attack():
		if first_pounce(): return "2 방어로 첫 도약을 막으면 다음 공격도 빗나가요."
		if floor_index == 1:
			if farm.vitals.mana >= SKILL_MANA: return "5 기술로 물살을 끊으면 피해 없이 공격할 수 있어요."
			return "물살을 끊을 마나가 부족해요. 2 방어로 피해를 줄이세요."
		return "2 방어로 피해를 8 줄이고 다음 공격을 강화하세요."
	if empowered: return "반격 기회! 1 공격과 5 기술의 위력이 6 올랐어요."
	return "이번 턴은 일반 공격이에요. 다음 강타에 대비하세요."

func battle(farm, action: String) -> void:
	if exited or not fighting:
		return
	var damage := _incoming()
	var report := ""
	var block_pounce := first_pounce() and action == "guard"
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
				var prize := {"prism":1}
				var first := core_available(farm)
				if first: prize[CORE_IDS[floor_index]]=1
				if not farm._exchange({}, prize):
					message = "보관함이 가득 찼습니다. 후퇴한 뒤 다시 도전하세요."
					return
				if skill:
					farm.vitals.spend(0, SKILL_MANA)
				if first: farm.boss_seasons[floor_index]=_season_stamp(farm)
				_exhausted.append(_id(pos))
				_reset_battle()
				farm.progress.record("explore", 2)
				farm.train_class("hunt",2)
				message = "%s 격파! 무지개 결정 1개" % enemy_name()
				if first: message+=" · %s 1개"%CORE_NAMES[floor_index]
				message+=" · 탐험 숙련도 +2"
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
			report = "%s %d · 마나 -%d" % [Arms.SKILLS[farm.weapon],dealt,SKILL_MANA] if skill else "%s %d" % [Arms.STRIKES[farm.weapon],dealt]
			if skill and floor_index == 1 and heavy_attack():
				damage = 0
				report = "물살 끊기 %d · 마나 -%d" % [dealt, SKILL_MANA]
		"guard":
			damage = maxi(0, damage - GUARD_BLOCK)
			empowered = true
			report = "방어 · 다음 공격 +%d" % COUNTER_BONUS
		"heal":
			if hp >= health_cap():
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
		stumbled = block_pounce
		turn += 1
		message = "%s  ·  받은 피해 %d" % [report, actual]

func snapshot() -> Dictionary:
	return {"day": day, "exhausted": _exhausted.duplicate()}

func _whole(value: Variant, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= 0 and value <= maximum and floorf(float(value)) == float(value)

func _claimable(id:int)->bool:
	if id>=MOB_ID: return id<MOB_ID+MAPS.size()*HOMES.size()
	var code:=id
	var stride:=15
	var area:=135
	if code>=EXTENSION_ID:
		code-=EXTENSION_ID
		stride=WIDTH
		area=AREA
	var level:=floori(float(code)/area)
	if level>=MAPS.size(): return false
	var y:=floori(float(code%area)/stride)
	var x:=code%stride
	if stride==WIDTH and x<15 and y<9: return false
	var cell:String=MAPS[level][y][x]
	return cell=="G" or ORE.has(cell)

func restore(data: Dictionary) -> bool:
	# JSON integers can decode as floats. Only claimable cells have valid IDs.
	if data.size() != 2 or not _whole(data.get("day"), 4_000_000) or not (data.get("exhausted") is Array):
		return false
	var claims: Array = data.exhausted
	if claims.size() > AREA * MAPS.size() or (data.day == 0 and not claims.is_empty()):
		return false
	var next_claims: Array[int] = []
	for value in claims:
		if not _whole(value, MOB_ID+MAPS.size()*HOMES.size()-1):
			return false
		var id := int(value)
		if not _claimable(id) or next_claims.has(id):
			return false
		next_claims.append(id)
	day = int(data.day)
	_exhausted = next_claims
	_reset_battle()
	exited = true
	# Claim data never resets a bound player's health, including career bonuses.
	if _vitals==null: _unbound_hp=MAX_HP
	_enter_floor(0, "S")
	message = ""
	return true
