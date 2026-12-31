extends RefCounted
## Prototype mountain creek fishing. No equipment gate and no mandatory minigame:
## ordinary casts always use the same rules; optional timing skill increases odds.
## Game balance/habitats are fictional, not a guide to real fishing.
const MAX_ATTEMPTS := 3
const STAMINA_COST := 6
const MAX_DAY := 4_000_000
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
}
var _day := 0
var _attempts := 0
var _discovered: Array[String] = []
var _missed_only := false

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

static func available_fish(season: String, weather: String, minute: int) -> Array[String]:
	var result: Array[String] = []
	if minute < 0 or minute >= 1440:
		return result
	for id in FISH:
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

func _choose(pool: Array[String], day: int, slot: int, skill_success: bool, spirit_weight: int = 0) -> String:
	var weight_total := 0
	var weights: Array[int] = []
	for id in pool:
		var weight: int = FISH[id].weight
		if FISH[id].rare:
			weight *= 1+int(skill_success)+spirit_weight
		weights.append(weight)
		weight_total += weight
	var roll := _roll(day,slot,2,weight_total)
	for i in range(pool.size()):
		if roll < weights[i]:
			return pool[i]
		roll -= weights[i]
	return pool.back()

# Rendering may inspect the deterministic successful slot while the farm
# is paused. Inventory, stamina and attempt history still change only in attempt().
func preview_catch(farm) -> String:
	var day: int = farm.day
	var pool := available_fish(farm.season_name(),farm.weather_name(),farm.minute_of_day)
	if remaining(day) == 0 or pool.is_empty() or not farm.vitals.can_spend(STAMINA_COST):
		return ""
	var pet = farm.get("guardians")
	var bonus: int = pet.rare_weight_extra() if pet != null else 0
	return _choose(pool,day,MAX_ATTEMPTS-remaining(day),true,bonus)

func attempt(farm, skill_success: bool = false, outcome: int = 0) -> Dictionary:
	var day: int = farm.day
	if outcome not in [-1,0,1]:
		return _result(false,false,"","유효하지 않은 낚시 결과입니다.",day)
	if remaining(day) == 0:
		return _result(false,false,"","오늘의 낚시 횟수를 모두 사용했습니다.",day)
	var pool := available_fish(farm.season_name(),farm.weather_name(),farm.minute_of_day)
	if pool.is_empty():
		return _result(false,false,"","지금은 물고기가 활동하지 않는 시간입니다.",day)
	if not farm.vitals.can_spend(STAMINA_COST):
		return _result(false,false,"","낚시에 필요한 스태미너가 부족합니다.",day)
	var slot := MAX_ATTEMPTS - remaining(day)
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
	var item := _choose(pool,day,slot,skill_success or outcome == 1,spirit_weight) if caught else ""
	if caught and not farm.add_item(item,1):
		return _result(false,false,"","물고기를 넣을 보관함 공간이 부족합니다.",day)
	# Commit only after all validation and the inventory capacity check.
	farm.vitals.spend(STAMINA_COST)
	_day = day
	_attempts = slot+1
	if caught and not _discovered.has(item):
		_discovered.append(item)
	_missed_only = _discovered.is_empty()
	var message := "%s 1마리 낚았습니다!" % FISH[item].label if caught else "물고기가 미끼를 놓고 달아났습니다."
	if caught and farm.has_method("train_class"): farm.train_class("water",2)
	if caught and pet != null:
		var note: String = pet.record("cheongryong",day)
		if not note.is_empty():
			message += " · "+note
	return _result(true,caught,item,message,day)

func snapshot() -> Dictionary:
	var data := {"day":_day,"attempts":_attempts,"discovered":_discovered.duplicate()}
	if _missed_only:
		data["missed_only"] = true
	return data

static func _whole(value: Variant, minimum: int, maximum: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= minimum and float(value) <= maximum and floorf(float(value)) == float(value)

func restore(data: Variant, max_day: int = MAX_DAY) -> bool:
	if not data is Dictionary:
		return false
	var missed: bool = data.has("missed_only")
	if missed and (typeof(data["missed_only"]) != TYPE_BOOL or not data["missed_only"]):
		return false
	if data.size() != 3+int(missed) or not _whole(data.get("day"),0,mini(MAX_DAY,max_day)) or not _whole(data.get("attempts"),0,MAX_ATTEMPTS):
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
		if day == 0 or not found.is_empty():
			return false
	elif (day == 0) != found.is_empty():
		return false
	if day > 0 and found.size() > (day - 1)*MAX_ATTEMPTS+attempts:
		return false
	_day = day
	_attempts = attempts
	_discovered = found
	_missed_only = missed
	return true
