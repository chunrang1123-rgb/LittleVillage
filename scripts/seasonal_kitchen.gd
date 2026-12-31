extends RefCounted
## Seasonal recipe catalog and notification ledger. Owns no inventory; the farm
## checks and commits its linked exchange atomically. Ingredients reference
## products available from the plots, animals and fishing spot.

const DAYS_PER_SEASON := 28
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const MAX_RECOMMENDATIONS := 8
const MAX_DAY := 4_000_000
const MAX_STACK := 1_000_000
const MAX_ITEM_TYPES := 128
const ALL_SEASONS := ["Spring", "Summer", "Autumn", "Winter"]

# Recovery values and ingredient counts are abstract gameplay balance, not real
# recipes or health guidance. The dish key is also its resulting inventory ID.
# These infusions can also be served on site when the player supplies the
# ingredients. Dried produce keeps, so a winter pantry can use summer corn.
const TEA_ART := {"cook_pumpkin_tea":8,"cook_corn_tea":9,"cook_ginseng_tea":10}
# The first serving made at the market doubles as the permanent recipe entry.
# Keep the four frame indices stable for both the market and home table.
const MARKET_ART := {"cook_ongsimi":0,"cook_olchaengi":1,"cook_kotdeung":2,"cook_jeonbyeong":3}
const RECIPES := {
	"cook_tomato_egg": {"label":"방울토마토달걀볶음","needs":{"tomato":1,"egg":1},"seasons":["Spring","Summer"],"stamina":36,"health":13,"mana":7,"tip":"작은 토마토를 반으로 갈라 달걀과 볶아 봐. 새콤한 즙이 배어들어."},
	"cook_cucumber_soup": {"label":"오이냉국","needs":{"cucumber":1},"seasons":["Summer"],"stamina":29,"health":5,"mana":11,"tip":"오이를 가늘게 채 썰어 시원한 냉국 한 사발 말아 볼까?"},
	"cook_pepper_pancake": {"label":"풋고추전","needs":{"pepper":1,"egg":1},"seasons":["Summer","Autumn"],"stamina":40,"health":12,"mana":6,"tip":"풋고추에 달걀옷을 입혀 보렴. 전 부치는 냄새에 이웃들도 찾아오겠네."},
	"cook_lettuce_salad": {"label":"상추겉절이","needs":{"lettuce":1},"seasons":["Spring","Autumn"],"stamina":23,"health":4,"mana":5,"tip":"여린 상추는 살살 버무려야 아삭아삭해. 오늘은 겉절이 어때?"},
	"cook_zucchini_noodles": {"label":"애호박국수","needs":{"zucchini":1,"buckwheat":1},"seasons":["Summer"],"stamina":51,"health":9,"mana":14,"tip":"애호박을 볶아 메밀국수 위에 넉넉히 얹어 봐. 여름 별미란다."},
	"cook_naengi_egg_soup": {"label":"냉이달걀국","needs":{"springbell":1,"egg":1},"seasons":["Spring"],"stamina":35,"health":8,"mana":8,"tip":"냉이가 돋는 봄이네. 따끈한 냉이달걀국 한 그릇 어때?"},
	"cook_potato_pancake": {"label":"감자전","needs":{"potato":1,"egg":1},"seasons":["Spring","Summer"],"stamina":38,"health":7,"mana":2,"tip":"햇감자로 노릇노릇 지져 먹는 감자전이 맛있단다."},
	"cook_deodeok_egg": {"label":"더덕달걀전","needs":{"moonroot":1,"egg":1},"seasons":["Spring","Autumn"],"stamina":32,"health":9,"mana":18,"tip":"산더덕을 채집했다면 더덕달걀전을 만들어 보렴."},
	"cook_naengi_pancake": {"label":"냉이전","needs":{"springbell":2,"egg":1},"seasons":["Spring"],"stamina":48,"health":10,"mana":10,"tip":"냉이 향이 좋을 때 가족과 냉이전을 나눠 먹어 보자."},
	"cook_corn_pancake": {"label":"옥수수전","needs":{"corn":1,"egg":1},"seasons":["Summer"],"stamina":40,"health":7,"mana":3,"tip":"여름 장터에 찰옥수수가 가득하구나. 옥수수전 한 장 어떠니?"},
	"cook_green_bean_snack": {"label":"풋콩찜","needs":{"honeybean":2},"seasons":["Summer"],"stamina":44,"health":5,"mana":1,"tip":"풋콩을 모아 따끈한 풋콩찜을 만들어 보렴."},
	"cook_corn_milk_porridge": {"label":"옥수수우유죽","needs":{"corn":1,"milk":1},"seasons":["Summer"],"stamina":36,"health":18,"mana":5,"tip":"바쁜 여름 농사엔 부드러운 옥수수우유죽도 좋겠구나."},
	"cook_buckwheat_pancake": {"label":"메밀전","needs":{"buckwheat":1,"egg":1},"seasons":["Summer","Autumn"],"stamina":39,"health":7,"mana":4,"tip":"메밀을 수확했네! 구수한 메밀전을 부쳐 보렴."},
	"cook_pumpkin_porridge": {"label":"단호박죽","needs":{"ember_pumpkin":1,"milk":1},"seasons":["Autumn","Winter"],"stamina":42,"health":20,"mana":6,"tip":"알맞게 익은 단호박으로 달콤한 죽을 만들어 보자."},
	"cook_pumpkin_pancake": {"label":"단호박전","needs":{"ember_pumpkin":1,"egg":1},"seasons":["Autumn"],"stamina":47,"health":11,"mana":3,"tip":"가을 수확 잔치에는 단호박전도 잘 어울리겠지."},
	"cook_deodeok_grill": {"label":"더덕구이","needs":{"moonroot":2},"seasons":["Autumn"],"stamina":36,"health":9,"mana":22,"tip":"산에서 얻은 더덕은 가을 밥상을 향긋하게 해 준단다."},
	"cook_cabbage_pancake": {"label":"배추전","needs":{"frostleaf":1,"egg":1},"seasons":["Winter"],"stamina":37,"health":8,"mana":11,"tip":"겨울배추가 달큰해졌네. 배추전을 부쳐 먹어 볼까?"},
	"cook_cabbage_egg_soup": {"label":"배추달걀국","needs":{"frostleaf":1,"egg":2},"seasons":["Winter"],"stamina":44,"health":12,"mana":12,"tip":"추운 날에는 따뜻한 배추달걀국으로 밥상을 차려 보렴."},
	"cook_warm_milk_snack": {"label":"따뜻한 우유와 달걀","needs":{"milk":1,"egg":1},"seasons":["Winter"],"stamina":27,"health":22,"mana":5,"tip":"눈이 오는 날엔 우유와 달걀로 소박한 간식을 챙겨 보자."},
	"cook_steamed_egg": {"label":"달걀찜","needs":{"egg":2},"seasons":ALL_SEASONS,"stamina":24,"health":10,"mana":2,"tip":"닭이 낳은 달걀로 부드러운 달걀찜을 만들어 보면 어떠니?"},
	"cook_carrot_omelette": {"label":"당근달걀말이","needs":{"carrot":1,"egg":1},"seasons":ALL_SEASONS,"stamina":33,"health":15,"mana":2,"tip":"텃밭 당근과 달걀로 오늘 반찬을 만들어 보렴."},
	"cook_milk_egg_custard": {"label":"우유달걀찜","needs":{"milk":1,"egg":2},"seasons":ALL_SEASONS,"stamina":31,"health":24,"mana":5,"tip":"신선한 우유를 모았다면 우유달걀찜도 만들어 볼 수 있겠어."},
	"cook_goat_milk_egg": {"label":"산양유 달걀찜","needs":{"goat_milk":1,"egg":1},"seasons":ALL_SEASONS,"stamina":31,"health":23,"mana":4,"tip":"염소에서 얻은 산양유를 달걀과 함께 쓸 수 있단다."},
	"cook_duck_egg_pancake": {"label":"오리알전","needs":{"duck_egg":1,"carrot":1},"seasons":ALL_SEASONS,"stamina":38,"health":16,"mana":2,"tip":"오리알과 당근을 모아 노릇한 전을 만들어 보자."},
	"cook_silkie_egg": {"label":"오골계알찜","needs":{"silkie_egg":2},"seasons":ALL_SEASONS,"stamina":35,"health":17,"mana":4,"tip":"오골계가 낳은 알이 있다면 귀한 한 접시를 만들어 보렴."},
	"cook_river_fish_stew": {"label":"민물고기탕","needs":{"fish_dark_chub":1,"carrot":1},"seasons":ALL_SEASONS,"stamina":42,"health":23,"mana":8,"tip":"계곡에서 잡은 갈겨니와 텃밭 당근으로 민물고기탕을 끓여 보렴."},
	"cook_trout_grill": {"label":"산천어구이","needs":{"fish_mountain_trout":1,"carrot":1},"seasons":ALL_SEASONS,"stamina":48,"health":28,"mana":10,"tip":"산천어를 얻었네! 노릇하게 구운 산천어 한 접시 어떠니?"},
	"cook_river_fish_pancake": {"label":"민물생선전","needs":{"fish_pale_chub":1,"egg":1},"seasons":ALL_SEASONS,"stamina":39,"health":22,"mana":5,"tip":"피라미와 닭이 낳은 달걀로 민물생선전을 부쳐 보자."},
	"cook_shiitake_rice": {"label":"표고버섯밥","needs":{"shiitake":1,"rice_ball":1},"seasons":ALL_SEASONS,"stamina":41,"health":9,"mana":11,"tip":"보리주먹밥을 풀고 얇게 저민 표고를 얹어 뜸을 들이면 밥알마다 향이 배어."},
	"cook_pumpkin_tea":{"label":"단호박차","needs":{"ember_pumpkin":1},"seasons":ALL_SEASONS,"stamina":46,"health":14,"mana":8,"tip":"늦가을에 거둔 단호박이 달게 익었네요. 살짝 쪄서 따뜻한 차로 마셔 봐요."},
	"cook_corn_tea":{"label":"옥수수차","needs":{"corn":1},"seasons":ALL_SEASONS,"stamina":29,"health":6,"mana":22,"tip":"알알이 말려 둔 옥수수를 볶아 보세요. 부엌 가득 구수한 향이 퍼진답니다."},
	"cook_ginseng_tea":{"label":"백년산삼차","needs":{"old_ginseng":1},"seasons":ALL_SEASONS,"stamina":85,"health":25,"mana":35,"tip":"귀한 백년산삼 한 뿌리로 달이는 차예요. 오래 걸을 날을 위해 챙겨 두세요."},
	"cook_ongsimi":{"label":"감자옹심이","needs":{"potato":1},"seasons":ALL_SEASONS,"stamina":34,"health":10,"mana":4,"tip":"감자 앙금까지 모아 동글동글 빚어 봐. 씹을수록 쫀득하단다."},
	"cook_olchaengi":{"label":"올챙이국수","needs":{"corn":1},"seasons":ALL_SEASONS,"stamina":32,"health":5,"mana":17,"tip":"옥수수 반죽을 구멍 난 바가지에 담아 찬물 위에서 톡톡 두드려 보렴."},
	"cook_kotdeung":{"label":"콧등치기국수","needs":{"buckwheat":1,"shiitake":1},"seasons":ALL_SEASONS,"stamina":48,"health":12,"mana":15,"tip":"표고를 넣고 국물을 내 볼까? 굵은 메밀 면발을 천천히 건져 먹자."},
	"cook_jeonbyeong":{"label":"메밀전병","needs":{"buckwheat":1,"frostleaf":1},"seasons":ALL_SEASONS,"stamina":55,"health":17,"mana":9,"tip":"메밀전을 얇게 부쳐 배추 소를 얹고 돌돌 말아 보렴."},
}

