extends RefCounted
const Tuning=preload("res://scripts/gear_tuning.gd")
## The old rooms retain their exact coordinates. Roaming threats stay beyond
## the lanterns. MineView confirms each story before acting on a seal.
const Layers=preload("res://scripts/mine_layers.gd")
const UPPER := [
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
		"#Q..#...#..##.DLQ.......##..A.#",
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
const MAPS := UPPER + Layers.MAPS
const EXTRA_ID:=4096
const EXTRA_BEAST:=8192
const DEEP_ITEMS :={"silver":"B","gold_ore":"H","jade":"J","obsidian":"X",
	"fire_agate": "a", "lava_opal": "b", "ember_ruby": "c", "inferno_gem": "d", "sun_core": "e", "snow_agate": "f", "ice_opal": "g", "frost_sapphire": "h", "glacier_gem": "i", "moon_core": "j"}
const VALUES :={"silver":390,"gold_ore":490,"jade":600,"obsidian":740,
	"fire_agate": 880, "lava_opal": 1080, "ember_ruby": 1320, "inferno_gem": 1640, "sun_core": 2000, "snow_agate": 880, "ice_opal": 1080, "frost_sapphire": 1320, "glacier_gem": 1640, "moon_core": 2000}
const TITLES:=["붉은 암반","푸른 심층","수정 동굴","호박빛 광실","물안개 수갱","비취 돌다리","자색 균열","불씨 대공동","흑요석 심장부"]
const Arms = preload("res://scripts/combat_arms.gd")
const Vitals = preload("res://scripts/player_vitals.gd")
const TRAPS := [Vector2i(11,3), Vector2i(13,7), Vector2i(9,4)]
const TRAP_DAMAGE := 4
const MINING_STAMINA := 6
const SKILL_MANA := 8
const SKILL_BONUS := 4
const ORE := {"C": "copper", "I": "iron", "Q": "quartz","B":"silver","H":"gold_ore","J":"jade","X":"obsidian",
	"a": "fire_agate", "b": "lava_opal", "c": "ember_ruby", "d": "inferno_gem", "e": "sun_core", "f": "snow_agate", "g": "ice_opal", "h": "frost_sapphire", "i": "glacier_gem", "j": "moon_core"}
const LABEL := {"C": "구리", "I": "철", "Q": "석영","B":"은광석","H":"금광석","J":"비취","X":"흑요석",
	"a": "불마노", "b": "용암오팔", "c": "홍련석", "d": "연옥정", "e": "태양핵", "f": "눈마노", "g": "서리오팔", "h": "빙청석", "i": "빙하정", "j": "달의핵"}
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
# Survey marks and lift stops outlive the daily vein reset.
var deepest:=0
var survey:=0
var _farm_ref:WeakRef

# The two routes keep independent stops. Old handcrafted floors retain all
# claim IDs. A new claim reserves 8192 positions per (route, floor), the
# last 32 for patrols. Layouts are generated only when visited.
const Twin=preload("res://scripts/twin_maps.gd")
const LEVELS:=99
const FIRST_NEW:=16384
const STRIDE:=8192
const PATROL:=STRIDE-32
const RARE:="abcdefghij"
const BAND_NAMES:=[
	["숯가마 굴길","쇳물 수로","불꽃 지층","유황 절벽","나락의 길"],
	["솔바람 고개","첫서리 숲","눈꽃 능선","푸른 빙벽","영원의 설산"]]
const HALLS:=[
	["붉은 가마터","용암의 호수","홍련 화구","연옥문","무간지옥"],
	["상고대 정원","서리 궁전","눈꽃 성채","얼음 대성당","하늘 끝 빙궁"]]
const SENTRIES:=[
	["숯불도마뱀","쇳물멧돼지","열암거미","화염수리","나락귀면"],
	["솔눈토끼","서리올빼미","눈꽃사슴","빙하늑대","천빙여우"]]
var sky:=false
var highest:=0
var crowns:=0
var layout:Dictionary={}
var size:=Vector2i(WIDTH,HEIGHT)
var _spent:Dictionary={}
var _rare_ids:Array[int]=[]
var _heading:=Vector2i.ZERO

func generated()->bool:
	return sky or floor_index>=MAPS.size()

func band()->int:
	return floori(float(floor_index+1)/20.0)

func special()->bool:
	return (floor_index+1)%20==19

func rare_symbol()->String:
	return RARE[band()+5*int(sky)]

func direction(up:bool)->String:
	return "지상" if up else "지하"

func title()->String:
	if not generated():return TITLES[floor_index]
	return (HALLS if special() else BAND_NAMES)[int(sky)][band()]

func beast_name()->String:
	if not generated():return BEASTS[floor_index]
	return SENTRIES[int(sky)][band()]

func drop_code()->String:
	if not generated():return DROPS[floor_index]
	if special():return rare_symbol()
	return "QBHJX"[band()] if sky else "BHJXX"[band()]

func limit(up:bool)->int:
	return highest if up else deepest

func seals(up:bool)->int:
	return floori(float(limit(up)+1)/20.0)+((crowns>>int(up))&1)

func power_bonus()->int:
	return 2*(seals(true)+seals(false))

func conquered()->bool:
	return special() and band()<seals(sky)

func _mark(id:int)->void:
	_exhausted.append(id)
	_spent[id]=true

func crystals()->int:
	var count:=0
	for id in _rare_ids:
		if _spent.has(id):count+=1
	return count

func slain()->int:
	var count:=0
	for m in mobs:
		if m.hp==0:count+=1
	return count

func pass_open()->bool:
	if not special() or conquered():return true
	var mined:=crystals()
	return mined>=2 or (mined==1 and slain()>=1)

func gate_hint()->String:
	if conquered():return "각인 완료  ·  영구 공격력 +%d"%power_bonus()
	if pass_open():return "금빛 표식에서 E  ·  각인하고 공격력 +2"
	return "오늘 %s 광맥 2곳 또는 광맥 1곳과 적 1마리  ·  채굴 %d  퇴치 %d"%[LABEL[rare_symbol()],crystals(),slain()]

func _base()->int:
	return FIRST_NEW+(floor_index+LEVELS*int(sky))*STRIDE

func _strength()->int:
	if not generated():return 16+floor_index*4+maxi(0,floor_index-2)*2
	var hp_base:=16+floor_index*5 if floor_index<9 else 61+floor_index-9
	return hp_base+band()*8+(12 if special() else 0)

func field_damage()->int:
	if not generated() or floor_index<9:return 3+floor_index
	return 12+floori(float(floor_index-9)/10.0)+(2 if special() else 0)

func spots(i:int)->int:
	return (survey>>(3*i))&7

func record_spots(i:int,mask:int)->bool:
	if i<0 or i>=3 or mask<0 or mask>7 or exited or fighting:return false
	var old:=survey
	survey|=mask<<(3*i)
	return survey!=old

func lift(destination:int)->bool:
	return transfer(destination,sky)

func transfer(destination:int,up:bool)->bool:
	if exited or fighting or tile(pos)!="S" or destination<0 or destination>limit(up) or (destination==floor_index and up==sky):return false
	sky=up
	_enter_floor(destination,"S")
	message="승강기 · %s %d층 %s  ·  %s"%[direction(sky),destination+1,title(),gate_hint() if special() else "갱도 공격력 +%d"%power_bonus()]
	return true

func mining_cost(farm)->int:
	var base:=MINING_STAMINA+mini(3,floori(float(floor_index)/3.0))+band()+int(special())
	if survey==511 and floor_index>=3:base-=1
	var trained:int=farm.pathways.effort("mine",maxi(1,farm.life.cost("explore",base,farm.progress)))
	if "dure" in farm and farm.dure.built(3):trained-=1
	return maxi(1,trained-Tuning.PICK_SAVING[Tuning.tier(farm,"pick")])

func homes()->Array:
	if generated():return layout.homes
	return HOMES if floor_index<3 else Layers.HOMES[floor_index-3]

# IDs 0..404 keep their v0.2.5 meanings. Never reinterpret that range
# using the new width. Mob claims use another range and do not erase ore.
const EXTENSION_ID := 512
const MOB_ID := 3000
const HOMES := [Vector2i(18,3),Vector2i(26,12),Vector2i(8,12)]
const BEASTS := ["잿빛 바위령","푸른 광맥귀","보랏빛 수정령","호박뿔풍뎅이","물빛박쥐","비취두꺼비","자수정나방","불씨바위게","흑요굴뱀"]
const DROPS := ["C","I","Q","B","H","J","X","H","X"]
const STEPS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const WARNING_TIME := 0.95
var mobs:Array[Dictionary]=[]
var cooldown:=0.0
var strike_delay:float=Arms.DELAY[0]
var invulnerable:=0.0

func _id(p: Vector2i) -> int:
	if generated():return _base()+p.y*size.x+p.x
	if floor_index>=3:return EXTRA_ID+(floor_index-3)*AREA+p.y*WIDTH+p.x
	if p.x<15 and p.y<9:
		return floor_index*135+p.y*15+p.x
	return EXTENSION_ID+floor_index*AREA+p.y*WIDTH+p.x

func _mob_id(index:int)->int:
	if generated():return _base()+PATROL+index
	if floor_index>=3:return EXTRA_BEAST+(floor_index-3)*8+index
	return MOB_ID+floor_index*HOMES.size()+index

func field_zone(p:Vector2i)->bool:
	if generated():return p.x>5 or p.y>4
	return p.x>=17 or p.y>=10

func _spawn()->void:
	mobs.clear()
	cooldown=0.0
	invulnerable=0.0
	var points:=homes()
	for i in points.size():
		var strength:=_strength()
		mobs.append({"index":i,"pos":points[i],"prev":points[i],"aim":points[i],
			"hp":0 if _spent.has(_mob_id(i)) else strength,"max":strength,"step":0.65+i*0.14,
			"charge":0.0,"volley":false,"recover":0.0,"flash":0.0,"travel":0.0,"heading":i})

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
	var home:Vector2i=homes()[m.index]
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
	m.step=maxf(0.34,0.66-floor_index*0.06)

# Lock the pattern when the warning begins. Lava travels in a straight
# line. Ice fans across the approach. Neither can cross a wall or refuge.
func danger_cells(m:Dictionary)->Array[Vector2i]:
	var start:Vector2i=m.aim
	var heading:Vector2i=start-m.pos
	var points:Array[Vector2i]=[start]
	if m.get("volley",false):return points
	if not generated() or band()==0 or heading.length_squared()!=1:return points
	var reach:=1+int(band()>=3)
	var offsets:=[heading]
	if sky:
		var side:=Vector2i(heading.y,-heading.x)
		offsets=[side,-side]
	for d in offsets:
		for step in range(1,reach+1):
			var target:Vector2i=start+d*step
			if not field_zone(target) or tile(target)=="#":break
			points.append(target)
	return points

# Every third patrol beyond the first seal can target a short distance
# in front of a runner. The one-cell mark stays fixed and walls block it.
const CAST_TIME:=0.72

func _warn_ahead(m:Dictionary)->bool:
	if not generated() or band()==0 or m.index%3!=2 or _heading==Vector2i.ZERO:return false
	if m.pos.distance_squared_to(pos)>25:return false
	var target:=pos
	for i in 5:
		var ahead:=target+_heading
		if tile(ahead) in ["#","S","D","Z"] or not field_zone(ahead):break
		target=ahead
	if pos.distance_squared_to(target)<4 or m.pos.distance_squared_to(target)>36:return false
	# Bresenham-like supercover. Shooting through a stone corner is unfair.
	var prev:Vector2i=m.pos
	var count:=maxi(absi(prev.x-target.x),absi(prev.y-target.y))
	if count<1:return false
	for step in range(1,count+1):
		var next:=Vector2i(Vector2(m.pos).lerp(Vector2(target),float(step)/count).round())
		if tile(next)=="#" or tile(Vector2i(prev.x,next.y))=="#" or tile(Vector2i(next.x,prev.y))=="#":return false
		prev=next
	m.aim=target
	m.volley=true
	m.charge=CAST_TIME
	message="앞에 서리화살! 멈추거나 방향을 바꾸세요." if sky else "앞에 불씨가 떨어져요! 멈추거나 방향을 바꾸세요."
	return true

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
			m.recover=2.4 if m.volley else 1.05
			if field_zone(pos) and pos in danger_cells(m):
				if invulnerable>0: continue
				var companion=_farm_ref.get_ref() if _farm_ref else null
				var block:int=companion.party.guard(companion) if companion else 0
				var lost:=_hurt((2+band() if m.volley else field_damage())-block)
				if exited: return
				message="%s의 %s · 체력 −%d" % [beast_name(),"원거리 공격" if m.volley else "강타",lost]
				invulnerable=0.7
			elif field_zone(pos):
				message="회피 성공! 빈틈을 노려 보세요."
			continue
		if not field_zone(pos) or m.recover>0: continue
		var here:Vector2i=m.pos
		if here.distance_squared_to(pos)<=1:
			m.volley=false
			m.charge=WARNING_TIME
			m.aim=pos
			message="바닥이 붉게 빛나요! 표시된 칸을 벗어나세요."
			if generated() and band()>=1:message="서리가 옆으로 퍼져요! 앞뒤로 피하세요." if sky else "불길이 곧게 뻗어요! 옆으로 비켜요."
			continue
		if _warn_ahead(m):continue
		m.step-=delta
		if m.step<=0: _patrol(m)

func skill_cost(farm)->int:
	return Tuning.mana(farm,SKILL_MANA)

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
		message="주변에 공격할 상대가 없어요. 지도에서 붉은 점을 찾아보세요."
		return {}
	if skill and not farm.vitals.can_spend(0,skill_cost(farm)):
		message="마나가 부족합니다."
		return {}
	var damage:=mini(target.hp,attack_power(farm)+farm.party.preview_hit(farm)+(SKILL_BONUS if skill else 0))
	var drop:=drop_code()
	if damage==target.hp:
		if not farm.add_item(ORE[drop],1):
			message="가방이 가득 찼어요. 자리를 비우고 다시 공격하세요."
			return {}
		_mark(_mob_id(target.index))
		farm.progress.record("explore")
		farm.train_class("dungeon",2)
		farm.guardians.record("baekho",farm.day)
		message="%s 퇴치 · %s +1 · 탐험 숙련도 +1" % [beast_name(),LABEL[drop]]
		message+=farm.party.victory(farm)
	else:
		message="%s · 피해 %d" % [Arms.SKILLS[farm.weapon] if skill else Arms.STRIKES[farm.weapon],damage]
	var assist:int=farm.party.assist(farm)
	if assist>0 and damage<target.hp:message+=" · 협공 +%d"%assist
	if skill: farm.vitals.spend(0,skill_cost(farm))
	target.hp-=damage
	target.flash=0.16
	strike_delay=Arms.DELAY[farm.weapon]
	cooldown=strike_delay
	return {"pos":target.pos,"damage":damage,"killed":target.hp==0,"drop":drop}

func tile(p: Vector2i) -> String:
	if p.x < 0 or p.x >= size.x or p.y < 0 or p.y >= size.y:
		return "#"
	if _spent.has(_id(p)):
		return "."
	if generated():return layout.rows[p.y][p.x]
	var underlying: String = MAPS[floor_index][p.y][p.x]
	return "T" if floor_index < TRAPS.size() and underlying == "." and p == TRAPS[floor_index] else underlying

func _enter_floor(index: int, marker: String) -> void:
	floor_index = index
	_heading=Vector2i.ZERO
	_rare_ids.clear()
	layout=Twin.build(index+1,sky) if generated() else {}
	var rows:Array=layout.rows if generated() else MAPS[index]
	size=Vector2i(rows[0].length(),rows.size())
	if special():
		for y in size.y:
			var row:String=rows[y]
			var x:=row.find(rare_symbol())
			while x>=0:
				_rare_ids.append(_id(Vector2i(x,y)))
				x=row.find(rare_symbol(),x+1)
	for y in size.y:
		var x: int = rows[y].find(marker)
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
		_spent.clear()
		day = farm.day
	_farm_ref=weakref(farm)
	sky=false
	_enter_floor(0, "S")
	exited = false
	message="V 승강기에서 Tab 지상 설산으로  ·  지하와 지상 각 99층  ·  E 채굴"

func ore_yield(farm) -> int:
	var base:=mini(9,maxi(2,floor_index))+band()+int(special())
	if special() and tile(pos)==rare_symbol():base=3+band()
	return base+Tuning.EXTRA_ORE[Tuning.tier(farm,"pick")]+int(farm.item_count("prism_pick")>0)+farm.progress.yield_bonus("explore")+farm.career.bonus("mine")+farm.pathways.produce("mine")

func attack_power(farm) -> int:
	var level: int = farm.progress.level("explore")
	return BASE_DAMAGE + Tuning.tier(farm,"arms") + power_bonus() + Arms.BONUS[farm.weapon] + farm.career.bonus("hunt") + farm.pathways.rank_for("dungeon") + int(level >= 2) + int(level >= 4) + (COUNTER_BONUS if empowered else 0) + (farm.guardians.attack_bonus() if farm.get("guardians") != null else 0)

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
	_heading=dir
	pos += dir
	var cell := tile(pos)
	match cell:
		"T":
			var lost := _hurt(TRAP_DAMAGE)
			if not exited:
				message = "함정! 체력 -%d · 표시된 발판은 돌아서 이동하세요." % lost
		"C", "I", "Q", "B", "H", "J", "X", "a","b","c","d","e","f","g","h","i","j":
			var farm=_farm_ref.get_ref() if _farm_ref else null
			message="E  %s 채굴  +%d   ·   기력 %d"%[LABEL[cell],ore_yield(farm),mining_cost(farm)] if farm else LABEL[cell]
		"V":message="E  난간을 따라 자연동굴 탐방  ·  곡괭이는 두고 눈으로 관찰해요."
		"G": message = "봉인석이 공명합니다. E 키로 %s의 이야기를 들어 보세요." % enemy_name()
		"D","Z": message = gate_hint() if special() else ("E  다음 층으로 올라가기" if sky else "E  다음 층으로 내려가기")
		"S": message = "E  농장으로 돌아가기" if floor_index == 0 else "E  이전 층으로 돌아가기"
		"L": message = "갱등 너머는 위험합니다. %s의 공격을 피하거나 맞서세요." % beast_name()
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
				message = "%s %d층으로 돌아왔습니다." % [direction(sky),floor_index+1]
		"D","Z":
			if not pass_open():
				message=gate_hint()
				return
			var first:=special() and not conquered()
			if cell=="Z":
				crowns|=1<<int(sky)
				message=("해와 달의 각인을 모두 모았습니다!" if crowns==3 else title()+" 정복!")+"  ·  각인 %d/10  ·  갱도 공격력 +%d  ·  Esc 귀환"%[seals(true)+seals(false),power_bonus()]
				return
			if floor_index+1<LEVELS:
				_enter_floor(floor_index+1,"S")
				if sky:highest=maxi(highest,floor_index)
				else:deepest=maxi(deepest,floor_index)
				message="%s %d층  ·  광맥당 %d개  ·  %s 체력 %d  ·  V 승강기"%[direction(sky),floor_index+1,ore_yield(farm),beast_name(),mobs[0].max]
				if special():message=gate_hint()
				if first:message="각인 성공! 갱도 공격력 +2  ·  "+message
		"C", "I", "Q", "B", "H", "J", "X", "a","b","c","d","e","f","g","h","i","j":
			var cost:=mining_cost(farm)
			if not farm.vitals.can_spend(cost):
				message = "스태미나가 부족합니다. 농장에서 쉬거나 음식을 드세요."
				return
			var product: String = ORE[cell]
			var _ore_amount:=ore_yield(farm)
			if farm._exchange({}, {product: _ore_amount}):
				farm.vitals.spend(cost)
				farm.life.record("explore")
				_mark(_id(pos))
				var old_level: int = farm.progress.level("explore")
				farm.progress.record("explore")
				farm.train_class("mine",2)
				message = "%s %d개 획득! · 스태미나 -%d · 탐험 숙련도" % [LABEL[cell], _ore_amount, cost]
				if farm.progress.level("explore") > old_level: message += " Lv.%d 달성!" % farm.progress.level("explore")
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
	var i:=floor_index if level<0 else level
	return (level>=0 or not sky) and i>=0 and i<LEGENDS.size() and farm.boss_seasons[i] < _season_stamp(farm)

func enemy_name() -> String:
	return LEGENDS[floor_index] if not sky and floor_index<3 else beast_name()

func enemy_max() -> int:
	return [20,30,40][floor_index] if not sky and floor_index<3 else mobs[0].max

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
			if farm.vitals.mana >= skill_cost(farm): return "5 기술로 물살을 끊으면 피해 없이 공격할 수 있어요."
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
			if skill and not farm.vitals.can_spend(0, skill_cost(farm)):
				message = "마나가 부족합니다."
				return
			var dealt:int = attack_power(farm) + farm.party.preview_hit(farm) + (SKILL_BONUS if skill else 0)
			if dealt >= enemy_hp:
				# No claim is spent if the reward cannot fit. Retreat remains safe.
				var prize := {"prism":1}
				var first := core_available(farm)
				if first: prize[CORE_IDS[floor_index]]=1
				if not farm._exchange({}, prize):
					message = "보관함이 가득 찼습니다. 후퇴한 뒤 다시 도전하세요."
					return
				if skill:
					farm.vitals.spend(0, skill_cost(farm))
				if first: farm.boss_seasons[floor_index]=_season_stamp(farm)
				_mark(_id(pos))
				_reset_battle()
				farm.progress.record("explore", 2)
				farm.train_class("dungeon",2)
				message = "%s 격파! 무지개 결정 1개" % enemy_name()
				if first: message+=" · %s 1개"%CORE_NAMES[floor_index]
				message+=" · 탐험 숙련도 +2"
				message+=farm.party.victory(farm)
				var pet = farm.get("guardians")
				if pet != null:
					var note: String = pet.record("baekho",farm.day)
					if not note.is_empty():
						message += " · "+note
				return
			if skill:
				farm.vitals.spend(0, skill_cost(farm))
			var assist:int=farm.party.assist(farm)
			enemy_hp -= dealt
			empowered = false
			report = "%s %d · 마나 -%d" % [Arms.SKILLS[farm.weapon],dealt,skill_cost(farm)] if skill else "%s %d" % [Arms.STRIKES[farm.weapon],dealt]
			if assist>0:report+=" · 협공 +%d"%assist
			if skill and floor_index == 1 and heavy_attack():
				damage = 0
				report = "물살 끊기 %d · 마나 -%d" % [dealt, skill_cost(farm)]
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
	if damage>0:damage=maxi(0,damage-int(farm.party.guard(farm)))
	var actual := _hurt(damage)
	if not exited:
		stumbled = block_pounce
		turn += 1
		message = "%s  ·  받은 피해 %d" % [report, actual]

func snapshot() -> Dictionary:
	var out:={"day": day, "exhausted": _exhausted.duplicate()}
	if deepest>0 or survey>0:out["journal"]=[mini(deepest,8),survey]
	if deepest>8 or highest>0 or crowns>0 or _exhausted.any(func(id):return id>=FIRST_NEW):
		out["routes"]=[deepest,highest,crowns]
	return out

func _whole(value: Variant, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	return is_finite(float(value)) and value >= 0 and value <= maximum and floorf(float(value)) == float(value)

func _new_claim(id:int,down:int,up:int,cache:Dictionary)->bool:
	var code:=id-FIRST_NEW
	var layer:=floori(float(code)/STRIDE)
	var slot:=code%STRIDE
	var high:=layer>=LEVELS
	var idx:=layer%LEVELS
	if layer>=LEVELS*2 or idx>(up if high else down) or (not high and idx<9):return false
	if not cache.has(layer):cache[layer]=Twin.build(idx+1,high)
	var data:Dictionary=cache[layer]
	if slot>=PATROL:return slot-PATROL<data.homes.size()
	var width:int=data.rows[0].length()
	var y:=floori(float(slot)/width)
	return y<data.rows.size() and ORE.has(data.rows[y][slot%width])

func _claimable(id:int)->bool:
	if id>=FIRST_NEW:return _new_claim(id,98,98,{})
	if id>=EXTRA_BEAST:
		var n:=id-EXTRA_BEAST
		var i:=floori(float(n)/8)
		return i<Layers.HOMES.size() and n%8<Layers.HOMES[i].size()
	if id>=EXTRA_ID:
		var pos_id:=id-EXTRA_ID
		var i:=floori(float(pos_id)/AREA)
		if i>=Layers.MAPS.size():return false
		return ORE.has(Layers.MAPS[i][floori(float(pos_id%AREA)/WIDTH)][pos_id%WIDTH])
	if id>=MOB_ID: return id<MOB_ID+UPPER.size()*HOMES.size()
	var code:=id
	var stride:=15
	var area:=135
	if code>=EXTENSION_ID:
		code-=EXTENSION_ID
		stride=WIDTH
		area=AREA
	var level:=floori(float(code)/area)
	if level>=UPPER.size(): return false
	var y:=floori(float(code%area)/stride)
	var x:=code%stride
	if stride==WIDTH and x<15 and y<9: return false
	var cell:String=MAPS[level][y][x]
	return cell=="G" or ORE.has(cell)

func restore(data: Dictionary) -> bool:
	# JSON integers can decode as floats. Only claimable cells have valid IDs.
	if data.size() != 2+int(data.has("journal"))+int(data.has("routes")) or not _whole(data.get("day"), 4_000_000) or not (data.get("exhausted") is Array):
		return false
	var log_data:Variant=data.get("journal",[0,0])
	if not (log_data is Array) or log_data.size()!=2 or not _whole(log_data[0],MAPS.size()-1) or not _whole(log_data[1],511):return false
	if data.day==0 and (data.has("journal") or data.has("routes")):return false
	var routes:Variant=data.get("routes",[log_data[0],0,0])
	if not (routes is Array) or routes.size()!=3:return false
	if not _whole(routes[0],98) or not _whole(routes[1],98) or not _whole(routes[2],3):return false
	var down:=int(routes[0])
	var up:=int(routes[1])
	var peaks:=int(routes[2])
	if mini(down,8)!=int(log_data[0]) or ((peaks&1)!=0 and down<98) or ((peaks&2)!=0 and up<98):return false
	var cache:={}
	var spent:={}
	var claims: Array = data.exhausted
	if claims.size() > LEVELS*2*128 or (data.day == 0 and not claims.is_empty()):
		return false
	var next_claims: Array[int] = []
	for value in claims:
		if not _whole(value,FIRST_NEW+2*LEVELS*STRIDE-1):
			return false
		var id := int(value)
		if spent.has(id):return false
		if id>=FIRST_NEW:
			if not data.has("routes") or not _new_claim(id,down,up,cache):return false
		elif not _claimable(id):return false
		elif id>=EXTRA_ID:
			var depth:=3+(floori(float(id-EXTRA_BEAST)/8) if id>=EXTRA_BEAST else floori(float(id-EXTRA_ID)/AREA))
			if depth>int(log_data[0]):return false
		next_claims.append(id)
		spent[id]=true
	_spent=spent
	sky=false
	highest=up
	crowns=peaks
	deepest=down
	survey=int(log_data[1])
	day = int(data.day)
	_exhausted = next_claims
	_reset_battle()
	exited = true
	# Claim data never resets a bound player's health, including career bonuses.
	if _vitals==null: _unbound_hp=MAX_HP
	_enter_floor(0, "S")
	message = ""
	return true
