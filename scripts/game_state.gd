extends RefCounted
## Persistent, presentation-independent game state for the first farm prototype.
## Mutations belong here, not in the map, so a future network authority can own them.

const PLOT_COUNT := 12
const LEGACY_PLOT_COUNT := 4
const EXTRA_PLOT_TARGET := 21
const GROW_SECONDS := 5.0
const SEED_PRICE := 8
const CROP_PRICE := 16
const MILK_PRICE := 20
const WOOD_PRICE := 10
const COW_SECONDS := 6.0
const TREE_SECONDS := 10.0
const SCHEMA_VERSION := 6
const MINE_SCHEMA_VERSION := 5
const Expedition = preload("res://scripts/expedition.gd")
var mine := Expedition.new()
const Progress = preload("res://scripts/homestead_progress.gd")
var progress := Progress.new()
const EQUIPMENT := {
	"irrigator": {"title":"구리 물길", "effect":"파종 시 자동 급수", "needs":{"copper":2,"wood":2}},
	"separator": {"title":"석영 사료 분쇄기", "effect":"당근 한 개로 사료 3개 생산", "needs":{"quartz":2,"iron":1,"wood":2}},
	"saw": {"title":"철제 톱", "effect":"벌목할 때 목재 1개 추가", "needs":{"iron":2,"copper":1,"wood":2}},
	"prism_pick": {"title":"무지개 곡괭이", "effect":"광맥마다 광물 1개 추가", "needs":{"prism":1,"iron":2,"wood":2}}
}

func can_forge(id: String) -> bool:
	if not EQUIPMENT.has(id) or item_count(id) > 0:
		return false
	var needs: Dictionary = EQUIPMENT[id].needs
	for key in needs:
		if item_count(key) < int(needs[key]):
			return false
	return true

func forge(id: String) -> String:
	if not EQUIPMENT.has(id):
		return "알 수 없는 장비입니다."
	if item_count(id) > 0:
		return "이미 설치한 장비입니다."
	if not can_forge(id):
		return "재료가 부족합니다."
	if not _exchange(EQUIPMENT[id].needs, {id: 1}):
		return "보관함에 빈 공간이 필요합니다."
	return "%s 설치 완료 · %s" % [EQUIPMENT[id].title, EQUIPMENT[id].effect]

const INDUSTRY_SCHEMA_VERSION := 2
const LIVESTOCK_SCHEMA_VERSION := 3
const FOREST_PLOT_COUNT := 2
const MINUTES_PER_DAY := 1440
const GAME_MINUTES_PER_SECOND := 10.0
const MAX_COINS := 1_000_000_000
const MAX_ITEM_COUNT := 1_000_000
const MAX_ITEM_TYPES := 128
const MAX_DAY := 1_000_000
const SEED_ID := "carrot_seed"
const CROP_ID := "carrot"
const FEED_ID := "feed"
const MILK_ID := "milk"
const MANURE_ID := "manure"
const COMPOST_ID := "compost"
const SAPLING_ID := "sapling"
const WOOD_ID := "wood"

# One deterministic seven-day climate pattern per season. This makes weather
# predictable across saves and reloads without adding random persisted state.
const DAYS_PER_SEASON := 7
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const WEATHER_PATTERNS := [
	["Clear", "Rain", "Clear", "Wind", "Rain", "Clear", "Wind"],
	["Clear", "Clear", "Rain", "Wind", "Clear", "Rain", "Clear"],
	["Wind", "Clear", "Rain", "Wind", "Clear", "Wind", "Rain"],
	["Snow", "Clear", "Snow", "Wind", "Snow", "Clear", "Snow"],
]
# Provisional species catalog. Season restricts planting only, so a planted
# crop never dies just because the calendar changes while the player is away.
const CROPS := {
	"carrot": {"label":"당근", "seed":"carrot_seed", "seed_price":8, "grow_seconds":5.0, "yield":1, "price":16, "seasons":["Spring","Summer","Autumn","Winter"], "color":"#F09240"},
	"springbell": {"label":"봄종나물", "seed":"springbell_seed", "seed_price":12, "grow_seconds":8.0, "yield":2, "price":12, "seasons":["Spring"], "color":"#B9DB77"},
	"honeybean": {"label":"꿀콩", "seed":"honeybean_seed", "seed_price":18, "grow_seconds":10.0, "yield":3, "price":11, "seasons":["Summer"], "color":"#E7C85F"},
	"ember_pumpkin": {"label":"노을호박", "seed":"ember_pumpkin_seed", "seed_price":25, "grow_seconds":16.0, "yield":1, "price":60, "seasons":["Autumn"], "color":"#E16E52"},
	"frostleaf": {"label":"서리잎채소", "seed":"frostleaf_seed", "seed_price":14, "grow_seconds":11.0, "yield":2, "price":18, "seasons":["Winter"], "color":"#8DD9D4"},
	"moonroot": {"label":"달빛뿌리", "seed":"moonroot_seed", "seed_price":20, "grow_seconds":14.0, "yield":2, "price":28, "seasons":["Spring","Autumn"], "color":"#B58ADD"},
}

const SPECIAL_CROPS := {"rainroot": 35, "sunfruit": 32, "amber_carrot": 40, "frost_carrot": 45}
# Optional community contracts have stable IDs (their array indices). Each can
# be redeemed once only; neither seasons nor weather lock contract completion.
const ORDERS := [
	{"title": "Garden Basket", "needs": {"carrot": 2, "egg": 2}, "reward": 75},
	{"title": "Breakfast Delivery", "needs": {"milk": 2, "egg": 3}, "reward": 110},
	{"title": "Lumber Delivery", "needs": {"wood": 4}, "reward": 60},
	{"title": "Garden Supplies", "needs": {"compost": 3, "wood": 2}, "reward": 90},
	{"title": "Pasture Market", "needs": {"wool": 2, "goat_milk": 2}, "reward": 135},
	{"title": "Lakeside Market", "needs": {"duck_egg": 4, "angora_wool": 2}, "reward": 130},
	{"title": "Hillside Market", "needs": {"alpaca_fiber": 4, "truffle": 2}, "reward": 250},
	{"title": "Village Festival", "needs": {"milk": 1, "egg": 1, "wool": 1, "goat_milk": 1, "duck_egg": 1, "angora_wool": 1, "alpaca_fiber": 1, "truffle": 1, "carrot": 2, "wood": 2}, "reward": 360},
]

