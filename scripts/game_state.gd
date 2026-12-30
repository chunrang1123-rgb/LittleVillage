extends RefCounted
## Persistent, presentation-independent game state for the first farm prototype.
## Mutations belong here, not in the map, so a future network authority can own them.

const PLOT_COUNT := 4
const GROW_SECONDS := 5.0
const SEED_PRICE := 8
const CROP_PRICE := 16
const MINUTES_PER_DAY := 1440
const GAME_MINUTES_PER_SECOND := 10.0
const MAX_COINS := 1_000_000_000
const MAX_ITEM_COUNT := 1_000_000
const MAX_ITEM_TYPES := 128
const MAX_DAY := 1_000_000
const SEED_ID := "carrot_seed"
const CROP_ID := "carrot"

enum CropState { EMPTY, PLANTED, WATERED, RIPE }

var coins: int = 16
var crop_states: Array[int] = [CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY]
var crop_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]
var day: int = 1
var minute_of_day: int = 360
var _clock_fraction: float = 0.0
var _inventory: Dictionary = {SEED_ID: 4}

var seeds: int:
	get:
		return item_count(SEED_ID)

var carrots: int:
	get:
		return item_count(CROP_ID)

func item_count(id: String) -> int:
	return int(_inventory.get(id, 0))

func _valid_item_id(id: String) -> bool:
	return not id.is_empty() and id.length() <= 64 and id == id.strip_edges()

func add_item(id: String, amount: int) -> bool:
	if not _valid_item_id(id) or amount <= 0 or amount > MAX_ITEM_COUNT:
		return false
	var old_count := item_count(id)
	if old_count > MAX_ITEM_COUNT - amount:
		return false
	if not _inventory.has(id) and _inventory.size() >= MAX_ITEM_TYPES:
		return false
	_inventory[id] = old_count + amount
	return true

func remove_item(id: String, amount: int) -> bool:
	if amount <= 0 or amount > item_count(id):
		return false
	var remaining := item_count(id) - amount
	if remaining == 0:
		_inventory.erase(id)
	else:
		_inventory[id] = remaining
	return true

func perform_action(target: int) -> String:
	# 0..3 plots, 4 seed stall, 5 sales basket.
	if target < 0 or target > 5:
		return "Walk to a garden bed or the market crates."
	if target == 4:
		if coins < SEED_PRICE:
			return "Not enough coins for seeds."
		if not add_item(SEED_ID, 1):
			return "Seed inventory is full."
		coins -= SEED_PRICE
		return "Bought 1 carrot seed."
	if target == 5:
		var count := carrots
		if count == 0:
			return "Harvest a carrot before selling."
		var earned := count * CROP_PRICE
		if coins > MAX_COINS - earned:
			return "Coin limit reached."
		remove_item(CROP_ID, count)
		coins += earned
		return "Sold harvest! +" + str(earned) + " coins."
	match crop_states[target]:
		CropState.EMPTY:
			if not remove_item(SEED_ID, 1):
				return "Buy seeds at the green crate."
			crop_states[target] = CropState.PLANTED
			return "Seed planted. Press E to water it."
		CropState.PLANTED:
			crop_states[target] = CropState.WATERED
			crop_timers[target] = GROW_SECONDS
			return "Watered! Come back in 5 seconds."
		CropState.WATERED:
			return "Growing. Give it a moment."
		CropState.RIPE:
			if not add_item(CROP_ID, 1):
				return "Harvest inventory is full."
			crop_states[target] = CropState.EMPTY
			crop_timers[target] = 0.0
			return "Carrot harvested! Sell at the orange crate."
	return "Invalid crop state."

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	for i in range(PLOT_COUNT):
		if crop_states[i] == CropState.WATERED:
			crop_timers[i] = maxf(0.0, crop_timers[i] - delta)
			if crop_timers[i] <= 0.0:
				crop_states[i] = CropState.RIPE
	# Clamp very large time jumps before converting to int, to avoid overflow.
	var bounded_delta := minf(delta, float(MAX_DAY * MINUTES_PER_DAY) / GAME_MINUTES_PER_SECOND)
	var elapsed := bounded_delta * GAME_MINUTES_PER_SECOND + _clock_fraction
	var whole_minutes := floori(elapsed)
	var absolute_minutes := (day - 1) * MINUTES_PER_DAY + minute_of_day
	var last_minute := MAX_DAY * MINUTES_PER_DAY - 1
	absolute_minutes = mini(absolute_minutes + whole_minutes, last_minute)
	_clock_fraction = elapsed - float(whole_minutes) if absolute_minutes < last_minute else 0.0
	day = floori(float(absolute_minutes) / float(MINUTES_PER_DAY)) + 1
	minute_of_day = absolute_minutes % MINUTES_PER_DAY