var enabled := true
var _last_day := 0
var _cycle := -1
var _recommended: Array[String] = []
var _discovered: Array[String] = []
var last_recommended: String:
	get:
		return _recommended[-1] if not _recommended.is_empty() else ""

static func season_cycle(day: int) -> int:
	return floori(float(day - 1) / DAYS_PER_SEASON) if day > 0 else -1

static func season_name(day: int) -> String:
	return SEASONS[posmod(season_cycle(day), SEASONS.size())] if day > 0 else ""

static func recipe_ids(day: int) -> Array[String]:
	var result: Array[String] = []
	if day < 1 or day > MAX_DAY:
		return result
	var season := season_name(day)
	for id in RECIPES:
		if season in RECIPES[id].seasons:
			result.append(id)
	return result

static func has_ingredients(id: String, inventory: Dictionary) -> bool:
	if not RECIPES.has(id):
		return false
	for item_id in RECIPES[id].needs:
		var required: int = RECIPES[id].needs[item_id]
		if not _whole(inventory.get(item_id,0), required, MAX_STACK):
			return false
	return true

func learned(id: String) -> bool:
	return _discovered.has(id)

func can_prepare(id: String, day: int, inventory: Dictionary) -> bool:
	return can_cook(id, day, inventory, _discovered)

static func can_cook(id: String, day: int, inventory: Dictionary, known: Array = []) -> bool:
	if id in MARKET_ART and not known.has(id):
		return false
	if not id in recipe_ids(day) or not has_ingredients(id, inventory):
		return false
	# Check eventual stack/type space as well as inputs, allowing ingredients
	# which will be completely consumed to make room for their output.
	if not _whole(inventory.get(id, 0), 0, MAX_STACK - 1):
		return false
	var future_types := inventory.size()
	for ingredient in RECIPES[id].needs:
		if int(inventory[ingredient]) == int(RECIPES[id].needs[ingredient]):
			future_types -= 1
	if not inventory.has(id):
		future_types += 1
	return future_types <= MAX_ITEM_TYPES