# Recurring commissions encourage different products each season. Claim IDs
# are their stable indexes within each season; only one season cycle is stored.
const SEASONAL_ORDERS := {
	"Spring": [
		{"title":"새봄 요리 꾸러미", "needs":{"springbell":4,"egg":2}, "reward":84},
		{"title":"달빛 정원 가꾸기", "needs":{"moonroot":2,"wood":2,"compost":1}, "reward":106},
	],
	"Summer": [
		{"title":"한여름 콩 음료", "needs":{"honeybean":6,"milk":2}, "reward":138},
		{"title":"여름 연못 피크닉", "needs":{"honeybean":3,"duck_egg":2,"wood":2}, "reward":96},
	],
	"Autumn": [
		{"title":"노을 수확 잔치", "needs":{"ember_pumpkin":2,"wood":2}, "reward":180},
		{"title":"가을 달빛 시장", "needs":{"moonroot":4,"wool":1}, "reward":175},
	],
	"Winter": [
		{"title":"서리잎 따뜻한 식탁", "needs":{"frostleaf":4,"milk":2}, "reward":146},
		{"title":"겨울 공방 보급", "needs":{"frostleaf":2,"wood":3,"iron":1}, "reward":106},
	],
}

# Each extra animal has its own ownership, timer and output. These are
# temporary gameplay values for testing the diverse livestock economy.
const LIVESTOCK := {
	12: {"name": "Chicken", "product": "egg", "label": "egg", "price": 7, "feed": 1, "seconds": 4.0, "yield": 2, "manure": 1, "wood": 0, "verb": "gather"},
	13: {"name": "Sheep", "product": "wool", "label": "wool", "price": 24, "feed": 1, "seconds": 9.0, "yield": 1, "manure": 1, "wood": 2, "verb": "shear"},
	14: {"name": "Goat", "product": "goat_milk", "label": "goat milk", "price": 22, "feed": 1, "seconds": 7.0, "yield": 1, "manure": 1, "wood": 2, "verb": "milk"},
	15: {"name": "Duck", "product": "duck_egg", "label": "duck egg", "price": 9, "feed": 1, "seconds": 6.0, "yield": 2, "manure": 1, "wood": 2, "verb": "gather"},
	16: {"name": "Angora rabbit", "product": "angora_wool", "label": "angora wool", "price": 24, "feed": 1, "seconds": 8.0, "yield": 1, "manure": 1, "wood": 2, "verb": "shear"},
	17: {"name": "Alpaca", "product": "alpaca_fiber", "label": "alpaca fiber", "price": 19, "feed": 2, "seconds": 12.0, "yield": 2, "manure": 1, "wood": 4, "verb": "shear"},
	18: {"name": "Pig", "product": "truffle", "label": "truffle", "price": 44, "feed": 2, "seconds": 14.0, "yield": 1, "manure": 2, "wood": 4, "verb": "collect"},
}

enum CropState { EMPTY, PLANTED, WATERED, RIPE }
enum TreeState { EMPTY, GROWING, MATURE }
enum CowState { HUNGRY, PROCESSING, READY }

var coins: int = 16
var crop_states: Array[int] = [CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY]
var crop_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var selected_crop: String = CROP_ID
var crop_ids: Array[String] = ["", "", "", "", "", "", "", "", "", "", "", ""]
var day: int = 1
var minute_of_day: int = 360
var _clock_fraction: float = 0.0
var _inventory: Dictionary = {SEED_ID: 4, SAPLING_ID: 2}
var tree_states: Array[int] = [TreeState.EMPTY, TreeState.EMPTY]
var tree_timers: Array[float] = [0.0, 0.0]
var cow_state: int = CowState.HUNGRY
var cow_timer: float = 0.0
var compost_built: bool = false
var barn_upgraded: bool = false
var fertilized: Array[bool] = [false, false, false, false, false, false, false, false, false, false, false, false]
var _livestock: Dictionary = _default_livestock()
var _completed_orders: Array[int] = []
var _seasonal_claim_cycle := -1
var _seasonal_claimed: Array[int] = []

var seeds: int:
	get:
		return item_count(SEED_ID)

var carrots: int:
	get:
		return item_count(CROP_ID)

static func plot_index(target: int) -> int:
	if target >= 0 and target < LEGACY_PLOT_COUNT:
		return target
	if target >= EXTRA_PLOT_TARGET and target < EXTRA_PLOT_TARGET + PLOT_COUNT - LEGACY_PLOT_COUNT:
		return target - EXTRA_PLOT_TARGET + LEGACY_PLOT_COUNT
	return -1

static func plot_target(index: int) -> int:
	if index < 0 or index >= PLOT_COUNT:
		return -1
	return index if index < LEGACY_PLOT_COUNT else index - LEGACY_PLOT_COUNT + EXTRA_PLOT_TARGET

func select_crop(id: String) -> bool:
	if not CROPS.has(id):
		return false
	selected_crop = id
	return true

func can_plant(id: String) -> bool:
	return CROPS.has(id) and season_name() in CROPS[id].seasons

func buy_seeds(id: String, quantity: int) -> String:
	# Purchases are allowed all year. The season limits planting, not storage.
	if not CROPS.has(id) or quantity <= 0 or quantity > MAX_ITEM_COUNT:
		return "올바른 씨앗과 수량을 선택하세요."
	var spec: Dictionary = CROPS[id]
	var cost: int = quantity * int(spec.seed_price)
	if coins < cost:
		return "씨앗을 구입할 돈이 부족합니다."
	if not add_item(spec.seed, quantity):
		return "씨앗을 더 보관할 수 없습니다."
	coins -= cost
	return "%s 씨앗 %d개 구입 · -%d G" % [spec.label, quantity, cost]