func time_text() -> String:
	return "D%d %02d:%02d" % [day, floori(float(minute_of_day) / 60.0), minute_of_day % 60]

func snapshot() -> Dictionary:
	# A detached primitive dictionary, suitable for JSON serialization.
	return {
		"inventory": _inventory.duplicate(true),
		"coins": coins,
		"crop_states": crop_states.duplicate(),
		"crop_timers": crop_timers.duplicate(),
		"day": day,
		"minute_of_day": minute_of_day,
		"clock_fraction": _clock_fraction,
	}

func _number_in_range(value: Variant, low: float, high: float) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number >= low and number <= high

func _whole_in_range(value: Variant, low: int, high: int) -> bool:
	if not _number_in_range(value, float(low), float(high)):
		return false
	return floorf(float(value)) == float(value)

func restore(data: Dictionary) -> bool:
	# Validate and normalize all fields before mutating anything. JSON decodes
	# numbers as floats; a valid integer-valued float is accepted.
	for key in ["inventory", "coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		if not data.has(key):
			return false
	if not _whole_in_range(data["coins"], 0, MAX_COINS):
		return false
	if not _whole_in_range(data["day"], 1, MAX_DAY):
		return false
	if not _whole_in_range(data["minute_of_day"], 0, MINUTES_PER_DAY - 1):
		return false
	if not _number_in_range(data["clock_fraction"], 0.0, 1.0) or float(data["clock_fraction"]) >= 1.0:
		return false
	if typeof(data["inventory"]) != TYPE_DICTIONARY:
		return false
	var saved_inventory: Dictionary = data["inventory"]
	if saved_inventory.size() > MAX_ITEM_TYPES:
		return false
	var next_inventory: Dictionary = {}
	for raw_id in saved_inventory.keys():
		if typeof(raw_id) != TYPE_STRING:
			return false
		var id: String = raw_id
		if not _valid_item_id(id) or not _whole_in_range(saved_inventory[id], 0, MAX_ITEM_COUNT):
			return false
		var count := int(saved_inventory[id])
		if count > 0:
			next_inventory[id] = count
	if typeof(data["crop_states"]) != TYPE_ARRAY or typeof(data["crop_timers"]) != TYPE_ARRAY:
		return false
	var saved_states: Array = data["crop_states"]
	var saved_timers: Array = data["crop_timers"]
	if saved_states.size() != PLOT_COUNT or saved_timers.size() != PLOT_COUNT:
		return false
	var next_states: Array[int] = []
	var next_timers: Array[float] = []
	for i in range(PLOT_COUNT):
		if not _whole_in_range(saved_states[i], CropState.EMPTY, CropState.RIPE):
			return false
		if not _number_in_range(saved_timers[i], 0.0, GROW_SECONDS):
			return false
		var state := int(saved_states[i])
		var timer := float(saved_timers[i])
		if (state == CropState.WATERED and timer <= 0.0) or (state != CropState.WATERED and timer != 0.0):
			return false
		next_states.append(state)
		next_timers.append(timer)
	_inventory = next_inventory
	coins = int(data["coins"])
	crop_states = next_states
	crop_timers = next_timers
	day = int(data["day"])
	minute_of_day = int(data["minute_of_day"])
	_clock_fraction = float(data["clock_fraction"])
	return true
