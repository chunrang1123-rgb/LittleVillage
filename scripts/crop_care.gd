extends RefCounted
## Extra harvest opportunity from daily moisture and weather. This provisional
## layer never destroys a basic crop or changes the existing growth timer.
## A tracked crop gets at most one care credit per lifestyle day. The natural
## outcome is fixed at maturity, not when the player finally harvests.

const MAX_CARE_DAYS := 8
var plots: Array[Dictionary] = []

func _init(count: int = 12) -> void:
	for i in range(count):
		plots.append(_empty())

static func _empty() -> Dictionary:
	return {"start":0, "last":0, "count":0, "ripe":0}

func begin(plot: int, day: int) -> void:
	plots[plot] = {"start":day, "last":0, "count":0, "ripe":0}

func clear(plot: int) -> void:
	plots[plot] = _empty()

func tracked(plot: int) -> bool:
	return plots[plot].start > 0

func needs_water(plot: int, day: int) -> bool:
	var p: Dictionary = plots[plot]
	return p.start > 0 and p.ripe == 0 and day >= p.start and p.last < day

func water(plot: int, day: int) -> bool:
	if not needs_water(plot, day):
		return false
	var p: Dictionary = plots[plot]
	p.last = day
	p.count = mini(MAX_CARE_DAYS, int(p.count) + 1)
	return true

func finish(plot: int, day: int) -> void:
	if tracked(plot) and plots[plot].ripe == 0:
		plots[plot].ripe = day

static func target_days(grow_days: int) -> int:
	return clampi(ceili(grow_days * 0.75), 2, MAX_CARE_DAYS)

func bonus(plot: int, grow_days: int, weather: String) -> int:
	var p: Dictionary = plots[plot]
	if p.ripe == 0 or p.count < target_days(grow_days):
		return 0
	# Fixed per planting and plot; no reroll by waiting or reloading.
	var chance: int = {"Clear":85,"Rain":70,"Wind":55,"Snow":45}.get(weather,65)
	var roll := posmod(int(p.start) * 7919 + plot * 3571 + int(p.ripe) * 101, 100)
	return 1 if roll < chance else 0

func snapshot() -> Array:
	return plots.duplicate(true)

static func _whole(v: Variant, low: int, high: int) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and float(v) == floorf(float(v)) and v >= low and v <= high

func restore(data: Variant, day: int, states: Array[int]) -> bool:
	if not data is Array or data.size() != plots.size() or states.size() != plots.size():
		return false
	var next: Array[Dictionary] = []
	for i in range(plots.size()):
		var p: Variant = data[i]
		if not p is Dictionary or p.size() != (5 if p.has("hand") else 4) or not _whole(p.get("start"),0,day) or not _whole(p.get("last"),0,day) or not _whole(p.get("count"),0,MAX_CARE_DAYS) or not _whole(p.get("ripe"),0,day):
			return false
		var start := int(p.start)
		var last := int(p.last)
		var count := int(p.count)
		var ripe := int(p.ripe)
		if start == 0:
			if last != 0 or count != 0 or ripe != 0:
				return false
		else:
			# CropState EMPTY=0, PLANTED=1, WATERED=2, RIPE=3.
			if states[i] == 0 or (states[i] == 3) != (ripe > 0):
				return false
			if states[i] == 1 and (count != 0 or last != 0):
				return false
			if states[i] >= 2 and (count < 1 or last < start):
				return false
			if (count > 0 and count > last - start + 1) or (ripe > 0 and (ripe < start or last > ripe)):
				return false
		var row:={"start":start,"last":last,"count":count,"ripe":ripe}
		if p.has("hand"):
			if start==0 or not _whole(p.hand,1,32+18*mini(count,2)):return false
			row.hand=int(p.hand)
		next.append(row)
	plots = next
	return true