func crop_growth_ratio(index: int) -> float:
	if index < 0 or index >= PLOT_COUNT or not CROPS.has(crop_ids[index]):
		return 0.0
	if crop_states[index] == CropState.RIPE:
		return 1.0
	if crop_states[index] != CropState.WATERED:
		return 0.0
	return clampf(1.0 - crop_timers[index] / float(CROPS[crop_ids[index]].grow_seconds), 0.0, 1.0)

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

# Apply any linked resource exchange against a detached inventory first. A
# missing input, full stack, or exhausted item-type budget leaves everything unchanged.
func _exchange(inputs: Dictionary, outputs: Dictionary) -> bool:
	var next_inventory := _inventory.duplicate()
	for raw_id in inputs:
		var id: String = raw_id
		var amount: int = inputs[id]
		if amount <= 0 or int(next_inventory.get(id, 0)) < amount:
			return false
		var remaining := int(next_inventory[id]) - amount
		if remaining == 0:
			next_inventory.erase(id)
		else:
			next_inventory[id] = remaining
	for raw_id in outputs:
		var id: String = raw_id
		var amount: int = outputs[id]
		if not _valid_item_id(id) or amount <= 0 or amount > MAX_ITEM_COUNT:
			return false
		var current := int(next_inventory.get(id, 0))
		if current > MAX_ITEM_COUNT - amount:
			return false
		next_inventory[id] = current + amount
	if next_inventory.size() > MAX_ITEM_TYPES:
		return false
	_inventory = next_inventory
	return true

static func _default_livestock() -> Dictionary:
	var entries: Dictionary = {}
	for target in LIVESTOCK:
		entries[str(target)] = {"owned": target == 12, "state": CowState.HUNGRY, "timer": 0.0}
	return entries

func animal_owned(target: int) -> bool:
	if target == 7:
		return true
	if not LIVESTOCK.has(target):
		return false
	return _livestock[str(target)]["owned"]

func animal_state(target: int) -> int:
	if target == 7:
		return cow_state
	if not LIVESTOCK.has(target):
		return -1
	return _livestock[str(target)]["state"]

func animal_timer(target: int) -> float:
	if target == 7:
		return cow_timer
	if not LIVESTOCK.has(target):
		return 0.0
	return _livestock[str(target)]["timer"]

func _animal_hint(target: int) -> String:
	var spec: Dictionary = LIVESTOCK[target]
	if not animal_owned(target):
		return "E  Build %s pen (%d wood)" % [spec.name.to_lower(), spec.wood]
	match animal_state(target):
		CowState.HUNGRY: return "E  Feed %s (%d feed)" % [spec.name.to_lower(), spec.feed]
		CowState.PROCESSING: return "%s resting... %d sec" % [spec.name, ceili(animal_timer(target))]
		CowState.READY: return "E  %s %s + manure" % [spec.verb.capitalize(), spec.label]
	return "Invalid livestock state."

func _animal_action(target: int, bonus: int = 0) -> String:
	var spec: Dictionary = LIVESTOCK[target]
	var entry: Dictionary = _livestock[str(target)]
	if not entry.owned:
		var wood_cost: int = spec.wood
		if wood_cost > 0 and not remove_item(WOOD_ID, wood_cost):
			return "You need %d wood to build the %s pen." % [wood_cost, spec.name.to_lower()]
		entry.owned = true
		return "Built %s pen! A new %s joined the farm." % [spec.name.to_lower(), spec.name.to_lower()]
	match int(entry.state):
		CowState.HUNGRY:
			if not remove_item(FEED_ID, int(spec.feed)):
				return "You need %d feed for the %s." % [spec.feed, spec.name.to_lower()]
			entry.state = CowState.PROCESSING
			entry.timer = float(spec.seconds) * progress.speed_multiplier("ranch")
			return "%s fed. Come back in %d seconds." % [spec.name, ceili(entry.timer)]
		CowState.PROCESSING:
			return "%s is resting." % spec.name
		CowState.READY:
			var product: String = spec.product
			var quantity := int(spec["yield"]) + (1 if barn_upgraded else 0) + bonus + progress.yield_bonus("ranch")
			var manure_count: int = spec.manure
			if not _exchange({}, {product: quantity, MANURE_ID: manure_count}):
				return "%s or manure inventory is full." % spec.label.capitalize()
			entry.state = CowState.HUNGRY
			entry.timer = 0.0
			progress.record("ranch")
			var finished: String = {"gather": "Gathered", "collect": "Collected", "shear": "Sheared", "milk": "Milked"}[spec.verb]
			return "%s %s: %d %s and %d manure." % [finished, spec.name.to_lower(), quantity, spec.label, manure_count]
	return "Invalid livestock state."

func _season_index() -> int:
	return posmod(floori(float(day - 1) / float(DAYS_PER_SEASON)), SEASONS.size())

func season_name() -> String:
	return SEASONS[_season_index()]

func season_day() -> int:
	return posmod(day - 1, DAYS_PER_SEASON) + 1

func weather_name() -> String:
	return WEATHER_PATTERNS[_season_index()][season_day() - 1]

# Harvest-time weather, not planting-time weather, governs the bonus. Always
# one special crop in addition to the ordinary carrot yield, including fertilized crops.
func _special_crop_id() -> String:
	var weather := weather_name()
	match season_name():
		"Spring":
			if weather == "Rain": return "rainroot"
		"Summer":
			if weather == "Clear": return "sunfruit"
		"Autumn":
			if weather == "Wind": return "amber_carrot"
		"Winter":
			if weather == "Snow": return "frost_carrot"
	return ""

func order_completed(index: int) -> bool:
	return index >= 0 and index < ORDERS.size() and _completed_orders.has(index)

