extends RefCounted
## Casts, nets and pots use the same seasonal habitats and a shared field guide.
## Game balance/habitats are fictional, not a guide to real fishing.
const Lengths=preload("res://scripts/fish_lengths.gd")
var logbook:=Lengths.new()
const SHOAL_GOLD := 7
# Only the live admission can claim a golden fish. Save files have no
# active admission and a new ticket always has a new serial number.
var _gold_ticket := -1
const MAX_ATTEMPTS := 3
const STAMINA_COST := 6
const MAX_DAY := 4_000_000
const RIG_NAMES := {"gyeonji":"여울 견지낚시","float":"민물 찌낚시","pole":"민물 대낚시",
	"sea_float":"바다 릴찌낚시","surf":"바다 원투낚시","boat_jig":"선상 고패질","rock_float":"갯바위 흘림","lure":"루어낚시"}
const RIGS := {"river":["float","gyeonji","lure"],"fishery":["pole","float","lure"],"creek":["float","gyeonji"],"reservoir":["pole","float","lure"],
	"coast":["sea_float","surf","lure"],"boat":["boat_jig","sea_float","lure"],
	"rocks":["rock_float","surf","lure"],"island":["rock_float","sea_float"],"pond":["pole","float"]}
const PREFERRED := {
	"boat_jig":["fish_yellowtail"],"rock_float":["fish_knifejaw","fish_moonfin"],
	"lure":["fish_mandarin","fish_rockfish","fish_blue_spot","fish_yellowtail"],
	"gyeonji":["fish_pale_chub","fish_dark_chub","fish_mountain_trout","fish_shiner","fish_gudgeon"],
	"pole":["fish_minnow","fish_crucian","fish_carp"],
	"float":["fish_catfish","fish_mandarin"],
	"sea_float":["fish_mackerel","fish_black_porgy","fish_red_bream","fish_star"],
	"surf":["fish_rockfish","fish_flounder"]
}
const SITE_NAMES := {"creek":"계곡","reservoir":"저수지","coast":"바닷가"}
const SPOTS:={"river":"솔내강","fishery":"산울 낚시터","creek":"계곡","reservoir":"저수지","coast":"방파제","boat":"배낚시","rocks":"갯바위","island":"달숨섬"}
const ROD_NAMES:=["기본","탄소","명인"]
const UPGRADE:=[1800,5800]
const SINCE:=[8,29]
const BAIT_PRICE:=15 # Three premium casts, including lure coating.
var rod_grade:=1
var bait:=0
var use_bait:=false
const KIND_NAMES := {"net":"그물","pot":"통발"}
const HOURS := {"net":3,"pot":6}
const COST := {"net":5,"pot":4}
const FISH := {
	"fish_minnow": {"label":"버들치", "price":90, "weight":55, "rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"], "weather":["Clear","Rain","Wind","Snow"], "hours":[[360,1200],[1200,120]]},
	"fish_pale_chub": {"label":"피라미", "price":120, "weight":32, "rare":false,
		"seasons":["Spring","Summer"], "weather":["Clear","Rain"], "hours":[[360,1080]]},
	"fish_dark_chub": {"label":"갈겨니", "price":145, "weight":28, "rare":false,
		"seasons":["Summer","Autumn"], "weather":["Clear","Wind"], "hours":[[480,1140]]},
	"fish_shiner": {"label":"쉬리", "price":230, "weight":13, "rare":true,
		"seasons":["Spring","Autumn"], "weather":["Clear"], "hours":[[360,600],[960,1140]]},
	"fish_gudgeon": {"label":"참마자", "price":260, "weight":12, "rare":true,
		"seasons":["Spring","Summer","Autumn"], "weather":["Rain"], "hours":[[360,600],[960,1320]]},
	"fish_mountain_trout": {"label":"산천어", "price":320, "weight":10, "rare":true,
		"seasons":["Winter"], "weather":["Clear","Snow"], "hours":[[360,600],[960,1200]]},
	"fish_crucian": {"label":"붕어", "site":"reservoir","price":115, "weight":52, "rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"], "weather":["Clear","Rain","Wind","Snow"], "hours":[[360,120]]},
	"fish_carp": {"label":"잉어", "site":"reservoir","price":180, "weight":32, "rare":false,
		"seasons":["Spring","Summer","Autumn"], "weather":["Clear","Rain","Wind"], "hours":[[360,1260]]},
	"fish_catfish": {"label":"메기", "site":"reservoir","price":245, "weight":19, "rare":true,
		"seasons":["Spring","Summer","Autumn"], "weather":["Clear","Rain","Wind"], "hours":[[1080,120]]},
	"fish_mandarin": {"label":"쏘가리", "site":"reservoir","price":355, "weight":11, "rare":true,
		"seasons":["Spring","Summer","Autumn"], "weather":["Clear","Wind"], "hours":[[360,540],[1020,1200]]},
	"fish_mackerel": {"label":"고등어", "site":"coast","price":135, "weight":44, "rare":false,
		"seasons":["Spring","Summer","Autumn"], "weather":["Clear","Rain","Wind"], "hours":[[360,1200]]},
	"fish_rockfish": {"label":"우럭", "site":"coast","price":165, "weight":35, "rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"], "weather":["Clear","Rain","Wind","Snow"], "hours":[[360,120]]},
	"fish_flounder": {"label":"광어", "site":"coast","price":265, "weight":17, "rare":true,
		"seasons":["Spring","Summer","Autumn","Winter"], "weather":["Clear","Wind","Snow"], "hours":[[360,1080]]},
	"fish_black_porgy": {"label":"감성돔", "site":"coast","price":380, "weight":10, "rare":true,
		"seasons":["Spring","Autumn","Winter"], "weather":["Clear","Wind","Snow"], "hours":[[360,600],[960,1260]]},
	"fish_red_bream":{"label":"참돔","site":"boat","price":310,"weight":50,"rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
	"fish_yellowtail":{"label":"방어","site":"boat","price":485,"weight":14,"rare":true,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
	"fish_knifejaw":{"label":"돌돔","site":"rocks","price":375,"weight":36,"rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
	"fish_blue_spot":{"label":"푸른별돔","site":"rocks","price":595,"weight":8,"rare":true,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
	"fish_moonfin":{"label":"달비늘치","site":"island","price":790,"weight":45,"rare":false,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
	"fish_star":{"label":"별꽃비단어","site":"island","price":1550,"weight":11,"rare":true,
		"seasons":["Spring","Summer","Autumn","Winter"],"weather":["Clear","Rain","Wind","Snow"],"hours":[[360,120]]},
}
var _day := 0
var _attempts := 0
var _discovered: Array[String] = []
var _missed_only := false
var _gear := {}

static func island_day(day:int)->bool:
	return day>0 and posmod(day-1,28)+1 in [7,21]

func upgrade(farm)->String:
	if rod_grade>=3: return "명인 채비를 갖췄어요."
	var fee:int=UPGRADE[rod_grade-1]
	if farm.day<SINCE[rod_grade-1]: return "정착 %d일째부터 주문할 수 있어요."%SINCE[rod_grade-1]
	if farm.coins<fee: return "채비를 바꿀 돈이 부족해요."
	farm.coins-=fee
	rod_grade+=1
	return "%s 낚싯대로 교체했어요. 입질이 길고 귀한 고기가 더 자주 물어요."%ROD_NAMES[rod_grade-1]

func buy_bait(farm)->String:
	if farm.coins<BAIT_PRICE: return "고급 미끼 세 개에 %d원이 필요해요."%BAIT_PRICE
	if bait>96: return "고급 미끼는 99개까지 들 수 있어요."
	farm.coins-=BAIT_PRICE
	bait+=3
	use_bait=true
	return "고급 미끼 3개 구매  ·  −%d원  ·  고급 미끼 사용 중"%BAIT_PRICE

func toggle_bait()->String:
	if bait==0: return "고급 미끼가 없어 기본 미끼를 사용해요."
	use_bait=not use_bait
	return "고급 미끼를 달았어요." if use_bait else "기본 미끼를 달았어요."

func _active_pool(farm,site:String)->Array[String]:
	var pool:=available_fish(farm.season_name(),farm.weather_name(),farm.minute_of_day,site)
	if site=="island" and not island_day(farm.day): pool.clear()
	if rod_grade<2 or not use_bait: pool.erase("fish_star")
	return pool

static func rigs(site: String) -> Array:
	return RIGS.get(site,[]).duplicate()

static func habitat(id: String) -> String:
	return FISH[id].get("site","creek") if FISH.has(id) else ""

func discovered() -> Array[String]:
	return _discovered.duplicate()

func remaining(day: int) -> int:
	if day < 1 or day > MAX_DAY or day < _day:
		return 0
	return MAX_ATTEMPTS - _attempts if day == _day else MAX_ATTEMPTS

static func _in_hours(minute: int, bounds: Array) -> bool:
	# Start inclusive; end exclusive. Late evening ranges may wrap midnight.
	for interval in bounds:
		var start: int = interval[0]
		var end: int = interval[1]
		if start < end and minute >= start and minute < end:
			return true
		if start > end and (minute >= start or minute < end):
			return true
	return false

static func available_fish(season: String, weather: String, minute: int, site: String = "creek") -> Array[String]:
	var result: Array[String] = []
	if minute < 0 or minute >= 1440:
		return result
	if site=="fishery":site="reservoir"
	if site=="river":
		result=available_fish(season,weather,minute,"creek")
		result.append_array(available_fish(season,weather,minute,"reservoir"))
		return result
	# The farm pond is fed by the creek. No sea or reservoir species spawn here.
	if site == "pond":
		site = "creek"
	for id in FISH:
		if habitat(id) != site:
			continue
		var spec: Dictionary = FISH[id]
		if season in spec.seasons and weather in spec.weather and _in_hours(minute,spec.hours):
			result.append(id)
	return result

func _result(ok: bool, caught: bool, item: String, message: String, day: int) -> Dictionary:
	return {"ok":ok,"caught":caught,"item":item,"message":message,"remaining":remaining(day)}

# No runtime RNG state: a slot is stable across reload, invalid actions
# and capacity failures. Choice may legitimately vary with time/weather.
static func _roll(day: int, slot: int, salt: int, modulus: int) -> int:
	var mixed := (day * 104729 + slot * 8191 + salt * 131071) ^ (day << 8) ^ (slot << 13)
	return posmod(mixed, modulus)

func _choose(pool: Array[String], day: int, slot: int, skill_success: bool, spirit_weight: int = 0, rig: String = "") -> String:
	var weight_total := 0
	var rare_total := 0
	var weights: Array[int] = []
	for id in pool:
		var weight: int = FISH[id].weight
		if id in PREFERRED.get(rig,[]):
			weight *= 3
		if FISH[id].rare:rare_total+=weight
		weights.append(weight)
		weight_total += weight
	var bonus:=1+int(skill_success)+spirit_weight
	if rig in RIG_NAMES:
		# Compare the same percentile to the changing rare threshold. Rolling
		# modulo the upgraded weight could turn a rare bite into a common one.
		# The within-tier species draw is independent of equipment quality.
		bonus+=rod_grade-1
		# On the island, premium bait already unlocks an exclusive species.
		if use_bait:bonus+=2 if pool.has("fish_moonfin") else 4
		var common:=weight_total-rare_total
		var percentile:=(_roll(day,slot,2,65521)*48271)%65521
		var rare:=percentile*(common+rare_total*bonus)<65521*rare_total*bonus
		var pick:=_roll(day,slot,3,rare_total if rare else common)
		for i in pool.size():
			if FISH[pool[i]].rare!=rare:continue
			if pick<weights[i]:return pool[i]
			pick-=weights[i]
	# Preserve the previous catch table for nets and pots already soaking.
	var roll := _roll(day,slot,2,weight_total+rare_total*(bonus-1))
	for i in range(pool.size()):
		var w:=weights[i]*(bonus if FISH[pool[i]].rare else 1)
		if roll < w:
			return pool[i]
		roll -= w
	return pool.back()

# Rendering may inspect the deterministic successful slot while the farm
# is paused. Inventory, stamina and attempt history still change only in attempt().
func length_for(farm,site:String,species:String,booking:=false)->int:
	var ticket:bool=booking or logbook.spot==site
	var n:=41+logbook.paid_casts if ticket else MAX_ATTEMPTS-remaining(farm.day)
	return Lengths.measure(species,farm.day,n,rod_grade,use_bait,ticket)

func preview_catch(farm, site: String = "creek", rig: String = "",booking:=false) -> String:
	var day: int = farm.day
	if not RIGS.has(site) or (rig != "" and rig not in RIGS[site]):
		return ""
	var pool := _active_pool(farm,site)
	var ticket:bool=booking or logbook.spot==site
	if (not ticket and remaining(day)==0) or pool.is_empty() or not farm.vitals.can_spend(3 if ticket else STAMINA_COST):
		return ""
	var pet = farm.get("guardians")
	var bonus: int = pet.rare_weight_extra() if pet != null else 0
	return _choose(pool,day,41+logbook.paid_casts if ticket else MAX_ATTEMPTS-remaining(day),true,bonus+int(ticket)*2,rig if rig != "" else RIGS[site][0])

func gold_open() -> bool:
	# The scene controls the timed sighting. A hooked fish may still be
	# landed after it stops appearing to anglers preparing a new cast.
	return logbook.spot == "fishery" and logbook.tickets != _gold_ticket

func shoal(farm, rig: String) -> Array:
	if rig not in RIGS.fishery: return []
	var pool := _active_pool(farm,"fishery")
	if pool.is_empty(): return []
	# Before the first cast preview the ticket the player would buy. Use a
	# separate seed for the visitor so reeling another fish cannot resize it.
	var serial := logbook.tickets + int(logbook.spot != "fishery")
	var seed_slot := 41 + serial * 4093
	var pet = farm.get("guardians")
	var bonus: int = pet.rare_weight_extra() if pet != null else 0
	var fish: Array = []
	var common: Array[String] = []
	for id in pool:
		if not FISH[id].rare: common.append(id)
	for i in SHOAL_GOLD:
		var slot := seed_slot + logbook.paid_casts * SHOAL_GOLD + i
		var id: String
		# Keep at least one of each common species. Additional fish use the
		# same paid-water weights, gear and guardian bonuses as a normal cast.
		if i < common.size(): id = common[i]
		else: id = _choose(pool,farm.day,slot,true,bonus+2,rig)
		var mm := Lengths.measure(id,farm.day,slot,rod_grade,use_bait,true)
		fish.append({"id":id,"mm":mm,"gold":false})
	var visitor := "fish_carp" if "fish_carp" in pool else ("fish_catfish" if "fish_catfish" in pool else pool[0])
	var maximum: int = Lengths.SCALE[visitor][2]
	var sample := Lengths.measure(visitor,farm.day,seed_slot+101,rod_grade,use_bait,true)
	var size_mm := ceili(lerpf(maximum*0.82,maximum,float(sample)/maximum))
	fish.append({"id":visitor,"mm":size_mm,"gold":true})
	return fish

func attempt(farm, skill_success: bool = false, outcome: int = 0, site: String = "creek", rig: String = "", shoal_index: int = -1) -> Dictionary:
	var day: int = farm.day
	if not RIGS.has(site) or (rig != "" and rig not in RIGS[site]):
		return _result(false,false,"","이 물가에 맞는 채비를 골라 주세요.",day)
	if outcome not in [-1,0,1]:
		return _result(false,false,"","유효하지 않은 낚시 결과입니다.",day)
	var ticket:bool=site==logbook.spot
	if shoal_index != -1:
		if not ticket or site != "fishery" or rig not in RIGS.fishery or outcome == 0 or shoal_index < 0 or shoal_index > SHOAL_GOLD:
			return _result(false,false,"","낚시터에서 노릴 물고기를 다시 골라 주세요.",day)
		if shoal_index == SHOAL_GOLD and not gold_open():
			return _result(false,false,"","이번 입장권으로는 이미 황금 대물을 낚았어요.",day)
	if not ticket and remaining(day) == 0:
		return _result(false,false,"","오늘의 낚시 횟수를 모두 사용했습니다.",day)
	var pool := _active_pool(farm,site)
	if pool.is_empty():
		return _result(false,false,"","지금은 물고기가 활동하지 않는 시간입니다.",day)
	if not farm.vitals.can_spend(3 if ticket else STAMINA_COST):
		return _result(false,false,"","낚시에 필요한 스태미너가 부족합니다.",day)
	var slot := 41+logbook.paid_casts if ticket else MAX_ATTEMPTS-remaining(day)
	# First legal cast of each day is guaranteed a bite, so quiet play remains
	# profitable. Further casts can miss; rain and optional timing skill help.
	var chance: int = {"Clear":75,"Rain":85,"Wind":65,"Snow":70}.get(farm.weather_name(),65)
	if skill_success:
		chance = mini(95,chance+20)
	var pet = farm.get("guardians")
	var spirit_chance: int = pet.fishing_chance() if pet != null else 0
	var spirit_weight: int = pet.rare_weight_extra() if pet != null else 0
	chance = mini(100,chance+spirit_chance)
	var caught := outcome == 1 or (outcome == 0 and (slot == 0 or _roll(day,slot,1,100) < chance))
	var item := ""
	var mm := 0
	if caught and shoal_index >= 0:
		var target: Dictionary = shoal(farm,rig)[shoal_index]
		item = target.id
		mm = target.mm
	elif caught:
		item = _choose(pool,day,slot,skill_success or outcome == 1,spirit_weight+int(ticket)*2,rig if rig != "" else RIGS[site][0])
		mm = length_for(farm,site,item)
	var released:=caught and Lengths.release(item,mm)
	if caught and not released and not farm.add_item(item,1):
		return _result(false,false,"","물고기를 넣을 보관함 공간이 부족합니다.",day)
	# Commit only after all validation and the inventory capacity check.
	if caught and shoal_index == SHOAL_GOLD: _gold_ticket = logbook.tickets
	farm.vitals.spend(3 if ticket else STAMINA_COST)
	if use_bait:
		bait-=1
		use_bait=bait>0
	if ticket:logbook.settle(site,caught and not released,mm)
	else:
		_day = day
		_attempts = slot+1
	if caught and not _discovered.has(item):
		_discovered.append(item)
	_missed_only = _discovered.is_empty() and _day!=0
	var message := "%s 1마리 낚았습니다!" % FISH[item].label if caught else "물고기가 미끼를 놓고 달아났습니다."
	if caught:message=FISH[item].label+"   "+logbook.note(item,mm)
	if caught and farm.has_method("train_class"): farm.train_class("water",2)
	if caught and pet != null:
		var note: String = pet.record("cheongryong",day)
		if not note.is_empty():
			message += " · "+note
	var result:=_result(true,caught,item,message,day)
	result.mm=mm
	result.released=released
	return result

# A farm day starts at 06:00. Count the hours skipped during sleep as well.
static func _stamp(day: int, minute: int) -> int:
	return (day-1)*1440 + posmod(minute-360,1440)

func status(farm, kind: String) -> Dictionary:
	var entry: Dictionary = _gear.get(kind,{})
	var site: String = entry.get("site","")
	var row := {"site":site,"remaining":0,"ready":false,"can_place":false,"reason":""}
	var now := _stamp(farm.day,farm.minute_of_day)
	if not KIND_NAMES.has(kind):
		row.reason = "어구를 다시 골라 주세요."
	elif not site.is_empty():
		row.remaining = maxi(0,_stamp(entry.day,entry.minute)+60*HOURS[kind]-now)
		row.ready = row.remaining == 0
		row.reason = "%s에 놓은 %s부터 거두세요." % [SITE_NAMES[site], KIND_NAMES[kind]]
	elif farm.day < 1 or farm.day > MAX_DAY or farm.minute_of_day < 0 or farm.minute_of_day >= 1440 or now%1440 >= 1200:
		row.reason = "지금은 어구를 놓을 수 없어요."
	elif int(entry.get("day",0)) >= farm.day:
		row.reason = "오늘 쓴 %s은 내일 다시 놓을 수 있어요." % KIND_NAMES[kind]
	elif farm.day == MAX_DAY and now%1440 + 60*HOURS[kind] >= 1200:
		row.reason = "마지막 날이라 거둘 시간이 부족해요."
	elif not farm.vitals.can_spend(COST[kind]):
		row.reason = "필요한 기력은 %d입니다." % COST[kind]
	else:
		row.can_place = true
	return row

func deploy(farm, site: String, kind: String) -> Dictionary:
	if not SITE_NAMES.has(site):
		return {"ok":false,"message":"계곡, 저수지, 바닷가에서 어구를 놓을 수 있어요."}
	var row := status(farm,kind)
	if not row.can_place:
		return {"ok":false,"message":row.reason}
	var count: int = _gear.get(kind,{}).get("hauls",0)
	farm.vitals.spend(COST[kind])
	_gear[kind] = {"site":site,"day":farm.day,"minute":farm.minute_of_day,"hauls":count}
	return {"ok":true,"message":"%s에 %s을 놓았어요. %d시간 뒤에 거두세요." % [SITE_NAMES[site],KIND_NAMES[kind], HOURS[kind]]}

# Recreate the pool at placement, not collection. Waiting an extra season, saving
# and loading, or freeing inventory space cannot roll a different catch.
func _haul_items(farm, entry: Dictionary, kind: String) -> Dictionary:
	var day: int = entry.day
	var season: String = farm.SEASONS[farm._season_for_day(day)]
	var pool := available_fish(season,farm.weather_for_day(day),entry.minute,entry.site)
	var result := {}
	var net := kind == "net"
	if net:
		# A net brings back schools of common fish. Pots favor scarcer catches.
		for id in pool.duplicate():
			if FISH[id].rare:
				pool.erase(id)
	if pool.is_empty():
		return result
	var count := (2 if net else 1) + int(_roll(day,0,7 if net else 11,5) == 0)
	for i in count:
		var item := _choose(pool,day,10+i if net else 20+i,false,0 if net else 5)
		result[item] = int(result.get(item,0))+1
	return result

func haul(farm, site: String, kind: String) -> Dictionary:
	var row := status(farm,kind)
	if row.site == "":
		return {"ok":false,"message":"거둘 어구가 없어요."}
	if site != row.site:
		return {"ok":false,"message":row.reason}
	if not row.ready:
		return {"ok":false,"message":"아직 %d분 더 기다려야 해요." % row.remaining}
	var entry: Dictionary = _gear[kind]
	var raw:=_haul_items(farm,entry,kind)
	var items:={}
	var measured:=[]
	var released:=0
	for id in raw:
		for j in raw[id]:
			var mm:=Lengths.measure(id,entry.day,(10 if kind=="net" else 20)+measured.size())
			measured.append([id,mm])
			if Lengths.release(id,mm):released+=1
			else:items[id]=int(items.get(id,0))+1
	if raw.is_empty() or (not items.is_empty() and not farm._exchange({},items)):
		return {"ok":false,"message":"가방에 자리를 비우고 다시 거두세요."}
	entry.site = ""
	entry.hauls += 1
	var names: Array[String] = []
	for row_ in measured:
		logbook.note(row_[0],row_[1])
		if row_[0] not in _discovered:_discovered.append(row_[0])
	if released:names.append("어린 물고기 %d마리 방류"%released)
	for id in items:
		if not _discovered.has(id):
			_discovered.append(id)
		names.append("%s %d마리" % [FISH[id].label,items[id]])
	_missed_only = false
	var message := "%s 회수 · %s" % [KIND_NAMES[kind], ", ".join(names)]
	if farm.train_class("water",1) > 0:
		message += " · 물생활 +1"
	return {"ok":true,"items":items,"message":message}

func snapshot() -> Dictionary:
	var data := {"day":_day,"attempts":_attempts,"discovered":_discovered.duplicate()}
	if not logbook.snapshot().is_empty():data["lengths"]=logbook.snapshot()
	if rod_grade!=1 or bait>0: data["tackle"]=[rod_grade,bait,use_bait]
	if _missed_only:
		data["missed_only"] = true
	if not _gear.is_empty():
		data["gear"] = _gear.duplicate(true)
	return data

static func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= minimum and float(value) <= maximum and floorf(float(value)) == float(value)

func restore(data: Variant, max_day: int = MAX_DAY, current_minute: Variant = 119) -> bool:
	if not data is Dictionary:
		return false
	var logs:=Lengths.new()
	if data.has("lengths") and not logs.restore(data.lengths,max_day):return false
	var gear := {}
	var hauls := 0
	var haul_capacity := 0
	if data.has("gear"):
		if not _whole(current_minute,0,1439) or not data.gear is Dictionary or data.gear.is_empty() or data.gear.size() > KIND_NAMES.size():
			return false
		var now := _stamp(max_day,int(current_minute))
		for kind in data.gear:
			var row: Variant = data.gear[kind]
			if not kind is String or not KIND_NAMES.has(kind) or not row is Dictionary or row.size() != 4:
				return false
			if not row.get("site") is String or (row.site != "" and not SITE_NAMES.has(row.site)):
				return false
			if not _whole(row.get("day"),1,mini(max_day,MAX_DAY)) or not _whole(row.get("minute"),0,1439):
				return false
			var placed := _stamp(int(row.day),int(row.minute))
			var finish := placed + 60*int(HOURS[kind])
			if placed%1440 >= 1200 or placed > now or finish > _stamp(MAX_DAY,119):
				return false
			var active: bool = row.site != ""
			if not _whole(row.get("hauls"),0 if active else 1,int(row.day)-int(active)) or (not active and finish > now):
				return false
			hauls += int(row.hauls)
			haul_capacity += int(row.hauls)*(3 if kind == "net" else 2)
			gear[kind] = {"site":row.site,"day":int(row.day),"minute":int(row.minute),"hauls":int(row.hauls)}
	var tackle=data.get("tackle",[1,0,false])
	if not tackle is Array or tackle.size()!=3 or not _whole(tackle[0],1,3) or not _whole(tackle[1],0,99) or typeof(tackle[2])!=TYPE_BOOL or (tackle[1]==0 and tackle[2]): return false
	if int(tackle[0])>1 and max_day<SINCE[int(tackle[0])-2]: return false
	var missed: bool = data.has("missed_only")
	if missed and (typeof(data["missed_only"]) != TYPE_BOOL or not data["missed_only"]):
		return false
	if data.size() != 3+int(missed)+int(data.has("lengths"))+int(data.has("gear"))+int(data.has("tackle")) or not _whole(data.get("day"),0,mini(MAX_DAY,max_day)) or not _whole(data.get("attempts"),0,MAX_ATTEMPTS):
		return false
	var day := int(data.day)
	var attempts := int(data.attempts)
	if (day == 0) != (attempts == 0) or not data.get("discovered") is Array or data.discovered.size() > FISH.size():
		return false
	var found: Array[String] = []
	for id in data.discovered:
		if not id is String or not FISH.has(id) or found.has(id):
			return false
		found.append(id)
	if missed:
		if day == 0 or not found.is_empty() or hauls > 0:
			return false
	elif (day == 0 and hauls == 0 and logs.records.is_empty()) != found.is_empty():
		return false
	var casts := (day-1)*MAX_ATTEMPTS+attempts if day > 0 else 0
	for species in logs.records:
		if species not in found:return false
	if logs.freed>casts+haul_capacity+logs.paid_casts:return false
	if found.size() > casts+haul_capacity+logs.paid_casts:
		return false
	logbook=logs
	_gold_ticket = -1
	rod_grade=int(tackle[0])
	bait=int(tackle[1])
	use_bait=tackle[2]
	_gear = gear
	_day = day
	_attempts = attempts
	_discovered = found
	_missed_only = missed
	return true