# First recommendation is possible immediately when ingredients exist.
# Thereafter alternate 3 and 2 days, measured globally even at season changes.
func next_day() -> int:
	return 1 if _last_day == 0 else _last_day + 2 + (_recommended.size() % 2)

func peek_recommendation(day: int, inventory: Dictionary) -> String:
	if not enabled or day < next_day() or day > MAX_DAY:
		return ""
	var current_cycle := season_cycle(day)
	if current_cycle == _cycle and _recommended.size() >= MAX_RECOMMENDATIONS:
		return ""
	# Start the next year where a fully stocked kitchen left off. A full
	# pantry should also get to see the recipes at the end of the notebook.
	var dishes := recipe_ids(day)
	var start := (current_cycle / SEASONS.size()) * MAX_RECOMMENDATIONS
	for offset in dishes.size():
		var id := dishes[(start + offset) % dishes.size()]
		if current_cycle == _cycle and _recommended.has(id):
			continue
		if can_prepare(id, day, inventory):
			return id
	return ""

# Invoke only when an actual notification is delivered to the player. A failed
# availability check must not consume a slot or cooldown.
func take_recommendation(day: int, inventory: Dictionary) -> String:
	var id := peek_recommendation(day, inventory)
	if id.is_empty():
		return ""
	var current_cycle := season_cycle(day)
	if _cycle != current_cycle:
		_cycle = current_cycle
		_recommended.clear()
	_last_day = day
	_recommended.append(id)
	return id