func _order_has_items(index: int) -> bool:
	var needs: Dictionary = ORDERS[index].needs
	for id in needs:
		if item_count(id) < int(needs[id]):
			return false
	return true

func order_available(index: int) -> bool:
	if index < 0 or index >= ORDERS.size() or order_completed(index):
		return false
	return coins <= MAX_COINS - int(ORDERS[index].reward) and _order_has_items(index)

func complete_order(index: int) -> String:
	if index < 0 or index >= ORDERS.size():
		return "Unknown community order."
	if order_completed(index):
		return "This community order is already complete."
	var order: Dictionary = ORDERS[index]
	if not _order_has_items(index):
		return "You still need goods for " + str(order.title) + "."
	var reward: int = order.reward
	if coins > MAX_COINS - reward:
		return "Coin limit reached."
	if not _exchange(order.needs, {}):
		return "Order could not be completed."
	coins += reward
	_completed_orders.append(index)
	return "Completed %s! +%d coins." % [order.title, reward]

func _season_cycle() -> int:
	return floori(float(day - 1) / float(DAYS_PER_SEASON))

func seasonal_orders() -> Array:
	return SEASONAL_ORDERS[season_name()].duplicate(true)

func seasonal_order_completed(index: int) -> bool:
	return index >= 0 and index < SEASONAL_ORDERS[season_name()].size() and _seasonal_claim_cycle == _season_cycle() and _seasonal_claimed.has(index)

func _seasonal_has_items(order: Dictionary) -> bool:
	for id in order.needs:
		if item_count(id) < int(order.needs[id]):
			return false
	return true

func seasonal_order_available(index: int) -> bool:
	var orders: Array = SEASONAL_ORDERS[season_name()]
	if index < 0 or index >= orders.size() or seasonal_order_completed(index):
		return false
	return coins <= MAX_COINS - int(orders[index].reward) and _seasonal_has_items(orders[index])

func complete_seasonal_order(index: int) -> String:
	var orders: Array = SEASONAL_ORDERS[season_name()]
	if index < 0 or index >= orders.size():
		return "없는 계절 의뢰입니다."
	if seasonal_order_completed(index):
		return "이번 계절에 이미 완료한 의뢰입니다."
	var order: Dictionary = orders[index]
	if not _seasonal_has_items(order):
		return "%s 의뢰에 필요한 물품이 부족합니다." % order.title
	var reward: int = order.reward
	if coins > MAX_COINS - reward:
		return "보유 가능한 금액을 초과합니다."
	# Update neither claim bookkeeping nor coins unless all goods were removed.
	if not _exchange(order.needs, {}):
		return "의뢰를 완료할 수 없습니다."
	coins += reward
	var cycle := _season_cycle()
	if _seasonal_claim_cycle != cycle:
		_seasonal_claim_cycle = cycle
		_seasonal_claimed.clear()
	_seasonal_claimed.append(index)
	return "%s 의뢰 완료 · +%d G" % [order.title, reward]

func action_hint(target: int) -> String:
	if LIVESTOCK.has(target):
		return _animal_hint(target)
	match target:
		4:
			return "E  %s 씨앗 구매 (%d G)" % [CROPS[selected_crop].label, CROPS[selected_crop].seed_price]
		5:
			return "E  Open market - choose goods"
		6:
			return "E  Mill 1 carrot into %d feed" % (2 + item_count("separator"))
		7:
			match cow_state:
				CowState.HUNGRY: return "E  Feed cow (1 feed)"
				CowState.PROCESSING: return "Cow resting... %d sec" % ceili(cow_timer)
				CowState.READY: return "E  Collect milk + manure"
		8, 9:
			var index := target - 8
			match tree_states[index]:
				TreeState.EMPTY: return "E  Plant sapling"
				TreeState.GROWING: return "Tree growing... %d sec" % ceili(tree_timers[index])
				TreeState.MATURE: return "E  Harvest wood + sapling"
		10:
			return "E  Make compost (1 manure)" if compost_built else "E  Build compost bin (2 wood)"
		11:
			return "Barn upgraded" if barn_upgraded else "E  Upgrade barn (2 wood)"
	var plot := plot_index(target)
	if plot >= 0:
		var fertilizer_hint := "   F 퇴비" if not fertilized[plot] else "   [퇴비 사용]"
		if crop_states[plot] == CropState.EMPTY:
			return "E  %s 파종 · 계절 확인" % CROPS[selected_crop].label if not can_plant(selected_crop) else "E  %s 씨앗 심기" % CROPS[selected_crop].label
		var spec: Dictionary = CROPS[crop_ids[plot]]
		match crop_states[plot]:
			CropState.PLANTED: return "E  %s 물 주기" % spec.label + fertilizer_hint
			CropState.WATERED: return "%s 성장 중 · %d초" % [spec.label, ceili(crop_timers[plot])] + fertilizer_hint
			CropState.RIPE:
				var harvest_hint := "E  %s %d개 수확" % [spec.label, int(spec.yield) + int(fertilized[plot]) + progress.yield_bonus("farm")]
				var special := _special_crop_id() if crop_ids[plot] == CROP_ID else ""
				if not special.is_empty():
					harvest_hint += " + 특수 작물"
				return harvest_hint
	return "Explore your farm"

func fertilize_plot(index: int) -> String:
	if index < 0 or index >= PLOT_COUNT:
		return "Stand near a planted crop."
	if crop_states[index] != CropState.PLANTED and crop_states[index] != CropState.WATERED:
		return "Only planted or watered crops can be fertilized."
	if fertilized[index]:
		return "This crop is already fertilized."
	if not remove_item(COMPOST_ID, 1):
		return "You need 1 compost."
	fertilized[index] = true
	return "퇴비 사용 완료 · %s %d개를 수확합니다." % [CROPS[crop_ids[index]].label, int(CROPS[crop_ids[index]].yield) + 1 + progress.yield_bonus("farm")]

