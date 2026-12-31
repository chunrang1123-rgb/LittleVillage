extends RefCounted
## Building permits and additional independent animals. The first animal of
## each species remains in GameState's original fields so old saves migrate
## losslessly. Absence of a permit implies a starter/legacy-owned building.
const SPECS := {
	"coop":{"label":"닭장","targets":[12,15,32,33],"capacity":4,"wood":4,"upgrade_wood":6},
	"cow":{"label":"우사","targets":[7],"capacity":3,"wood":6,"upgrade_wood":8},
	"grazing":{"label":"방목 축사","targets":[13,14,17],"capacity":4,"wood":6,"upgrade_wood":8},
	"rabbit":{"label":"토끼 축사","targets":[16],"capacity":3,"wood":4,"upgrade_wood":6},
	"pig":{"label":"돼지 축사","targets":[18],"capacity":3,"wood":6,"upgrade_wood":8},
}
const PRICES := {7:1200,12:300,13:700,14:650,15:400,16:500,17:950,18:850,32:500,33:650}
const NAMES := {7:"젖소",12:"토종닭",13:"양",14:"흑염소",15:"오리",16:"앙고라토끼",17:"알파카",18:"흑돼지",32:"오골계",33:"꿩"}

var levels: Dictionary = {}
var extras: Dictionary = {}

static func group_for(target: int) -> String:
	for id in SPECS:
		if target in SPECS[id].targets:
			return id
	return ""

func is_empty() -> bool:
	return levels.is_empty() and extras.is_empty()

func extra_count(target: int) -> int:
	return extras.get(str(target), []).size()

func members(target: int) -> Array:
	return extras.get(str(target), []).duplicate(true)

func add_member(target: int) -> void:
	var key := str(target)
	if not extras.has(key):
		extras[key] = []
	extras[key].append({"state":0,"timer":0.0})

func advance(delta: float) -> void:
	for group in extras.values():
		for entry in group:
			if entry.state == 1:
				entry.timer = maxf(0.0, float(entry.timer)-delta)
				if float(entry.timer) == 0.0:
					entry.state = 2

func snapshot() -> Dictionary:
	return {"levels":levels.duplicate(true), "extras":extras.duplicate(true)}

static func _whole(value: Variant, low: int, high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high and floorf(float(value)) == float(value)

func restore(data: Variant, baseline: Dictionary, maximums: Dictionary) -> bool:
	if not data is Dictionary or data.size() != 2 or not data.get("levels") is Dictionary or not data.get("extras") is Dictionary:
		return false
	var next_levels := {}
	var next_extras := {}
	for id in data.levels:
		if not SPECS.has(id) or not _whole(data.levels[id],1,2):
			return false
		next_levels[id] = int(data.levels[id])
	for key in data.extras:
		if not key is String or not key.is_valid_int():
			return false
		var target := int(key)
		if key != str(target) or not PRICES.has(target) or not bool(baseline.get(target,false)):
			return false
		var group: Variant = data.extras[key]
		if not group is Array or group.is_empty() or group.size() >= int(SPECS[group_for(target)].capacity)*2:
			return false
		var normalized: Array = []
		for entry in group:
			if not entry is Dictionary or entry.size() != 2 or not _whole(entry.get("state"),0,2):
				return false
			var timer: Variant = entry.get("timer")
			if not (timer is float or timer is int) or not is_finite(float(timer)) or float(timer) < 0.0 or float(timer) > float(maximums[target]):
				return false
			var state := int(entry.state)
			if (state == 1 and float(timer) <= 0.0) or (state != 1 and float(timer) != 0.0):
				return false
			normalized.append({"state":state,"timer":float(timer)})
		next_extras[key] = normalized
	for id in SPECS:
		var count := 0
		for target in SPECS[id].targets:
			count += int(bool(baseline.get(target,false)))
			count += next_extras.get(str(target),[]).size()
		var level := int(next_levels.get(id,1 if count > 0 else 0))
		if count > int(SPECS[id].capacity)*level:
			return false
	levels = next_levels
	extras = next_extras
	return true