# Call after the owning inventory successfully commits the recipe exchange.
func mark_cooked(id: String) -> bool:
	if not RECIPES.has(id):
		return false
	if not _discovered.has(id):
		_discovered.append(id)
	return true

func discovered() -> Array[String]:
	return _discovered.duplicate()

func snapshot() -> Dictionary:
	return {"enabled":enabled,"last_day":_last_day,"cycle":_cycle,"recommended":_recommended.duplicate(),"discovered":_discovered.duplicate()}

func restore(data: Variant, current_day: int) -> bool:
	if not data is Dictionary or data.size() not in [4,5] or typeof(data.get("enabled")) != TYPE_BOOL or current_day < 1 or current_day > MAX_DAY:
		return false
	if not _whole(data.get("last_day"),0,current_day) or not _whole(data.get("cycle"),-1,season_cycle(current_day)) or not data.get("recommended") is Array:
		return false
	var last := int(data.last_day)
	var cycle := int(data.cycle)
	var list: Array = data.recommended
	if last == 0:
		if cycle != -1 or not list.is_empty():
			return false
	else:
		if cycle != season_cycle(last) or list.is_empty() or list.size() > MAX_RECOMMENDATIONS:
			return false
		# Confirm this many spaced messages could fit before the recorded day.
		var minimum_elapsed := 0
		for i in range(1,list.size()):
			minimum_elapsed += 2 + (i % 2)
		if last - (cycle * DAYS_PER_SEASON + 1) < minimum_elapsed:
			return false
	var next_list: Array[String] = []
	for entry in list:
		if not entry is String or not entry in recipe_ids(last) or next_list.has(entry):
			return false
		next_list.append(entry)
	# Four-field snapshots were created before the recipe collection was added.
	var collection: Variant = data.get("discovered", [])
	if data.size() == 5 and not data.has("discovered"):
		return false
	if not collection is Array or collection.size() > RECIPES.size():
		return false
	var next_discovered: Array[String] = []
	for entry in collection:
		if not entry is String or not RECIPES.has(entry) or next_discovered.has(entry):
			return false
		next_discovered.append(entry)
	for id in next_list:
		if id in MARKET_ART and not next_discovered.has(id):
			return false
	enabled = data.enabled
	_last_day = last
	_cycle = cycle
	_recommended = next_list
	_discovered = next_discovered
	return true

static func _whole(value: Variant, low: int, high: int) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var n := float(value)
	return is_finite(n) and n >= low and n <= high and floorf(n) == n