# A detached catalog shared by selective and legacy sell-all transactions.
func sale_prices() -> Dictionary:
	var prices := {CROP_ID: CROP_PRICE, MILK_ID: MILK_PRICE, WOOD_ID: WOOD_PRICE, "copper":12, "iron":18, "quartz":24}
	for id in CROPS:
		prices[id] = CROPS[id].price
	for id in SPECIAL_CROPS:
		prices[id] = SPECIAL_CROPS[id]
	for spec in LIVESTOCK.values():
		prices[spec.product] = int(spec.price)
	return prices

func sell_goods(request: Dictionary) -> String:
	if request.is_empty():
		return "Harvest crops, livestock products or wood before selling."
	var prices := sale_prices()
	var sale: Dictionary = {}
	var earned := 0
	for raw_id in request:
		if typeof(raw_id) != TYPE_STRING or not prices.has(raw_id):
			return "Only harvested products and wood can be sold."
		var id: String = raw_id
		if not _whole_in_range(request[id], 1, MAX_ITEM_COUNT):
			return "Enter a positive whole sale quantity."
		var quantity := int(request[id])
		if quantity > item_count(id):
			return "Not enough %s to sell." % id.replace("_", " ")
		var price: int = prices[id]
		var value := quantity * price
		# Bound arithmetic before addition, independent of dictionary ordering.
		if coins > MAX_COINS - earned - value:
			return "Coin limit reached."
		earned += value
		sale[id] = quantity
	if not _exchange(sale, {}):
		return "Sale could not be completed."
	coins += earned
	return "Sold goods! +" + str(earned) + " coins."

func harvest_ready(target: int) -> bool:
	var plot := plot_index(target)
	if plot >= 0:
		return crop_states[plot] == CropState.RIPE
	if target == 8 or target == 9:
		return tree_states[target - 8] == TreeState.MATURE
	return animal_owned(target) and animal_state(target) == CowState.READY

func skill_harvest(target: int, success: bool) -> String:
	# A skill challenge only claims an already available harvest. A stale
	# completion event must never plant, feed, build or buy anything.
	if not harvest_ready(target):
		return "Harvest is not ready."
	var result := _perform_action(target, 1 if success else 0)
	if success and not harvest_ready(target):
		result += " Skill bonus +1!"
	return result

# The contextual interaction uses the same underlying operation as an
# explicitly selected tool. Ongoing work has no second tool action.
func contextual_tool(target: int) -> String:
	var plot := plot_index(target)
	if plot >= 0:
		match crop_states[plot]:
			CropState.EMPTY: return "seed"
			CropState.PLANTED: return "water"
			CropState.RIPE: return "sickle"
		return "hand"
	if target == 8 or target == 9:
		match tree_states[target - 8]:
			TreeState.EMPTY: return "sapling"
			TreeState.MATURE: return "axe"
		return "hand"
	if target == 7 or LIVESTOCK.has(target):
		if not animal_owned(target):
			return "build"
		match animal_state(target):
			CowState.HUNGRY: return "feed"
			CowState.READY: return "collect"
		return "hand"
	match target:
		6: return "mill"
		10: return "compost" if compost_built else "build"
		11: return "hand" if barn_upgraded else "build"
	# The farm world handles market, sleep, and mine entry separately.
	return "hand"

func use_tool(tool: String, target: int) -> String:
	# Contextual hand uses the legacy interaction, whereas a selected tool
	# may only perform its one permitted state transition. In particular,
	# stale tools can never harvest, plant, feed, buy or build accidentally.
	match tool:
		"": return "Select a tool first."
		"hand": return perform_action(target)
		"fertilizer": return fertilize_plot(plot_index(target))
		"pickaxe": return "Use the pickaxe on a mine vein."
		"seed", "water", "sickle", "feed", "collect", "axe", "sapling", "mill", "compost", "build":
			if contextual_tool(target) == tool:
				return perform_action(target)
			return "This tool cannot be used here right now."
	return "Unknown tool."

func perform_action(target: int) -> String:
	return _perform_action(target, 0)

func _perform_action(target: int, bonus: int) -> String:
	# 0..3 plots; 4 seeds; 5 sale; 6 feed mill; 7 cow; 8..9 trees;
	# 10 compost bin; 11 barn; 12..18 livestock. Provisional balance.
	if LIVESTOCK.has(target):
		return _animal_action(target, bonus)
	var plot := plot_index(target)
	if (target < 4 or target > 11) and plot < 0:
		return "Approach a farm activity."
	if target == 4:
		return buy_seeds(selected_crop, 1)
	if target == 5:
		var sale: Dictionary = {}
		for id in sale_prices():
			var count := item_count(id)
			if count > 0:
				sale[id] = count
		return sell_goods(sale)
	if target == 6:
		if item_count(CROP_ID) < 1:
			return "You need 1 carrot to make feed."
		var feed_count := 2 + item_count("separator")
		if not _exchange({CROP_ID: 1}, {FEED_ID: feed_count}):
			return "Feed inventory is full."
		return "Made %d feed from 1 carrot." % feed_count
	if target == 7:
		match cow_state:
			CowState.HUNGRY:
				if not remove_item(FEED_ID, 1):
					return "You need 1 feed for the cow."
				cow_state = CowState.PROCESSING
				cow_timer = COW_SECONDS * progress.speed_multiplier("ranch")
				return "Cow fed. Come back in %d seconds." % ceili(cow_timer)
			CowState.PROCESSING:
				return "Cow is resting."
			CowState.READY:
				var milk_count := (2 if barn_upgraded else 1) + bonus + progress.yield_bonus("ranch")
				if not _exchange({}, {MILK_ID: milk_count, MANURE_ID: 1}):
					return "Milk or manure inventory is full."
				cow_state = CowState.HUNGRY
				cow_timer = 0.0
				progress.record("ranch")
				return "Collected %d milk and 1 manure." % milk_count
		return "Invalid cow state."
	if target == 8 or target == 9:
		var index := target - 8
		match tree_states[index]:
			TreeState.EMPTY:
				if not remove_item(SAPLING_ID, 1):
					return "You need 1 sapling."
				tree_states[index] = TreeState.GROWING
				tree_timers[index] = TREE_SECONDS * progress.speed_multiplier("forest")
				return "Sapling planted. Come back in %d seconds." % ceili(tree_timers[index])
			TreeState.GROWING:
				return "Tree is growing."
			TreeState.MATURE:
				var wood_count := 2 + bonus + item_count("saw") + progress.yield_bonus("forest")
				if not _exchange({}, {WOOD_ID: wood_count, SAPLING_ID: 1}):
					return "Wood or sapling inventory is full."
				tree_states[index] = TreeState.EMPTY
				tree_timers[index] = 0.0
				progress.record("forest")
				return "Harvested %d wood and 1 sapling." % wood_count
		return "Invalid tree state."
	if target == 10:
		if not compost_built:
			if not remove_item(WOOD_ID, 2):
				return "You need 2 wood to build the compost bin."
			compost_built = true
			return "Compost bin built."
		if item_count(MANURE_ID) < 1:
			return "You need 1 manure to make compost."
		if not _exchange({MANURE_ID: 1}, {COMPOST_ID: 1}):
			return "Compost inventory is full."
		return "Made 1 compost from manure."
	if target == 11:
		if barn_upgraded:
			return "Barn is already upgraded."
		if not remove_item(WOOD_ID, 2):
			return "You need 2 wood to upgrade the barn."
		barn_upgraded = true
		return "Barn upgraded! Each animal now yields one extra product."
	match crop_states[plot]:
		CropState.EMPTY:
			if not can_plant(selected_crop):
				return "지금 계절에는 %s 씨앗을 심을 수 없습니다." % CROPS[selected_crop].label
			var spec: Dictionary = CROPS[selected_crop]
			if not remove_item(spec.seed, 1):
				return "%s 씨앗이 필요합니다. 씨앗 상점을 방문하세요." % spec.label
			crop_ids[plot] = selected_crop
			if weather_name() == "Rain" or item_count("irrigator") > 0:
				crop_states[plot] = CropState.WATERED
				crop_timers[plot] = float(spec.grow_seconds) * progress.speed_multiplier("farm")
				return "%s 파종 및 자동 급수 완료 · %d초 후 수확" % [spec.label, ceili(crop_timers[plot])]
			crop_states[plot] = CropState.PLANTED
			return "%s 파종 완료 · 이제 물을 주세요." % spec.label
		CropState.PLANTED:
			crop_states[plot] = CropState.WATERED
			crop_timers[plot] = float(CROPS[crop_ids[plot]].grow_seconds) * progress.speed_multiplier("farm")
			return "%s 급수 완료 · %d초 후 수확" % [CROPS[crop_ids[plot]].label, ceili(crop_timers[plot])]
		CropState.WATERED:
			return "성장 중입니다. 잠시 기다리세요."
		CropState.RIPE:
			var id: String = crop_ids[plot]
			var spec: Dictionary = CROPS[id]
			var yield_count := int(spec.yield) + int(fertilized[plot]) + bonus + progress.yield_bonus("farm")
			var special := _special_crop_id() if id == CROP_ID else ""
			var harvest := {id: yield_count}
			if not special.is_empty():
				harvest[special] = 1
			if not _exchange({}, harvest):
				return "수확물을 더 보관할 수 없습니다."
			crop_states[plot] = CropState.EMPTY
			crop_timers[plot] = 0.0
			crop_ids[plot] = ""
			fertilized[plot] = false
			progress.record("farm")
			return "%s %d개 수확 완료%s" % [spec.label, yield_count, " · 특수 작물 1개" if not special.is_empty() else ""]
	return "Invalid crop state."

func _advance_production(delta: float) -> void:
	for i in range(PLOT_COUNT):
		if crop_states[i] == CropState.WATERED:
			crop_timers[i] = maxf(0.0, crop_timers[i] - delta)
			if crop_timers[i] <= 0.0:
				crop_states[i] = CropState.RIPE
	for i in range(FOREST_PLOT_COUNT):
		if tree_states[i] == TreeState.GROWING:
			tree_timers[i] = maxf(0.0, tree_timers[i] - delta)
			if tree_timers[i] <= 0.0:
				tree_states[i] = TreeState.MATURE
	if cow_state == CowState.PROCESSING:
		cow_timer = maxf(0.0, cow_timer - delta)
		if cow_timer <= 0.0:
			cow_state = CowState.READY
	for entry in _livestock.values():
		if entry.owned and entry.state == CowState.PROCESSING:
			entry.timer = maxf(0.0, float(entry.timer) - delta)
			if float(entry.timer) <= 0.0:
				entry.state = CowState.READY

func _rain_on_day_change(previous_day: int) -> void:
	# Only water on reaching a new rainy day. Existing production has already
	# advanced, so a dry crop just watered here receives no retroactive growth.
	if day == previous_day or weather_name() != "Rain":
		return
	for i in range(PLOT_COUNT):
		if crop_states[i] == CropState.PLANTED:
			crop_states[i] = CropState.WATERED
			crop_timers[i] = float(CROPS[crop_ids[i]].grow_seconds) * progress.speed_multiplier("farm")

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var previous_day := day
	_advance_production(delta)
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
	_rain_on_day_change(previous_day)

func sleep_until_morning() -> String:
	if day >= MAX_DAY:
		return "Calendar limit reached. Cannot sleep into another day."
	var previous_day := day
	# Advance the same production simulation as tick(), then set the exact
	# morning boundary to avoid floating-point clock rollover errors.
	var minutes_to_morning := float(MINUTES_PER_DAY - minute_of_day + 360) - _clock_fraction
	_advance_production(minutes_to_morning / GAME_MINUTES_PER_SECOND)
	day += 1
	minute_of_day = 360
	_clock_fraction = 0.0
	_rain_on_day_change(previous_day)
	return "Rested until morning: %s %d, %s." % [season_name(), season_day(), weather_name()]

func time_text() -> String:
	return "D%d %02d:%02d" % [day, floori(float(minute_of_day) / 60.0), minute_of_day % 60]

func snapshot() -> Dictionary:
	# A detached primitive dictionary, suitable for JSON serialization.
	return {
		"schema_version": SCHEMA_VERSION,
		"mine": mine.snapshot(),
		"progress": progress.snapshot(),
		"completed_orders": _completed_orders.duplicate(),
		"seasonal_claims": {"cycle":_seasonal_claim_cycle, "indexes":_seasonal_claimed.duplicate()},
		"inventory": _inventory.duplicate(true),
		"coins": coins,
		"crop_states": crop_states.duplicate(),
		"crop_ids": crop_ids.duplicate(),
		"selected_crop": selected_crop,
		"crop_timers": crop_timers.duplicate(),
		"day": day,
		"minute_of_day": minute_of_day,
		"clock_fraction": _clock_fraction,
		"industry": {
			"tree_states": tree_states.duplicate(),
			"tree_timers": tree_timers.duplicate(),
			"cow_state": cow_state,
			"cow_timer": cow_timer,
			"compost_built": compost_built,
			"barn_upgraded": barn_upgraded,
			"fertilized": fertilized.duplicate(),
			"livestock": _livestock.duplicate(true),
		},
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
	var current_schema := _whole_in_range(data.get("schema_version"), SCHEMA_VERSION, SCHEMA_VERSION)
	var expected_plot_count := PLOT_COUNT if current_schema else LEGACY_PLOT_COUNT
	if saved_states.size() != expected_plot_count or saved_timers.size() != expected_plot_count:
		return false
	var next_progress := Progress.new()
	if current_schema:
		if not next_progress.restore(data.get("progress")):
			return false
	elif data.has("progress"):
		return false
	var next_seasonal_claim_cycle := -1
	var next_seasonal_claimed: Array[int] = []
	if current_schema:
		if not data.get("seasonal_claims") is Dictionary:
			return false
		var seasonal: Dictionary = data.seasonal_claims
		var maximum_cycle := floori(float(int(data.day) - 1) / float(DAYS_PER_SEASON))
		if seasonal.size() != 2 or not _whole_in_range(seasonal.get("cycle"), -1, maximum_cycle) or not seasonal.get("indexes") is Array:
			return false
		next_seasonal_claim_cycle = int(seasonal.cycle)
		if next_seasonal_claim_cycle == -1:
			if not seasonal.indexes.is_empty():
				return false
		else:
			var max_index: int = SEASONAL_ORDERS[SEASONS[posmod(next_seasonal_claim_cycle, SEASONS.size())]].size() - 1
			if seasonal.indexes.is_empty() or seasonal.indexes.size() > max_index + 1:
				return false
			for raw_index in seasonal.indexes:
				if not _whole_in_range(raw_index, 0, max_index):
					return false
				var index := int(raw_index)
				if next_seasonal_claimed.has(index):
					return false
				next_seasonal_claimed.append(index)
	elif data.has("seasonal_claims"):
		return false
	var next_selected_crop := CROP_ID
	var saved_crop_ids: Array = []
	if current_schema:
		if not data.get("selected_crop") is String or not CROPS.has(data.selected_crop):
			return false
		if not data.get("crop_ids") is Array or data.crop_ids.size() != PLOT_COUNT:
			return false
		next_selected_crop = data.selected_crop
		saved_crop_ids = data.crop_ids
	elif data.has("selected_crop") or data.has("crop_ids"):
		return false
	var next_crop_ids: Array[String] = []
	var next_states: Array[int] = []
	var next_timers: Array[float] = []
	for i in range(expected_plot_count):
		if not _whole_in_range(saved_states[i], CropState.EMPTY, CropState.RIPE):
			return false
		var state := int(saved_states[i])
		var id := "" if state == CropState.EMPTY else CROP_ID
		if current_schema:
			if not saved_crop_ids[i] is String:
				return false
			id = saved_crop_ids[i]
			if (state == CropState.EMPTY and not id.is_empty()) or (state != CropState.EMPTY and not CROPS.has(id)):
				return false
		var maximum := 0.0 if id.is_empty() else float(CROPS[id].grow_seconds)
		if not _number_in_range(saved_timers[i], 0.0, maximum):
			return false
		next_crop_ids.append(id)
		var timer := float(saved_timers[i])
		if (state == CropState.WATERED and timer <= 0.0) or (state != CropState.WATERED and timer != 0.0):
			return false
		next_states.append(state)
		next_timers.append(timer)
	for i in range(expected_plot_count, PLOT_COUNT):
		next_states.append(CropState.EMPTY)
		next_timers.append(0.0)
		next_crop_ids.append("")
	var next_tree_states: Array[int] = [TreeState.EMPTY, TreeState.EMPTY]
	var next_tree_timers: Array[float] = [0.0, 0.0]
	var next_cow_state := int(CowState.HUNGRY)
	var next_cow_timer := 0.0
	var next_compost_built := false
	var next_barn_upgraded := false
	var next_fertilized: Array[bool] = [false, false, false, false, false, false, false, false, false, false, false, false]
	var next_livestock := _default_livestock()
	var next_completed_orders: Array[int] = []
	var next_mine := Expedition.new()
	for key in EQUIPMENT:
		if int(next_inventory.get(key,0)) > 1:
			return false
	if _whole_in_range(data.get("schema_version"), MINE_SCHEMA_VERSION, SCHEMA_VERSION):
		if not data.get("mine") is Dictionary or not next_mine.restore(data.mine):
			return false
		if int(data.mine.day) > int(data.day):
			return false
	elif data.has("mine"):
		return false
	# Versions 1..3 have no community contracts. Re-saving writes the current
	# schema and retains any completed contracts, so rewards cannot repeat.
	if not data.has("schema_version") and not data.has("industry"):
		if data.has("completed_orders"):
			return false
		var old_saplings := int(next_inventory.get(SAPLING_ID, 0))
		if old_saplings > MAX_ITEM_COUNT - 2:
			return false
		next_inventory[SAPLING_ID] = old_saplings + 2
		if next_inventory.size() > MAX_ITEM_TYPES:
			return false
	else:
		if not data.has("schema_version") or not _whole_in_range(data["schema_version"], INDUSTRY_SCHEMA_VERSION, SCHEMA_VERSION):
			return false
		var version := int(data["schema_version"])
		if version < 4:
			if data.has("completed_orders"):
				return false
		else:
			if not data.has("completed_orders") or typeof(data["completed_orders"]) != TYPE_ARRAY:
				return false
			var saved_orders: Array = data["completed_orders"]
			if saved_orders.size() > ORDERS.size():
				return false
			for raw_index in saved_orders:
				if not _whole_in_range(raw_index, 0, ORDERS.size() - 1):
					return false
				var index := int(raw_index)
				if next_completed_orders.has(index):
					return false
				next_completed_orders.append(index)
		if not data.has("industry") or typeof(data["industry"]) != TYPE_DICTIONARY:
			return false
		var industry: Dictionary = data["industry"]
		for key in ["tree_states", "tree_timers", "cow_state", "cow_timer", "compost_built", "barn_upgraded", "fertilized"]:
			if not industry.has(key):
				return false
		if typeof(industry["tree_states"]) != TYPE_ARRAY or typeof(industry["tree_timers"]) != TYPE_ARRAY:
			return false
		var saved_tree_states: Array = industry["tree_states"]
		var saved_tree_timers: Array = industry["tree_timers"]
		if saved_tree_states.size() != FOREST_PLOT_COUNT or saved_tree_timers.size() != FOREST_PLOT_COUNT:
			return false
		for i in range(FOREST_PLOT_COUNT):
			if not _whole_in_range(saved_tree_states[i], TreeState.EMPTY, TreeState.MATURE):
				return false
			if not _number_in_range(saved_tree_timers[i], 0.0, TREE_SECONDS):
				return false
			var tree_status := int(saved_tree_states[i])
			var timer := float(saved_tree_timers[i])
			if (tree_status == TreeState.GROWING and timer <= 0.0) or (tree_status != TreeState.GROWING and timer != 0.0):
				return false
			next_tree_states[i] = tree_status
			next_tree_timers[i] = timer
		if not _whole_in_range(industry["cow_state"], CowState.HUNGRY, CowState.READY):
			return false
		if not _number_in_range(industry["cow_timer"], 0.0, COW_SECONDS):
			return false
		next_cow_state = int(industry["cow_state"])
		next_cow_timer = float(industry["cow_timer"])
		if (next_cow_state == CowState.PROCESSING and next_cow_timer <= 0.0) or (next_cow_state != CowState.PROCESSING and next_cow_timer != 0.0):
			return false
		if typeof(industry["compost_built"]) != TYPE_BOOL or typeof(industry["barn_upgraded"]) != TYPE_BOOL:
			return false
		next_compost_built = industry["compost_built"]
		next_barn_upgraded = industry["barn_upgraded"]
		if typeof(industry["fertilized"]) != TYPE_ARRAY:
			return false
		var saved_fertilized: Array = industry["fertilized"]
		if saved_fertilized.size() != expected_plot_count:
			return false
		for i in range(expected_plot_count):
			if typeof(saved_fertilized[i]) != TYPE_BOOL:
				return false
			if saved_fertilized[i] and next_states[i] == CropState.EMPTY:
				return false
			next_fertilized[i] = saved_fertilized[i]
		if version == INDUSTRY_SCHEMA_VERSION:
			if industry.has("livestock"):
				return false
		else:
			if not industry.has("livestock") or typeof(industry["livestock"]) != TYPE_DICTIONARY:
				return false
			var saved_livestock: Dictionary = industry["livestock"]
			if saved_livestock.size() != LIVESTOCK.size():
				return false
			for target in LIVESTOCK:
				var target_key := str(target)
				if not saved_livestock.has(target_key) or typeof(saved_livestock[target_key]) != TYPE_DICTIONARY:
					return false
				var entry: Dictionary = saved_livestock[target_key]
				if entry.size() != 3 or not entry.has("owned") or not entry.has("state") or not entry.has("timer"):
					return false
				if typeof(entry["owned"]) != TYPE_BOOL:
					return false
				var owned: bool = entry["owned"]
				if target == 12 and not owned:
					return false
				if not _whole_in_range(entry["state"], CowState.HUNGRY, CowState.READY):
					return false
				var spec: Dictionary = LIVESTOCK[target]
				if not _number_in_range(entry["timer"], 0.0, float(spec.seconds)):
					return false
				var animal_status := int(entry["state"])
				var timer := float(entry["timer"])
				if not owned and animal_status != CowState.HUNGRY:
					return false
				if (animal_status == CowState.PROCESSING and timer <= 0.0) or (animal_status != CowState.PROCESSING and timer != 0.0):
					return false
				next_livestock[target_key] = {"owned": owned, "state": animal_status, "timer": timer}
	mine = next_mine
	progress = next_progress
	_inventory = next_inventory
	coins = int(data["coins"])
	crop_states = next_states
	crop_timers = next_timers
	crop_ids = next_crop_ids
	selected_crop = next_selected_crop
	day = int(data["day"])
	minute_of_day = int(data["minute_of_day"])
	_clock_fraction = float(data["clock_fraction"])
	tree_states = next_tree_states
	tree_timers = next_tree_timers
	cow_state = next_cow_state
	cow_timer = next_cow_timer
	compost_built = next_compost_built
	barn_upgraded = next_barn_upgraded
	fertilized = next_fertilized
	_livestock = next_livestock
	_completed_orders = next_completed_orders
	_seasonal_claim_cycle = next_seasonal_claim_cycle
	_seasonal_claimed = next_seasonal_claimed
	return true
