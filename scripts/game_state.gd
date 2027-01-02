extends RefCounted
## Persistent, presentation-independent game state for the first farm prototype.
## Mutations belong here, not in the map, so a future network authority can own them.

const Rates = preload("res://scripts/market_rates.gd")
var _rates := Rates.new()
const DawnAuction=preload("res://scripts/dawn_auction.gd")
var auction:=DawnAuction.new()
var frontier:=false
const LivingCosts=preload("res://scripts/living_costs.gd")
var bills:=LivingCosts.new()
const FieldPlan=preload("res://scripts/field_plan.gd")
var fields:=FieldPlan.new()

func start_farm(legacy:=false)->void:
	if frontier:return
	frontier=true
	bills.financed=not legacy
	guardians.first_spring = DAYS_PER_YEAR + 1
	fields.start(legacy)
	if legacy:buildings.inherit_farm(self)
	else:buildings.start(self)

const PLOT_COUNT := 12
const LEGACY_PLOT_COUNT := 4
const EXTRA_PLOT_TARGET := 21
const GROW_SECONDS := 432.0
const SEED_PRICE := 100
const CROP_PRICE := 300
const MILK_PRICE := 270
const WOOD_PRICE := 100
const COW_SECONDS := 6.0
const TREE_SECONDS := 10.0
const SCHEMA_VERSION := 10
const LIFESTYLE_SCHEMA_VERSION := 9
const CropCare = preload("res://scripts/crop_care.gd")
var crop_care := CropCare.new(PLOT_COUNT)
const CALENDAR_SCHEMA_VERSION := 8
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const StreamFishing = preload("res://scripts/stream_fishing.gd")
const SquirrelFriend = preload("res://scripts/squirrel_friend.gd")
const SeasonalLetter = preload("res://scripts/seasonal_letter.gd")
const GuardianPet = preload("res://scripts/guardian_pet.gd")
const Rider = preload("res://scripts/rider.gd")
const Housing = preload("res://scripts/ranch_housing.gd")
const HOUSING_PRODUCTS := {
	7:"우유", 12:"달걀", 13:"양털", 14:"염소 우유", 15:"오리알", 16:"앙고라 털",
	17:"알파카 섬유", 18:"송로버섯", 32:"오골계 알", 33:"꿩 알"
}
var _housing := Housing.new()
const FieldCompanion=preload("res://scripts/field_companion.gd")
var companion:=FieldCompanion.new()
var guardians := GuardianPet.new()
var rider := Rider.new()
var letter := SeasonalLetter.new()
var squirrel := SquirrelFriend.new()
var kitchen := Kitchen.new()
var fishing := StreamFishing.new()
const VITALS_SCHEMA_VERSION := 7
const CROP_SCHEMA_VERSION := 6
const MINE_SCHEMA_VERSION := 5
const Expedition = preload("res://scripts/expedition.gd")
var mine := Expedition.new()
const Progress = preload("res://scripts/homestead_progress.gd")
var progress := Progress.new()
const LifeSkills = preload("res://scripts/life_skills.gd")
var life := LifeSkills.new()
const Cooperative = preload("res://scripts/cooperative.gd")
var coop := Cooperative.new()
const CropEnterprise=preload("res://scripts/crop_enterprise.gd")
var enterprise:=CropEnterprise.new()
const TrailFood=preload("res://scripts/trail_food.gd")
const Trail=preload("res://scripts/trail_walk.gd")
var trail:=Trail.new()
const MountainJournal=preload("res://scripts/mountain_journal.gd")
var mountain_journal:=MountainJournal.new()
var boss_seasons:Array[int]=[0,0,0]
var wild_days:Array[int]=[0,0]
var dive_day:=0
const Pathways=preload("res://scripts/pathways.gd")
var pathways:=Pathways.new()
const Household=preload("res://scripts/household.gd")
var household:=Household.new()
const Improvements=preload("res://scripts/improvements.gd")
const Garden=preload("res://scripts/garden.gd")
const SitePlan=preload("res://scripts/site_plan.gd")
const Interior=preload("res://scripts/interior.gd")
var site_plan:=SitePlan.new()
var interior:=Interior.new()
var garden:=Garden.new()
const Yard=preload("res://scripts/farmyard.gd")
const Wardrobe=preload("res://scripts/wardrobe.gd")
var yard:=Yard.new()
var wardrobe:=Wardrobe.new()
const Dure=preload("res://scripts/dure.gd")
var dure:=Dure.new()
var improvements:=Improvements.new()
const FamilyParty=preload("res://scripts/family_party.gd")
var party:=FamilyParty.new()
var table_day:=0
const Career=preload("res://scripts/career.gd")
var career:=Career.new()
const Civic=preload("res://scripts/civic_service.gd")
var civic:=Civic.new()
const Goblin=preload("res://scripts/goblin_friend.gd")
var goblin:=Goblin.new()
const FamilyLife=preload("res://scripts/family_life.gd")
var family:=FamilyLife.new()
const NeighborJobs=preload("res://scripts/neighbor_jobs.gd")
var jobs:=NeighborJobs.new()
const Council=preload("res://scripts/council.gd")
var council:=Council.new()
const Neighborhood=preload("res://scripts/neighborhood.gd")
var neighborhood:=Neighborhood.new()
const Hills=preload("res://scripts/hill_stamps.gd")
var hills:=Hills.new()
const Grasses=preload("res://scripts/wildgrass.gd")
var wildgrass:=Grasses.new()
const Heirloom=preload("res://scripts/heirloom.gd")
var heirloom:=Heirloom.new()
const WinterLog=preload("res://scripts/winter_log.gd")
var winter_log:=WinterLog.new()
const Rumors=preload("res://scripts/rumors.gd")
var rumors:=Rumors.new()
const Dives=preload("res://scripts/dive_log.gd")
var dives:=Dives.new()
const Sports=preload("res://scripts/sports.gd")
var sports:=Sports.new()
const Paddy=preload("res://scripts/paddy.gd")
var paddy:=Paddy.new()
const Travel=preload("res://scripts/local_travel.gd")
var travel:=Travel.new()

func train_class(id:String,amount:=1)->int:
	var old:=career.level()
	# Skills still share the original six career meters. Specialty days track
	# what was actually done, so diving never becomes a day spent fishing.
	if frontier and amount>0:
		pathways.record(id,day)
		neighborhood.record(day,id)
	var shared:String={"dive":"water","dungeon":"hunt"}.get(id,id)
	var got:=career.train(shared,amount,day)
	if got>0 and old!=career.level(): vitals.apply_level(career.level())
	return got

func learn_lesson(id:String)->String:
	return life.lesson(id)

func activate_skill(id:String)->String:
	return life.toggle(id,progress)

func forage_cost()->int:
	return maxi(0,life.cost("explore",FORAGE_STAMINA_COST,progress)-council.levels[3])
const Vitals = preload("res://scripts/player_vitals.gd")
var vitals := Vitals.new()
const EQUIPMENT := {
	"irrigator": {"title":"구리 물길", "effect":"파종 및 매일 자동 급수", "needs":{"copper":2,"wood":2}},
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
const GAME_MINUTES_PER_SECOND := 1.0
# Keep production save units stable: each unit represents ten game minutes.
# Changing the real-time clock ratio never changes game-day growth duration.
const PRODUCTION_GAME_MINUTES_PER_UNIT := 10.0
const WAKE_MINUTE := 360
const FORCED_SLEEP_MINUTE := 120
const LEGACY_FORCED_SLEEP_MINUTE := 240
const ACTIVE_MINUTES := 1200
const START_COINS := 400
const WORK_COST := {"hoe":4,"seed":2,"water":2,"sickle":3,"feed":2,"collect":3,"axe":8,"sapling":3,"fertilizer":2,"mill":3,"compost":3,"build":8}
const SKILL_MANA_COST := 5
const FORAGE_STAMINA_COST := 3
const FOODS := {
	"redbean_porridge": {"label":"동지팥죽","stamina":52,"health":12,"mana":18},
	"rice_ball": {"label":"보리주먹밥","stamina":25,"health":2,"mana":3},
	"carrot": {"label":"당근","stamina":20,"health":10,"mana":0},
	"springbell": {"label":"냉이","stamina":22,"health":4,"mana":5},
	"honeybean": {"label":"풋콩","stamina":24,"health":2,"mana":0},
	"ember_pumpkin": {"label":"단호박","stamina":28,"health":5,"mana":0},
	"frostleaf": {"label":"겨울배추","stamina":20,"health":3,"mana":8},
	"moonroot": {"label":"산더덕","stamina":16,"health":4,"mana":15},
	"milk": {"label":"우유","stamina":12,"health":16,"mana":4},
	"egg": {"label":"달걀","stamina":10,"health":4,"mana":0}
}
const FORAGE_CROPS := ["springbell","springbell","moonroot"]
const MAX_COINS := 1_000_000_000
const MAX_ITEM_COUNT := 1_000_000
const MAX_ITEM_TYPES := 128
const LEGACY_MAX_DAY := 1_000_000
const MAX_DAY := 4_000_000
const SEED_ID := "carrot_seed"
const CROP_ID := "carrot"
const FEED_ID := "feed"
const MILK_ID := "milk"
const MANURE_ID := "manure"
const COMPOST_ID := "compost"
const SAPLING_ID := "sapling"
const WOOD_ID := "wood"

# Prototype balance. Each stage lists the cost of expanding to the next one.
const HOME_STAGES := {
	1: {"label":"오두막", "rest_bonus":0, "coins":800, "needs":{WOOD_ID:6}},
	2: {"label":"산골집", "rest_bonus":5, "coins":3200, "needs":{WOOD_ID:14, "iron":3}},
	3: {"label":"너른 한옥", "rest_bonus":10, "coins":0, "needs":{}},
}

# One deterministic seven-day climate pattern per season, repeated four weeks. This makes weather
# predictable across saves and reloads without adding random persisted state.
const LEGACY_DAYS_PER_SEASON := 7
const DAYS_PER_SEASON := 28
const DAYS_PER_YEAR := 112
const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const WEATHER_PATTERNS := [
	["Clear", "Rain", "Clear", "Wind", "Rain", "Clear", "Wind"],
	["Clear", "Clear", "Rain", "Wind", "Clear", "Rain", "Clear"],
	["Wind", "Clear", "Rain", "Wind", "Clear", "Wind", "Rain"],
	["Snow", "Clear", "Snow", "Wind", "Snow", "Clear", "Snow"],
]
# A change of season never destroys an existing crop. Only starting a new
# planting or regrowth cycle is restricted to in-season days.
# For repeat crops the seed cost is paid once, and compost lasts one cycle.
const CROPS := {
	"potato": {"label":"감자", "seed":"potato_seed", "seed_price":100, "grow_days":3, "grow_seconds":432.0, "yield":1, "price":300, "source":"shop", "seasons":["Spring","Summer"], "color":"#CBAC74"},
	"corn": {"label":"찰옥수수", "seed":"corn_seed", "seed_price":145, "grow_days":4, "grow_seconds":576.0, "yield":1, "price":420, "source":"shop", "seasons":["Summer"], "color":"#F3CD64"},
	"buckwheat": {"label":"메밀", "seed":"buckwheat_seed", "seed_price":145, "grow_days":4, "grow_seconds":576.0, "yield":1, "price":420, "source":"shop", "seasons":["Summer","Autumn"], "color":"#D9C2DC"},
	"carrot": {"label":"당근", "seed":"carrot_seed", "seed_price":100, "grow_days":3, "grow_seconds":432.0, "yield":1, "price":300, "source":"shop", "seasons":["Spring","Summer","Autumn","Winter"], "color":"#F09240"},
	"springbell": {"label":"냉이", "seed":"springbell_seed", "seed_price":0, "grow_days":3, "grow_seconds":432.0, "yield":1, "price":380, "source":"forage", "seasons":["Spring"], "color":"#B9DB77"},
	"honeybean": {"label":"풋콩", "seed":"honeybean_seed", "seed_price":145, "grow_days":4, "grow_seconds":576.0, "yield":1, "price":420, "source":"shop", "seasons":["Summer"], "color":"#E7C85F"},
	"ember_pumpkin": {"label":"단호박", "seed":"ember_pumpkin_seed", "seed_price":190, "grow_days":5, "grow_seconds":720.0, "yield":1, "price":550, "source":"shop", "seasons":["Autumn"], "color":"#E16E52"},
	"frostleaf": {"label":"겨울배추", "seed":"frostleaf_seed", "seed_price":145, "grow_days":4, "grow_seconds":576.0, "yield":1, "price":420, "source":"shop", "seasons":["Winter"], "color":"#8DD9D4"},
	"moonroot": {"label":"산더덕", "seed":"moonroot_seed", "seed_price":0, "grow_days":5, "grow_seconds":720.0, "yield":1, "price":750, "source":"forage", "seasons":["Spring","Autumn"], "color":"#B58ADD"},
	"tomato": {"label":"방울토마토", "seed":"tomato_seed", "seed_price":310, "grow_days":4, "grow_seconds":576.0, "regrow_days":3, "harvests":3, "yield":1, "price":420, "source":"shop", "seasons":["Spring","Summer"], "color":"#ED5A48"},
	"cucumber": {"label":"오이", "seed":"cucumber_seed", "seed_price":190, "grow_days":3, "grow_seconds":432.0, "regrow_days":3, "harvests":3, "yield":1, "price":300, "source":"shop", "seasons":["Spring","Summer"], "color":"#499850"},
	"pepper": {"label":"풋고추", "seed":"pepper_seed", "seed_price":280, "grow_days":4, "grow_seconds":576.0, "regrow_days":4, "harvests":4, "yield":1, "price":420, "source":"shop", "seasons":["Summer","Autumn"], "color":"#6BAB41"},
	"lettuce": {"label":"상추", "seed":"lettuce_seed", "seed_price":115, "grow_days":2, "grow_seconds":288.0, "regrow_days":2, "harvests":4, "yield":1, "price":180, "source":"shop", "seasons":["Spring","Autumn"], "color":"#92CD57"},
	"zucchini": {"label":"애호박", "seed":"zucchini_seed", "seed_price":260, "grow_days":3, "grow_seconds":432.0, "regrow_days":2, "harvests":3, "yield":1, "price":300, "source":"shop", "seasons":["Summer","Autumn"], "color":"#B9CF59"},
	"onion": {"label":"양파", "seed":"onion_seed", "seed_price":145, "grow_days":4, "grow_seconds":576.0, "yield":1, "price":420, "source":"shop", "seasons":["Spring","Summer"], "color":"#EFAB48"},
}

# Old saves stored remaining real-time seconds using these prototype maxima.
const LEGACY_CROP_SECONDS := {"carrot":5.0,"springbell":8.0,"honeybean":10.0,"ember_pumpkin":16.0,"frostleaf":11.0,"moonroot":14.0}
const SPECIAL_CROPS := {"rainroot":420, "sunfruit":440, "amber_carrot":470, "frost_carrot":500}
# Optional community contracts have stable IDs (their array indices). Each can
# be redeemed once only; neither seasons nor weather lock contract completion.
const ORDERS := [
	{"title": "마을 채소 꾸러미", "needs": {"carrot": 2, "egg": 2}, "reward": 1040},
	{"title": "정겨운 아침 식탁", "needs": {"milk": 2, "egg": 3}, "reward": 1080},
	{"title": "목재 배달", "needs": {"wood": 4}, "reward": 520},
	{"title": "마을 텃밭 지원", "needs": {"compost": 3, "wood": 2}, "reward": 490},
	{"title": "초원의 장터", "needs": {"wool": 2, "goat_milk": 2}, "reward": 1640},
	{"title": "호숫가 장터", "needs": {"duck_egg": 4, "angora_wool": 2}, "reward": 1510},
	{"title": "산자락 장터", "needs": {"alpaca_fiber": 4, "truffle": 2}, "reward": 2700},
	{"title": "우리 마을 축제", "needs": {"milk": 1, "egg": 1, "wool": 1, "goat_milk": 1, "duck_egg": 1, "angora_wool": 1, "alpaca_fiber": 1, "truffle": 1, "carrot": 2, "wood": 2}, "reward": 3550},
]

# Recurring commissions encourage different products each season. Claim IDs
# are their stable indexes within each season; only one season cycle is stored.
const SEASONAL_ORDERS := {
	"Spring": [
		{"title":"봄나물 장터", "needs":{"springbell":4,"egg":2}, "reward":2220},
		{"title":"산더덕 텃밭 꾸러미", "needs":{"moonroot":2,"wood":2,"compost":1}, "reward":2280},
	],
	"Summer": [
		{"title":"여름 풋콩 장터", "needs":{"honeybean":6,"milk":2}, "reward":3980},
		{"title":"여름 나들이 꾸러미", "needs":{"honeybean":3,"duck_egg":2,"wood":2}, "reward":2200},
	],
	"Autumn": [
		{"title":"가을 단호박 잔치", "needs":{"ember_pumpkin":2,"wood":2}, "reward":1690},
		{"title":"가을 산더덕 장터", "needs":{"moonroot":2,"wool":1}, "reward":2380},
	],
	"Winter": [
		{"title":"겨울 김장 꾸러미", "needs":{"frostleaf":4,"milk":2}, "reward":2890},
		{"title":"겨울 공방 보급", "needs":{"frostleaf":2,"wood":3,"iron":1}, "reward":1820},
	],
}

# Each extra animal has its own ownership, timer and output. These are
# temporary gameplay values for testing the diverse livestock economy.
const LEGACY_LIVESTOCK_TARGETS := [12,13,14,15,16,17,18]
const LIVESTOCK := {
	12: {"name": "Chicken", "product": "egg", "label": "egg", "price": 95, "feed": 1, "seconds": 4.0, "yield": 2, "manure": 1, "wood": 0, "verb": "gather"},
	13: {"name": "Sheep", "product": "wool", "label": "wool", "price": 330, "feed": 1, "seconds": 9.0, "yield": 1, "manure": 1, "wood": 2, "verb": "shear"},
	14: {"name": "Goat", "product": "goat_milk", "label": "goat milk", "price": 300, "feed": 1, "seconds": 7.0, "yield": 1, "manure": 1, "wood": 2, "verb": "milk"},
	15: {"name": "Duck", "product": "duck_egg", "label": "duck egg", "price": 115, "feed": 1, "seconds": 6.0, "yield": 2, "manure": 1, "wood": 2, "verb": "gather"},
	16: {"name": "Angora rabbit", "product": "angora_wool", "label": "angora wool", "price": 350, "feed": 1, "seconds": 8.0, "yield": 1, "manure": 1, "wood": 2, "verb": "shear"},
	17: {"name": "Alpaca", "product": "alpaca_fiber", "label": "alpaca fiber", "price": 250, "feed": 2, "seconds": 12.0, "yield": 2, "manure": 1, "wood": 4, "verb": "shear"},
	18: {"name": "Pig", "product": "truffle", "label": "truffle", "price": 540, "feed": 2, "seconds": 14.0, "yield": 1, "manure": 2, "wood": 4, "verb": "collect"},
	32: {"name":"오골계","product":"silkie_egg","label":"오골계 알","price":150,"feed":1,"seconds":8.0,"yield":2,"manure":1,"wood":2,"verb":"gather"},
	33: {"name":"꿩","product":"pheasant_egg","label":"꿩 알","price":220,"feed":1,"seconds":10.0,"yield":1,"manure":1,"wood":4,"verb":"gather"},
}

enum CropState { EMPTY, PLANTED, WATERED, RIPE }
enum TreeState { EMPTY, GROWING, MATURE }
enum CowState { HUNGRY, PROCESSING, READY }

var coins: int = START_COINS
var home_level: int = 1
var snowman_stage := 0
var tool_grade := 1
const FRUIT_PRICES:={"apple":340,"peach":385,"pear":410}
const VILLAGE_GEAR:={"saw":1400,"irrigator":1000,"separator":1900}
const VILLAGE_NURSERY:={"fruit_sapling":280,"sapling":90}

func can_capacity()->int:
	return [6,12,24][tool_grade-1]

# A visit is short-lived. Proximity, shop and inventory are checked again
# at settlement. No permissions or pending purchases go into a save file.
func _at_counter(counter,shops:Array)->bool:
	return is_instance_valid(counter) and counter.has_method("serves") and counter.serves(self,shops)

func buy_supply(counter,id:String,quantity:int)->String:
	if not frontier or not _at_counter(counter,["feed"] if id in VILLAGE_GEAR else ["seeds"]):
		return "마을 가게에서만 살 수 있어요."
	if id not in VILLAGE_GEAR and id not in VILLAGE_NURSERY:return "가게에 없는 상품입니다."
	if quantity<1 or quantity>MAX_ITEM_COUNT:return "수량을 확인해 주세요."
	if id in VILLAGE_GEAR and (item_count(id)>0 or quantity!=1):return "장비는 한 개만 쓸 수 있어요."
	var cost:=quantity*int(VILLAGE_GEAR.get(id,VILLAGE_NURSERY.get(id,0)))
	if coins<cost:return "돈이 부족합니다."
	if not add_item(id,quantity):return "가방에 자리가 없어요."
	coins-=cost
	return "구매 완료 · −%d원"%cost

func trade_in(counter,id:String,quantity:int)->String:
	if not frontier or not _at_counter(counter,["feed"] if id in VILLAGE_GEAR else ["seeds"]):
		return "마을 가게에서만 팔 수 있어요."
	var prices:=buyback_prices()
	if not prices.has(id):return "이 품목은 되팔 수 없어요."
	var before:=coins
	var info:=_sell_at({id:quantity},prices)
	if coins>before and id=="irrigator":auto_reap=false
	return info

func buyback_prices()->Dictionary:
	var prices:={}
	for spec in CROPS.values():
		if spec.source=="shop":prices[spec.seed]=floori(spec.seed_price*0.5)
	for table in [VILLAGE_GEAR,VILLAGE_NURSERY]:
		for id in table:prices[id]=floori(table[id]*0.5)
	return prices

func grade_cost(with_materials:bool)->int:
	if not TOOL_UPGRADES.has(tool_grade):return 0
	var plan:Dictionary=TOOL_UPGRADES[tool_grade]
	var cost:int=plan.price
	if with_materials:
		var prices:=sale_prices()
		for id in plan.needs:cost+=ceili(prices[id]*1.25)*int(plan.needs[id])
	return cost

var game_day: int = 0 # Last day of the market yut cast.
var mushroom_day := 0
var auto_reap := false
const Belt = preload("res://scripts/toolbelt.gd")
const TOOL_UPGRADES := {
	1:{"price":800,"needs":{"wood":2,"iron":2}},
	2:{"price":3200,"needs":{"wood":4,"iron":4,"copper":3}}
}

func tool_label(id: String) -> String:
	if id=="hoe": return ["작은 호미","강철 호미","동력 관리기"][tool_grade-1]
	if id=="sickle": return ["손낫","강철 낫","전동 수확기"][tool_grade-1]
	return Belt.name_for(id)

func upgrade_tools(counter=null,with_materials:=false) -> String:
	if (frontier or with_materials) and not _at_counter(counter,["feed"]):return "마을 철물점에서 농기구를 개량할 수 있어요."
	if not TOOL_UPGRADES.has(tool_grade): return "동력 장비까지 갖추었습니다."
	var upgrade: Dictionary = TOOL_UPGRADES[tool_grade]
	var cost:=grade_cost(with_materials)
	if coins < cost: return "개량 비용이 부족합니다."
	if not with_materials and not _exchange(upgrade.needs,{}): return "개량에 필요한 재료가 부족합니다."
	coins -= cost
	tool_grade += 1
	return "%s · %s 장착 완료" % [tool_label("hoe"),tool_label("sickle")]

func mushroom_action() -> String:
	if mushroom_day==0:
		if day>MAX_DAY-3: return "표고를 키울 날이 부족합니다."
		if not _exchange({"wood":2},{}): return "표고 원목을 만들려면 목재 2개가 필요합니다."
		mushroom_day=day
		life.record("forest")
		train_class("forest")
		return "표고 종균을 심었습니다. 사흘 뒤 수확하세요."
	if day<mushroom_day+3: return "표고버섯 수확까지 %d일" % (mushroom_day+3-day)
	if not _exchange({},{"shiitake":2}): return "가방에 표고버섯을 담을 자리가 부족합니다."
	mushroom_day=0
	life.record("forest")
	train_class("forest")
	return "표고버섯 2개를 수확했습니다."

func toggle_auto_reap() -> String:
	if tool_grade!=3 or item_count("irrigator")==0: return "동력 장비와 구리 물길이 필요합니다."
	auto_reap=not auto_reap
	return "새벽 자동 수확을 켰습니다. 익은 작물은 가방에 담습니다." if auto_reap else "새벽 자동 수확을 껐습니다."

func mechanize(target: int) -> String:
	var plot := plot_index(target)
	if plot<0: return "작업할 밭에 가까이 서세요."
	if tool_grade!=3: return "마을 철물점에서 동력 장비를 마련하세요." if frontier else "수첩의 공방에서 동력 장비를 마련하세요."
	var task := contextual_tool(target)
	var labels := {"hoe":"밭갈이","water":"물주기","sickle":"수확"}
	if not labels.has(task): return "갈 땅이나 물 줄 작물, 다 익은 작물 앞에서 사용하세요."
	var first := 0 if plot<LEGACY_PLOT_COUNT else LEGACY_PLOT_COUNT
	var size := LEGACY_PLOT_COUNT if first==0 else PLOT_COUNT-first
	var count := 0
	for offset in range(size):
		var t := plot_target(first + (plot-first+offset)%size)
		if frontier and plot_index(t)>=4+fields.beds.size():continue
		if contextual_tool(t)!=task: continue
		if not vitals.can_spend(work_cost(t),0): break
		perform_action(t)
		if contextual_tool(t)!=task: count+=1
	if count==0 and frontier and task=="water" and fields.water==0:return "우물 또는 연못에서 물을 떠 오세요."
	if count==0: return "작업할 수 없습니다. 기력과 가방을 확인하세요."
	return "동력 %s · %d칸 완료" % [labels[task],count]

var crop_states: Array[int] = [CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY, CropState.EMPTY]
var crop_timers: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
# One-based cycle for repeating crops, zero for one-off crops and empty plots.
var _repeat_rounds: Array[int] = []
var selected_crop: String = CROP_ID
var tilled: Array[bool] = [true, true, true, true, false, false, false, false, false, false, false, false]
var auto_sleep_serial := 0
var _forage_day := 0
var _hillside_day := 0
var _forage_claimed: Array[int] = []
var crop_ids: Array[String] = ["", "", "", "", "", "", "", "", "", "", "", ""]
var day: int = 1
var minute_of_day: int = 360
var _clock_fraction: float = 0.0
var _inventory: Dictionary = {SEED_ID: 4, SAPLING_ID: 2, "rice_ball": 2}
var tree_states: Array[int] = [TreeState.EMPTY, TreeState.EMPTY]
var tree_timers: Array[float] = [0.0, 0.0]
const FarmBuildings=preload("res://scripts/farm_buildings.gd")
var buildings:=FarmBuildings.new()
var cow_state: int = CowState.HUNGRY
var cow_timer: float = 0.0
var compost_built: bool = false
var barn_upgraded: bool = false
var fertilized: Array[bool] = [false, false, false, false, false, false, false, false, false, false, false, false]
var _livestock: Dictionary = _default_livestock()
var _completed_orders: Array[int] = []
var _seasonal_claim_cycle := -1
var _seasonal_claimed: Array[int] = []

func _init() -> void:
	_repeat_rounds.resize(PLOT_COUNT)
	_repeat_rounds.fill(0)
	mine.bind_vitals(vitals)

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

func buy_seeds(id: String, quantity: int,counter=null) -> String:
	if frontier and not _at_counter(counter,["seeds","market"]):return "동쪽 마을 마트에서 씨앗을 살 수 있어요."
	# Purchases are allowed all year. The season limits planting, not storage.
	if not CROPS.has(id) or quantity <= 0 or quantity > MAX_ITEM_COUNT:
		return "올바른 씨앗과 수량을 선택하세요."
	var spec: Dictionary = CROPS[id]
	if spec.source != "shop":
		return "채집으로만 얻을 수 있는 씨앗입니다."
	var cost: int = quantity * int(spec.seed_price)
	if coins < cost:
		return "씨앗을 구입할 돈이 부족합니다."
	if not add_item(spec.seed, quantity):
		return "씨앗을 더 보관할 수 없습니다."
	coins -= cost
	return "%s 씨앗 %d개 구입 · -%d원" % [spec.label, quantity, cost]

static func production_real_seconds(timer: float) -> float:
	return timer * PRODUCTION_GAME_MINUTES_PER_UNIT / GAME_MINUTES_PER_SECOND

func crop_time_text(index: int) -> String:
	if index < 0 or index >= PLOT_COUNT:
		return ""
	var minutes := ceili(crop_timers[index] * PRODUCTION_GAME_MINUTES_PER_UNIT)
	var days := floori(float(minutes) / MINUTES_PER_DAY)
	var hours := floori(float(minutes % MINUTES_PER_DAY) / 60.0)
	return "%d일 %d시간" % [days, hours] if days > 0 else "%d시간 %d분" % [hours, minutes % 60]

func harvest_round(index: int) -> int:
	if index < 0 or index >= PLOT_COUNT or crop_states[index] == CropState.EMPTY:
		return 0
	return maxi(1, _repeat_rounds[index])

func crop_cycle_days(index: int) -> int:
	var round_no := harvest_round(index)
	if round_no == 0:
		return 0
	var spec: Dictionary = CROPS[crop_ids[index]]
	return int(spec.regrow_days) if round_no > 1 else int(spec.grow_days)

static func _cycle_duration(spec: Dictionary, round_no: int) -> float:
	if round_no <= 1:
		return float(spec.grow_seconds)
	return float(spec.regrow_days) * MINUTES_PER_DAY / PRODUCTION_GAME_MINUTES_PER_UNIT

func _initial_water(plot: int) -> void:
	crop_states[plot] = CropState.WATERED
	crop_care.water(plot, day)
	crop_timers[plot] = _cycle_duration(CROPS[crop_ids[plot]], _repeat_rounds[plot]) * progress.speed_multiplier("farm")

# Shared transactional sowing. Helpers never change the equipped seed.
func _sow_plot(plot:int,id:String)->bool:
	if plot<0 or plot>=PLOT_COUNT or not tilled[plot] or crop_states[plot]!=CropState.EMPTY:return false
	if not can_plant(id) or not remove_item(CROPS[id].seed,1):return false
	crop_ids[plot]=id
	_repeat_rounds[plot]=1 if CROPS[id].has("harvests") else 0
	_begin_growth(plot)
	return true

func _begin_growth(plot: int) -> void:
	crop_care.begin(plot, day)
	crop_states[plot] = CropState.PLANTED
	crop_timers[plot] = 0.0
	if weather_name() == "Rain" or item_count("irrigator") > 0:
		_initial_water(plot)

func can_regrow(plot: int) -> bool:
	if plot < 0 or plot >= PLOT_COUNT or _repeat_rounds[plot] == 0:
		return false
	var spec: Dictionary = CROPS[crop_ids[plot]]
	if _repeat_rounds[plot] >= int(spec.harvests):
		return false
	# If a ripe plant is left unattended for several seasons it still yields
	# once, but its dormant stalk cannot restart next year.
	var start: int = crop_care.plots[plot].start
	if start < 1 or day < start or day - start >= DAYS_PER_YEAR:
		return false
	var first := floori(float(start - 1) / DAYS_PER_SEASON)
	var current := floori(float(day - 1) / DAYS_PER_SEASON)
	for season in range(first, current + 1):
		if not SEASONS[season % SEASONS.size()] in spec.seasons:
			return false
	return true

func crop_needs_care(index: int) -> bool:
	return index >= 0 and index < PLOT_COUNT and crop_states[index] == CropState.WATERED and crop_care.needs_water(index, day)

func crop_care_text(index: int) -> String:
	if not crop_care.tracked(index):
		return "기존 작물"
	var p: Dictionary = crop_care.plots[index]
	var needed := CropCare.target_days(crop_cycle_days(index))
	return "관리 %d/%d일" % [mini(int(p.count), needed), needed]

func crop_bonus(index: int) -> int:
	if not crop_care.tracked(index) or crop_states[index] != CropState.RIPE:
		return 0
	var matured: int = crop_care.plots[index].ripe
	if matured < 1:
		return 0
	return crop_care.bonus(index, crop_cycle_days(index), weather_for_day(matured))

func crop_growth_ratio(index: int) -> float:
	if index < 0 or index >= PLOT_COUNT or not CROPS.has(crop_ids[index]):
		return 0.0
	if crop_states[index] == CropState.RIPE:
		return 1.0
	if crop_states[index] != CropState.WATERED:
		return 0.0
	return clampf(1.0 - crop_timers[index] / _cycle_duration(CROPS[crop_ids[index]], _repeat_rounds[index]), 0.0, 1.0)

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
		return not frontier or buildings.has_cow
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

# Building-centred ranch management. The legacy single-animal routines remain
# available for previous save/test integrations; the new building UI only calls
# these methods, so construction and animal purchases are separate decisions.
func housing_level(id: String) -> int:
	if not Housing.SPECS.has(id):
		return 0
	if _housing.levels.has(id):
		return int(_housing.levels[id])
	for target in Housing.SPECS[id].targets:
		if animal_owned(target):
			return 1
	return 0

func housing_built(id: String) -> bool:
	return housing_level(id) > 0

func housing_capacity(id: String) -> int:
	if frontier and id=="coop" and buildings.in_yard(self) and housing_level(id)==1:return 2
	return int(Housing.SPECS[id].capacity) * housing_level(id) if Housing.SPECS.has(id) else 0

func housing_count(id: String) -> int:
	var count := 0
	if not Housing.SPECS.has(id):
		return count
	for target in Housing.SPECS[id].targets:
		count += animal_count(target)
	return count

func animal_count(target: int) -> int:
	return (1 if animal_owned(target) else 0) + _housing.extra_count(target)

func animal_members(target: int) -> Array:
	var result: Array = []
	if animal_owned(target):
		result.append({"state":animal_state(target), "timer":animal_timer(target)})
	result.append_array(_housing.members(target))
	return result

func housing_price(target: int) -> int:
	return int(Housing.PRICES.get(target,0))

func housing_build(id: String) -> String:
	if not Housing.SPECS.has(id):
		return "등록되지 않은 축사입니다."
	if housing_built(id):
		return "이미 건설된 축사입니다."
	var spec: Dictionary = Housing.SPECS[id]
	var effort:=_equipped_cost("build",int(WORK_COST.build))
	if not vitals.can_spend(effort):
		return "기력이 부족합니다."
	var fee:=buildings.charge(id,false) if frontier else 0
	if coins<fee:return "건축비 %d원이 필요합니다."%fee
	if not remove_item(WOOD_ID,int(spec.wood)):
		return "목재 %d개가 필요합니다." % int(spec.wood)
	coins-=fee
	_housing.levels[id] = 1
	vitals.spend(effort)
	return "%s 건설 완료 · %d마리 사육 가능" % [spec.label,housing_capacity(id)]

func housing_upgrade(id: String) -> String:
	if not housing_built(id):
		return "먼저 축사를 건설하세요."
	if housing_level(id) >= 2:
		return "이미 최대 수용량입니다."
	var spec: Dictionary = Housing.SPECS[id]
	var effort:=_equipped_cost("build",int(WORK_COST.build))
	if not vitals.can_spend(effort):
		return "기력이 부족합니다."
	if frontier and id=="coop" and not buildings.legacy and housing_count(id)<2:
		return "먼저 두 마리를 입식하세요. 확장하면 동쪽 목장으로 옮겨요."
	var fee:=buildings.charge(id,true) if frontier else 0
	if coins<fee:return "확장비 %d원이 필요합니다."%fee
	if not remove_item(WOOD_ID,int(spec.upgrade_wood)):
		return "목재 %d개가 필요합니다." % int(spec.upgrade_wood)
	coins-=fee
	if id=="coop" and buildings.in_yard(self):site_plan.clear("coop")
	_housing.levels[id] = 2
	vitals.spend(effort)
	if frontier and id=="coop" and not buildings.legacy:return "동쪽 목장으로 닭장을 옮겼어요. 야생동물에 대비해 철망을 보강하세요."
	return "%s 확장 완료 · %d마리 사육 가능" % [spec.label,housing_capacity(id)]

func housing_buy(target: int) -> String:
	var id := Housing.group_for(target)
	if not housing_built(id):
		return "먼저 해당 축사를 건설하세요."
	if housing_count(id) >= housing_capacity(id):
		return "축사가 가득 찼습니다. 확장 후 입주시키세요."
	var price := housing_price(target)
	if coins < price:
		return "%d원이 필요합니다." % price
	if animal_owned(target):
		_housing.add_member(target)
	elif target==7:
		buildings.has_cow=true
	else:
		_livestock[str(target)] = {"owned":true,"state":CowState.HUNGRY,"timer":0.0}
	coins -= price
	return "%s 한 마리가 입주했습니다. (%d/%d마리)" % [Housing.NAMES[target],housing_count(id),housing_capacity(id)]

func livestock_time()->float:
	return progress.speed_multiplier("ranch")/improvements.barn_speed(_season_index()==1)

func _housing_production_spec(target: int) -> Dictionary:
	if target == 7:
		return {"product":MILK_ID,"feed":1,"seconds":COW_SECONDS,"yield":1,"manure":1}
	return LIVESTOCK.get(target,{})

func _housing_set_member(target: int, index: int, status: int, timer: float) -> void:
	if index == 0:
		if target == 7:
			cow_state = status
			cow_timer = timer
		else:
			_livestock[str(target)].state = status
			_livestock[str(target)].timer = timer
	else:
		var extra: Dictionary = _housing.extras[str(target)][index-1]
		extra.state = status
		extra.timer = timer

func _housing_member_indexes(target: int, status: int) -> Array[int]:
	var result: Array[int] = []
	var members := animal_members(target)
	for i in range(members.size()):
		if int(members[i].state) == status:
			result.append(i)
	return result

func _equipped_cost(tool:String,cost:int)->int:
	if cost<=1:return cost
	return maxi(1,cost-wardrobe.discount(tool,weather_name()))

func _housing_stamina(tool: String, count: int) -> int:
	return _equipped_cost(tool,pathways.effort("ranch",life.cost("ranch",int(WORK_COST[tool])-guardians.work_discount(tool,false,true),progress)))*count

## Indexes follow animal_members(), including the original animal at zero.
func housing_care(target: int, member_index: int) -> String:
	var members := animal_members(target)
	if member_index < 0 or member_index >= members.size():
		return "해당 가축을 찾을 수 없습니다."
	var member: Dictionary = members[member_index]
	match member.state:
		CowState.HUNGRY:
			return _housing_feed_members(target,[member_index],true)
		CowState.READY:
			return _housing_collect_members(target,[member_index],true)
		CowState.PROCESSING:
			return "%s 생산 중 · %d초 남음" % [HOUSING_PRODUCTS[target],ceili(production_real_seconds(member.timer))]
	return "가축의 상태를 확인할 수 없습니다."

func housing_feed(target: int) -> String:
	return _housing_feed_members(target,_housing_member_indexes(target,CowState.HUNGRY))

func _housing_feed_members(target: int, hungry: Array[int], individual: bool = false) -> String:
	if frontier and buildings.torn and Housing.group_for(target)=="coop":return "먼저 닭장 앞 E로 철망을 고쳐 주세요."
	if hungry.is_empty():
		return "먹이가 필요한 가축이 없습니다."
	var spec := _housing_production_spec(target)
	var count := hungry.size()
	var cost := _housing_stamina("feed",count)
	if not vitals.can_spend(cost):
		return "기력 %d가 필요합니다." % cost
	var feed_count := count*int(spec.feed)
	if not remove_item(FEED_ID,feed_count):
		return "사료 %d개가 필요합니다." % feed_count
	var timer := float(spec.seconds)*livestock_time()
	for index in hungry:
		_housing_set_member(target,index,CowState.PROCESSING,timer)
	vitals.spend(cost)
	life.record("ranch",count)
	train_class("ranch",count)
	if individual:
		return "%s 먹이 주기 완료 · 사료 %d개 사용 · %s 생산 시작" % [Housing.NAMES[target],feed_count,HOUSING_PRODUCTS[target]]
	return "%s %d마리 먹이 주기 완료 · 사료 %d개 사용" % [Housing.NAMES[target],count,feed_count]

func housing_collect(target: int) -> String:
	return _housing_collect_members(target,_housing_member_indexes(target,CowState.READY))

func challenge_animal(target:int,slot:int,success:bool)->String:
	var ready:=_housing_member_indexes(target,CowState.READY)
	if slot not in ready:return "이 가축은 지금 수확할 수 없어요."
	var chosen:Array[int]=[slot]
	return _housing_collect_members(target,chosen,true,success)

func _housing_collect_members(target: int, ready: Array[int], individual: bool = false, skilled:bool=false) -> String:
	if ready.is_empty():
		return "수집할 생산품이 없습니다."
	var spec := _housing_production_spec(target)
	var count := ready.size()
	var cost := _housing_stamina("collect",count)
	var mana:=SKILL_MANA_COST if skilled else 0
	if vitals.mana<mana:return "마나가 부족합니다."
	if not vitals.can_spend(cost):
		return "기력 %d가 필요합니다." % cost
	var product_count := int(skilled)+count*(int(spec["yield"])+int(barn_upgraded)+progress.yield_bonus("ranch") + career.bonus("ranch") + pathways.produce("ranch")+guardians.ranch_yield())
	var manure_count := count*int(spec.manure)
	var product: String = spec.product
	if not _exchange({},{product:product_count,MANURE_ID:manure_count}):
		return "보관함의 여유 공간이 부족합니다."
	for index in ready:
		_housing_set_member(target,index,CowState.HUNGRY,0.0)
	vitals.spend(cost,mana)
	progress.record("ranch",count)
	life.record("ranch",count)
	train_class("ranch",count)
	if skilled and frontier:career.note_challenge(day)
	var note := guardians.record("jujak",day)
	if skilled:note="숙련 보상 +1  "+note
	if individual:
		return _guardian_note("%s %d개 · 분뇨 %d개 수집" % [HOUSING_PRODUCTS[target],product_count,manure_count],note)
	return _guardian_note("%s %d마리 생산품 %d개 · 분뇨 %d개 수집" % [Housing.NAMES[target],count,product_count,manure_count],note)

func _animal_hint(target: int) -> String:
	var spec: Dictionary = LIVESTOCK[target]
	if not animal_owned(target):
		return "E  Build %s pen (%d wood)" % [spec.name.to_lower(), spec.wood]
	match animal_state(target):
		CowState.HUNGRY: return "E  Feed %s (%d feed)" % [spec.name.to_lower(), spec.feed]
		CowState.PROCESSING: return "%s resting... %d sec" % [spec.name, ceili(production_real_seconds(animal_timer(target)))]
		CowState.READY: return "E  %s %s + manure" % [spec.verb.capitalize(), spec.label]
	return "Invalid livestock state."

func _animal_action(target: int, bonus: int = 0) -> String:
	var spec: Dictionary = LIVESTOCK[target]
	var entry: Dictionary = _livestock[str(target)]
	if not entry.owned:
		var group := Housing.group_for(target)
		if housing_built(group) and housing_count(group) >= housing_capacity(group):
			return "축사가 가득 찼습니다."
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
			entry.timer = float(spec.seconds) * livestock_time()
			return "%s fed. Come back in %d seconds." % [spec.name, ceili(production_real_seconds(entry.timer))]
		CowState.PROCESSING:
			return "%s is resting." % spec.name
		CowState.READY:
			var product: String = spec.product
			var quantity := int(spec["yield"]) + (1 if barn_upgraded else 0) + bonus + progress.yield_bonus("ranch") + career.bonus("ranch") + pathways.produce("ranch") + guardians.ranch_yield()
			var manure_count: int = spec.manure
			if not _exchange({}, {product: quantity, MANURE_ID: manure_count}):
				return "%s or manure inventory is full." % spec.label.capitalize()
			entry.state = CowState.HUNGRY
			entry.timer = 0.0
			progress.record("ranch")
			var support := guardians.record("jujak", day)
			var finished: String = {"gather": "Gathered", "collect": "Collected", "shear": "Sheared", "milk": "Milked"}[spec.verb]
			return _guardian_note("%s %s: %d %s and %d manure." % [finished, spec.name.to_lower(), quantity, spec.label, manure_count], support)
	return "Invalid livestock state."

static func _season_for_day(value: int) -> int:
	return posmod(floori(float(value - 1) / float(DAYS_PER_SEASON)), SEASONS.size())

func _season_index() -> int:
	return _season_for_day(day)

func season_name() -> String:
	return SEASONS[_season_index()]

func season_day() -> int:
	return posmod(day - 1, DAYS_PER_SEASON) + 1

static func weather_for_day(value: int) -> String:
	var season := _season_for_day(value)
	return WEATHER_PATTERNS[season][posmod(value - 1, DAYS_PER_SEASON) % LEGACY_DAYS_PER_SEASON]

func weather_name() -> String:
	return weather_for_day(day)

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
		return "알 수 없는 마을 의뢰입니다."
	if order_completed(index):
		return "이미 완료한 마을 의뢰입니다."
	var order: Dictionary = ORDERS[index]
	if not _order_has_items(index):
		return "납품 재료 부족 · " + str(order.title) + "."
	var reward: int = order.reward
	if coins > MAX_COINS - reward:
		return "보유 가능한 최대 금액을 초과합니다."
	if not _exchange(order.needs, {}):
		return "의뢰를 완료할 수 없습니다."
	coins += reward
	_completed_orders.append(index)
	if frontier:neighborhood.neighbor(day)
	return "%s 의뢰 완료 · +%d원" % [order.title, reward]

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
	if frontier:neighborhood.neighbor(day)
	var cycle := _season_cycle()
	if _seasonal_claim_cycle != cycle:
		_seasonal_claim_cycle = cycle
		_seasonal_claimed.clear()
	_seasonal_claimed.append(index)
	return "%s 의뢰 완료 · +%d원" % [order.title, reward]

func action_hint(target: int) -> String:
	if LIVESTOCK.has(target):
		return _animal_hint(target)
	match target:
		4:
			return "동쪽 마을 마트에서 씨앗 구입" if frontier else "E  씨앗 상점 열기"
		5:
			return "동쪽 마을 마트에서 수확물 판매" if frontier else "E  Open market - choose goods"
		6:
			return "E  Mill 1 carrot into %d feed" % (2 + item_count("separator"))
		7:
			match cow_state:
				CowState.HUNGRY: return "E  Feed cow (1 feed)"
				CowState.PROCESSING: return "Cow resting... %d sec" % ceili(production_real_seconds(cow_timer))
				CowState.READY: return "E  Collect milk + manure"
		8, 9:
			var index := target - 8
			match tree_states[index]:
				TreeState.EMPTY: return "E  Plant sapling"
				TreeState.GROWING: return "Tree growing... %d sec" % ceili(production_real_seconds(tree_timers[index]))
				TreeState.MATURE: return "E  Harvest wood + sapling"
		10:
			return "E  Make compost (1 manure)" if compost_built else "E  Build compost bin (2 wood)"
		11:
			return "Barn upgraded" if barn_upgraded else "E  Upgrade barn (2 wood)"
	var plot := plot_index(target)
	if plot >= 0:
		var fertilizer_hint := "   F 퇴비" if not fertilized[plot] else "   [퇴비 사용]"
		if crop_states[plot] == CropState.EMPTY:
			if not tilled[plot]:
				return "E  밭 갈기 · 스태미너 %d" % work_cost(target)
			return "E  %s 파종 · 계절 확인" % CROPS[selected_crop].label if not can_plant(selected_crop) else "E  %s 씨앗 심기" % CROPS[selected_crop].label
		var spec: Dictionary = CROPS[crop_ids[plot]]
		var label: String = spec.label
		if _repeat_rounds[plot] > 0:
			label += " %d/%d차" % [_repeat_rounds[plot], spec.harvests]
		match crop_states[plot]:
			CropState.PLANTED: return "E  %s 물 주기" % label + fertilizer_hint
			CropState.WATERED: return ("E  오늘 물 주기 · " if crop_needs_care(plot) else "") + "%s · %s · %s" % [label, crop_time_text(plot), crop_care_text(plot)] + fertilizer_hint
			CropState.RIPE:
				var harvest_hint := "E  %s 수확" % label
				if not frontier:
					harvest_hint = "E  %s %d개 수확" % [label, int(spec.yield) + int(fertilized[plot]) + progress.yield_bonus("farm") + career.bonus("farm") + pathways.produce("farm") + maxi(0,improvements.level("tools")-1) + crop_bonus(plot) + guardians.farming_yield()]
				var special := _special_crop_id() if crop_ids[plot] == CROP_ID else ""
				if not special.is_empty():
					harvest_hint += " + 특수 작물"
				if _repeat_rounds[plot] > 0:
					harvest_hint += " · 재수확 가능" if can_regrow(plot) else " · 마지막 수확"
				return harvest_hint
	return "Explore your farm"

func fertilize_plot(index: int) -> String:
	if index < 0 or index >= PLOT_COUNT:
		return "Stand near a planted crop."
	if crop_states[index] != CropState.PLANTED and crop_states[index] != CropState.WATERED:
		return "Only planted or watered crops can be fertilized."
	if fertilized[index]:
		return "This crop is already fertilized."
	var cost := life.cost("farm",int(WORK_COST.fertilizer) - guardians.work_discount("fertilizer",true,false),progress)
	cost=_equipped_cost("fertilizer",cost)
	if not vitals.can_spend(cost):
		return "스태미너가 부족합니다."
	if not remove_item(COMPOST_ID, 1):
		return "You need 1 compost."
	fertilized[index] = true
	vitals.spend(cost)
	life.record("farm")
	train_class("farm")
	return "퇴비 사용 완료 · %s %d개를 수확합니다." % [CROPS[crop_ids[index]].label, int(CROPS[crop_ids[index]].yield) + 1 + progress.yield_bonus("farm") + career.bonus("farm") + pathways.produce("farm") + maxi(0,improvements.level("tools")-1) + guardians.farming_yield()]

# A detached catalog shared by selective and legacy sell-all transactions.
# The village mart pays for cooled produce. Auction bids, stalls and
# previously consigned shop stock retain their own independent prices.
func mart_prices()->Dictionary:
	var base:=sale_prices()
	if improvements.level("larder")==0:return base
	var adjusted:=base.duplicate()
	for id in adjusted:
		if improvements.fresh(self,id):
			adjusted[id]=roundi(int(base[id])*(100+4*improvements.level("larder"))/100.0)
	return adjusted

func sale_prices() -> Dictionary:
	return _rates.catalog(self)

# The village counter takes sealed bids from three buyers. Reopening the
# counter never changes offers. Settlement rechecks the visit and amount.
func auction_goods(id:String,qty:int,counter,expected_day:int,expected_unit:int)->String:
	if not _at_counter(counter,["seeds"]):return "마을 마트에서만 위탁할 수 있어요."
	var offers:=Rates.bids(self,id)
	if offers.is_empty() or day!=expected_day or offers.max()!=expected_unit:
		return "입찰가를 다시 확인해 주세요."
	return _sell_at({id:qty},{id:expected_unit})

func base_prices() -> Dictionary:
	var prices := {"shiitake":420, CROP_ID: CROP_PRICE, MILK_ID: MILK_PRICE, WOOD_ID: WOOD_PRICE, "copper":180, "iron":240, "quartz":320}
	prices.merge(Expedition.VALUES)
	if frontier:
		prices.merge(FRUIT_PRICES)
		prices["river_shell"]=245
	for id in CROPS:
		prices[id] = CROPS[id].price
	for id in SPECIAL_CROPS:
		prices[id] = SPECIAL_CROPS[id]
	for spec in LIVESTOCK.values():
		prices[spec.product] = int(spec.price)
	for id in TrailFood.ITEMS: prices[id] = TrailFood.ITEMS[id][1]
	for id in StreamFishing.FISH:
		prices[id] = StreamFishing.FISH[id].price
	return prices

func mountain_goods()->Array:
	return [TrailFood.BASIC[_season_index()],TrailFood.RARE[_season_index()]]

func stall_prices() -> Dictionary:
	if day%5!=0: return {}
	var base := sale_prices()
	var prices := {}
	var eligible := CROPS.keys()+SPECIAL_CROPS.keys()+[MILK_ID,"shiitake"]
	if frontier:
		eligible.append_array(FRUIT_PRICES.keys())
		eligible.append_array(StreamFishing.FISH.keys())
		eligible.append("river_shell")
	for spec in LIVESTOCK.values(): eligible.append(spec.product)
	var mountain_items:=mountain_goods()
	eligible.append_array(TrailFood.BASIC)
	eligible.append_array(TrailFood.RARE)
	for id in eligible:
		var percent:int=120+3*council.levels[1]+(10 if id in mountain_items else 0)
		prices[id]=roundi(int(base[id])*percent/100.0)
	return prices

func stall_sell(id: String, qty: int) -> String:
	if day%5!=0: return "오일장이 서는 날에만 좌판을 열 수 있습니다."
	return _sell_at({id:qty},stall_prices())

func sell_goods(request: Dictionary,counter=null) -> String:
	if frontier and not _at_counter(counter,["seeds"]):return "동쪽 마을 마트에서 수확물을 팔 수 있어요."
	return _sell_at(request,mart_prices())

func _sell_at(request: Dictionary, prices: Dictionary) -> String:
	if request.is_empty():
		return "판매할 작물이나 축산물, 목재가 없습니다."
	var sale: Dictionary = {}
	var earned := 0
	for raw_id in request:
		if typeof(raw_id) != TYPE_STRING or not prices.has(raw_id):
			return "판매 가능한 생산물만 선택하세요."
		var id: String = raw_id
		if not _whole_in_range(request[id], 1, MAX_ITEM_COUNT):
			return "판매 수량은 양의 정수로 입력하세요."
		var quantity := int(request[id])
		if quantity > item_count(id):
			return "판매 수량이 보유량보다 많습니다. (%s)" % id.replace("_", " ")
		var price: int = prices[id]
		var value := quantity * price
		# Bound arithmetic before addition, independent of dictionary ordering.
		if coins > MAX_COINS - earned - value:
			return "보유 가능한 최대 금액을 초과합니다."
		earned += value
		sale[id] = quantity
	if not _exchange(sale, {}):
		return "판매를 완료할 수 없습니다."
	coins += earned
	return "판매 완료 · +%d원" % earned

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
	var result := _perform_action(target, 1 if success else 0, SKILL_MANA_COST if success else 0)
	if success and not harvest_ready(target):
		if frontier:career.note_challenge(day)
		result += " Skill bonus +1!"
	return result

# The contextual interaction uses the same underlying operation as an
# explicitly selected tool. Ongoing work has no second tool action.
func contextual_tool(target: int) -> String:
	var plot := plot_index(target)
	if plot >= 0:
		match crop_states[plot]:
			CropState.EMPTY: return "seed" if tilled[plot] else "hoe"
			CropState.PLANTED: return "water"
			CropState.WATERED: return "water" if crop_needs_care(plot) else "hand"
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
		"hoe", "seed", "water", "sickle", "feed", "collect", "axe", "sapling", "mill", "compost", "build":
			if contextual_tool(target) == tool:
				return perform_action(target)
			return "This tool cannot be used here right now."
	return "Unknown tool."

# A session is optional. Only a successful world transaction stores the
# score. Rain and hired labour never mint points. Regrowth starts fresh.
func hands_on(target:int,tool:String,points:int)->String:
	var plot:=plot_index(target)
	if not frontier or plot<0 or contextual_tool(target)!=tool or not tool in ["seed","water","sickle"]:
		return "밭 상태가 달라졌어요."
	if points<0 or points>(18 if tool=="water" else 32):return "다시 시도해 주세요."
	var before:int=crop_care.plots[plot].count
	var harvested:=tool=="sickle"
	var skilled:=harvested and points>=24
	var result:=_perform_action(target,1 if skilled else 0,SKILL_MANA_COST if skilled else 0,points if harvested else 0)
	if harvested:
		if skilled and not harvest_ready(target):career.note_challenge(day)
		return result
	var row:Dictionary=crop_care.plots[plot]
	if points>0 and ((tool=="seed" and crop_states[plot]!=CropState.EMPTY) or (tool=="water" and row.count>before)):
		row.hand=mini(68,int(row.get("hand",0))+points)
	return result

func perform_action(target: int) -> String:
	return _perform_action(target, 0)

static func _practice_for(tool:String)->String:
	match tool:
		"hoe","seed","water","sickle": return "farm"
		"feed","collect": return "ranch"
		"sapling","axe": return "forest"
	return ""

func work_cost(target: int) -> int:
	var tool := contextual_tool(target)
	var discount := tool_grade-1 if tool in ["hoe","sickle","axe"] else 0
	if tool=="seed" and improvements.level("tools")>0:discount+=1
	var base := int(WORK_COST.get(tool,0)) - discount - guardians.work_discount(tool,plot_index(target)>=0,target==7 or LIVESTOCK.has(target))
	var practice:=_practice_for(tool)
	return _equipped_cost(tool,pathways.effort(practice,life.cost(practice,base,progress)))

func _guardian_note(message: String, note: String) -> String:
	return message if note.is_empty() else message+" · "+note

# One fixed wildlife roll per plot and day, shared by manual and hired harvests.
# The starter yard is safe. A loss can never take the last item or a rare drop.
enum FieldVisit { NONE, FENCE, SCARECROW, DEER }
const FIELD_MESSAGES:=["","울타리가 고라니를 막았어요","허수아비가 고라니를 쫓았어요","고라니가 한 개 먹었어요"]
func field_visit(plot:int)->int:
	if not frontier or plot<0 or plot>=4+fields.beds.size():return FieldVisit.NONE
	var p:=site_plan.at(self,"plot"+str(plot))
	if FieldPlan.safe(p):return FieldVisit.NONE
	var rng:=RandomNumberGenerator.new()
	rng.seed=fields.seed*4000001+day*31+plot
	if rng.randi_range(0,99)>=18:return FieldVisit.NONE
	if rng.randi_range(0,99)<yard.defense(p):return FieldVisit.FENCE
	if yard.near(p,"scarecrow",96) and rng.randi_range(0,99)<50:return FieldVisit.SCARECROW
	return FieldVisit.DEER

func _perform_action(target: int, bonus: int, mana_cost: int = 0, hand:=0) -> String:
	var field_id:=plot_index(target)
	if frontier and field_id>=4+fields.beds.size():return "F3으로 먼저 쓸 땅을 갈아 주세요."
	if frontier and contextual_tool(target)=="water" and fields.water==0:return "물조리개가 비었어요. 집 왼편 우물이나 연못에서 물을 떠 오세요."
	var stamina_cost := work_cost(target)
	if not vitals.can_spend(stamina_cost, mana_cost):
		return "스태미너가 부족합니다." if vitals.stamina < stamina_cost else "마나가 부족합니다."
	# Work routines report localized failure strings, so test the authoritative
	# state instead of text to charge only an actual committed transaction.
	var practice := _practice_for(contextual_tool(target))
	if stamina_cost == 0 and mana_cost == 0 and practice.is_empty():
		return _apply_action(target, bonus,false,hand)
	var before := snapshot()
	var result := _apply_action(target, bonus,false,hand)
	if snapshot() != before:
		vitals.spend(stamina_cost, mana_cost)
		life.record(practice)
		train_class(practice)
	return result

func _apply_action(target: int, bonus: int, hired:bool=false, hand:=0) -> String:
	if frontier:
		var group:=Housing.group_for(target)
		if group!="" and not animal_owned(target):return "축사 부지에서 E로 건설 후 입식하세요."
		if target==11 and not housing_built("cow"):return "먼저 우사를 지어 주세요."
		if group=="coop" and buildings.torn and animal_state(target)==CowState.HUNGRY:
			return "먼저 닭장 앞 E로 철망을 고쳐 주세요."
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
				cow_timer = COW_SECONDS * livestock_time()
				return "Cow fed. Come back in %d seconds." % ceili(production_real_seconds(cow_timer))
			CowState.PROCESSING:
				return "Cow is resting."
			CowState.READY:
				var milk_count := (2 if barn_upgraded else 1) + bonus + progress.yield_bonus("ranch") + career.bonus("ranch") + pathways.produce("ranch") + guardians.ranch_yield()
				if not _exchange({}, {MILK_ID: milk_count, MANURE_ID: 1}):
					return "Milk or manure inventory is full."
				cow_state = CowState.HUNGRY
				cow_timer = 0.0
				progress.record("ranch")
				return _guardian_note("Collected %d milk and 1 manure." % milk_count, guardians.record("jujak",day))
		return "Invalid cow state."
	if target == 8 or target == 9:
		var index := target - 8
		match tree_states[index]:
			TreeState.EMPTY:
				if not remove_item(SAPLING_ID, 1):
					return "You need 1 sapling."
				tree_states[index] = TreeState.GROWING
				tree_timers[index] = TREE_SECONDS * progress.speed_multiplier("forest")
				return "Sapling planted. Come back in %d seconds." % ceili(production_real_seconds(tree_timers[index]))
			TreeState.GROWING:
				return "Tree is growing."
			TreeState.MATURE:
				var wood_count := 2 + bonus + item_count("saw") + progress.yield_bonus("forest") + career.bonus("forest") + pathways.produce("forest")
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
			if not tilled[plot]:
				tilled[plot] = true
				return "밭 갈기 완료 · 씨앗을 심으세요."
			if not can_plant(selected_crop):
				return "지금 계절에는 %s 씨앗을 심을 수 없습니다." % CROPS[selected_crop].label
			var spec: Dictionary = CROPS[selected_crop]
			if not _sow_plot(plot,selected_crop):
				return "%s 씨앗이 필요합니다. %s" % [spec.label, "숲에서 채집하세요." if spec.source == "forage" else ("동쪽 마을 마트를 방문하세요." if frontier else "씨앗 상점을 방문하세요.")]
			if crop_states[plot] == CropState.WATERED:
				return "%s 파종 및 자동 급수 완료 · %s 후 수확" % [spec.label, crop_time_text(plot)]
			return "%s 파종 완료 · 이제 물을 주세요." % spec.label
		CropState.PLANTED:
			if frontier:
				if fields.water<=0:return "물이 부족해요."
				fields.water-=1
			_initial_water(plot)
			return "%s 급수 완료 · %s 후 수확" % [CROPS[crop_ids[plot]].label, crop_time_text(plot)]
		CropState.WATERED:
			if frontier and fields.water<=0 and crop_needs_care(plot):return "물이 부족해요."
			if crop_care.water(plot, day):
				if frontier:fields.water-=1
				return "오늘 급수 완료 · %s" % crop_care_text(plot)
			return "성장 중입니다. 오늘 추가 급수는 필요 없습니다."
		CropState.RIPE:
			var id: String = crop_ids[plot]
			var spec: Dictionary = CROPS[id]
			var care_bonus := crop_bonus(plot)
			var effort:=int(crop_care.plots[plot].get("hand",0))+hand
			var grade:=CropEnterprise.quality(effort+wardrobe.quality()+2*int(dure.built(0))+mini(2,crop_care.plots[plot].count)*4) if effort>0 else 0
			var yield_count := int(grade>=2)+int(spec.yield) + int(fertilized[plot]) + bonus + progress.yield_bonus("farm") + career.bonus("farm") + pathways.produce("farm") + maxi(0,improvements.level("tools")-1) + care_bonus + guardians.farming_yield()
			var special := _special_crop_id() if id == CROP_ID else ""
			var visit:=field_visit(plot) if yield_count>1 else FieldVisit.NONE
			if visit==FieldVisit.DEER:yield_count-=1
			var harvest := {id: yield_count}
			if not special.is_empty():
				harvest[special] = 1
			if not _exchange({}, harvest):
				return "수확물을 더 보관할 수 없습니다."
			fertilized[plot] = false
			if not hired:progress.record("farm")
			var first_crop:=frontier and not fields.expanded
			if first_crop:fields.expanded=true
			var message := "%s %d개 수확 완료%s%s" % [spec.label, yield_count, " · 특수 작물 1개" if not special.is_empty() else "", " · 풍작 관리 보상 +1" if care_bonus > 0 else ""]
			if grade>0:message=CropEnterprise.GRADES[grade]+" "+message
			if visit!=FieldVisit.NONE:message+=" · "+FIELD_MESSAGES[visit]
			if first_crop:message+=" · F3 개간과 과수 심기 열림"
			if not hired:message = _guardian_note(message,guardians.record("hyeonmu",day))
			if can_regrow(plot):
				_repeat_rounds[plot] += 1
				_begin_growth(plot)
				var next := "%s 후 재수확" % crop_time_text(plot) if crop_states[plot] == CropState.WATERED else "물을 주면 다시 자랍니다"
				return message + " · " + next
			_repeat_rounds[plot] = 0
			crop_states[plot] = CropState.EMPTY
			crop_timers[plot] = 0.0
			crop_ids[plot] = ""
			crop_care.clear(plot)
			return message
	return "Invalid crop state."

func _advance_production(delta: float) -> void:
	_housing.advance(delta)
	coop.advance(delta * PRODUCTION_GAME_MINUTES_PER_UNIT)
	for i in range(PLOT_COUNT):
		if crop_states[i] == CropState.WATERED:
			crop_timers[i] = maxf(0.0, crop_timers[i] - delta)
			if crop_timers[i] <= 0.0:
				crop_states[i] = CropState.RIPE
				crop_care.finish(i, day)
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
	# Apply today's water after advancing yesterday's growth.
	if day==previous_day:return
	var capacity:int=PLOT_COUNT if weather_name()=="Rain" or item_count("irrigator") else council.levels[0]*2+Improvements.WATER[improvements.level("well")]
	for i in range(PLOT_COUNT):
		if capacity<=0:break
		if crop_states[i]==CropState.PLANTED:
			_initial_water(i)
			capacity-=1
		elif crop_states[i]==CropState.WATERED and crop_care.water(i,day):
			capacity-=1

# Day counter is a 06:00-to-06:00 lifestyle day; after midnight we
# deliberately keep that day until sleep. 02:00 forces a 4-hour sleep.
func _active_offset() -> float:
	return float(posmod(minute_of_day - WAKE_MINUTE, MINUTES_PER_DAY)) + _clock_fraction

func _complete_sleep(forced: bool) -> bool:
	if day >= MAX_DAY:
		return false
	var offset := _active_offset()
	var remaining := maxf(0.0, MINUTES_PER_DAY - offset)
	var previous_day := day
	_advance_production(remaining / PRODUCTION_GAME_MINUTES_PER_UNIT)
	day += 1
	if frontier:
		auction.settle(self)
		bills.night(self,previous_day)
		buildings.night(self)
		fields.spawn(day,1,yard)
	snowman_stage = 0
	jobs.cancel()
	travel.charge=Travel.BATTERY
	travel.receive(self)
	minute_of_day = WAKE_MINUTE
	_clock_fraction = 0.0
	paddy.dawn(self)
	civic.new_day(self)
	if forced:
		auto_sleep_serial += 1
	_rain_on_day_change(previous_day)
	if auto_reap and tool_grade==3 and item_count("irrigator")>0:
		for plot in range(PLOT_COUNT):
			if crop_states[plot]==CropState.RIPE:
				_apply_action(plot_target(plot),0)
	if frontier:
		fields.water=mini(can_capacity(),fields.water+improvements.level("well")*2)
		household.dawn(self)
	enterprise.dawn(self)
	return true

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0.0:
		return
	var remaining := minf(delta * GAME_MINUTES_PER_SECOND, float(MAX_DAY) * MINUTES_PER_DAY)
	# Perform discrete boundary updates while crops can still be growing or be
	# rain-watered. 128 days guarantees every season has passed at least once.
	var steps := 0
	while remaining > 0.0000001:
		var offset := _active_offset()
		var until_sleep := maxf(0.0, float(ACTIVE_MINUTES) - offset)
		var amount := minf(remaining, until_sleep)
		if amount > 0:
			_advance_production(amount / PRODUCTION_GAME_MINUTES_PER_UNIT)
			remaining -= amount
			var next_offset := offset + amount
			var whole := floori(next_offset + 0.00000001)
			minute_of_day = posmod(WAKE_MINUTE + whole, MINUTES_PER_DAY)
			_clock_fraction = clampf(next_offset - float(whole), 0.0, 0.999999999)
		if until_sleep <= amount + 0.0000001:
			if not _complete_sleep(true):
				minute_of_day = FORCED_SLEEP_MINUTE - 1
				_clock_fraction = 0.0
				return
			steps += 1
			if steps >= 128:
				var skip_days := mini(floori(remaining / ACTIVE_MINUTES), MAX_DAY - day)
				if skip_days > 0:
					_advance_production(float(skip_days) * MINUTES_PER_DAY / PRODUCTION_GAME_MINUTES_PER_UNIT)
					if frontier:bills.skipped(self,day,skip_days)
					day += skip_days
					auto_sleep_serial += skip_days
					remaining -= float(skip_days) * ACTIVE_MINUTES
					civic.new_day(self)
		else:
			break

func sleep_until_morning() -> String:
	if not _complete_sleep(false):
		return "더 이상 날짜를 진행할 수 없습니다."
	if civic.sick: return "몸살 기운이 있어요. 마을 남쪽 솔내병원에서 진료받거나 하루 쉬세요."
	return "아침까지 휴식 완료 · %s %d일 · %s" % [season_name(), season_day(), weather_name()]

func home_offer() -> Dictionary:
	var stage: Dictionary = HOME_STAGES.get(home_level, HOME_STAGES[1])
	var target: Dictionary = HOME_STAGES.get(home_level + 1, stage)
	var maxed := home_level == HOME_STAGES.size()
	var can_upgrade := HOME_STAGES.has(home_level) and not maxed and coins >= int(stage.coins)
	for id in stage.needs:
		if item_count(id) < int(stage.needs[id]):
			can_upgrade = false
	return {
		"from_label": stage.label, "to_label": target.label,
		"wood": stage.needs.get(WOOD_ID, 0), "iron": stage.needs.get("iron", 0), "coins": stage.coins,
		"can_upgrade": can_upgrade, "maxed": maxed,
		"rest_bonus": stage.rest_bonus, "next_rest_bonus": target.rest_bonus,
	}

func upgrade_home() -> String:
	if not HOME_STAGES.has(home_level):
		return "집 단계를 확인할 수 없습니다."
	if home_level == HOME_STAGES.size():
		return "이미 집을 가장 넓게 확장했습니다."
	var stage: Dictionary = HOME_STAGES[home_level]
	if coins < int(stage.coins):
		return "집을 넓히려면 %d원이 더 필요합니다." % (int(stage.coins) - coins)
	if not _exchange(stage.needs, {}):
		return "집을 넓힐 재료가 부족합니다."
	coins -= int(stage.coins)
	home_level += 1
	var upgraded: Dictionary = HOME_STAGES[home_level]
	return "%s 완공 · 집에서 쉴 때 스태미너 %d 추가 회복" % [upgraded.label, upgraded.rest_bonus]

func rest_at_home() -> String:
	var stamina := 20 + int(HOME_STAGES.get(home_level, HOME_STAGES[1]).rest_bonus)
	vitals.recover(stamina, 2, 4)
	tick(60.0 / GAME_MINUTES_PER_SECOND)
	return "집에서 한 시간 휴식 · 스태미너 +%d, 체력 +2, 마나 +4 (최대치 적용)" % stamina

func rest_outside() -> String:
	tick(60.0 / GAME_MINUTES_PER_SECOND)
	vitals.recover(10, 0, 0)
	return "야외에서 한 시간 휴식 · 스태미너 +10 (최대치 적용)"

func food_catalog() -> Dictionary:
	var catalog := FOODS.duplicate(true)
	for id in Kitchen.RECIPES:
		catalog[id] = Kitchen.RECIPES[id]
	return catalog

func market_class_open() -> bool:
	return day >= 1 and day <= MAX_DAY and (day == 1 or day % 5 == 0) and minute_of_day >= 480 and minute_of_day < 1080

# The teacher provides everything for the lesson. A failed inventory transfer
# leaves the discovery unclaimed, so players can free space and try again.
func finish_market_class(id: String) -> String:
	if id not in Kitchen.MARKET_ART:
		return "장터 부엌에서 배울 요리를 골라 주세요."
	if not market_class_open():
		return "첫날과 장날 오전 8시부터 오후 6시 전까지 열려요."
	var dish: String = Kitchen.RECIPES[id].label
	if kitchen.learned(id):
		return "%s 복습을 마쳤어요. 집에서도 만들어 보세요." % dish
	if not _exchange({}, {id:1}):
		return "가방에 자리를 비우고 다시 들러 주세요."
	kitchen.mark_cooked(id)
	return "%s 한 %s 챙기고 조리법을 적었어요." % [dish, "접시" if id=="cook_jeonbyeong" else "그릇"]

func cook_meal(id: String) -> String:
	if not Kitchen.RECIPES.has(id):
		return "알 수 없는 요리입니다."
	if id in Kitchen.MARKET_ART and not kitchen.learned(id):
		return "첫날이나 장날에 중앙시장에서 만드는 법을 먼저 배워 보세요."
	if not can_cook_meal(id):
		return "요리할 재료가 부족하거나 제철이 아닙니다."
	if not _exchange(Kitchen.RECIPES[id].needs, {id:1}):
		return "요리를 보관할 공간이 없습니다."
	kitchen.mark_cooked(id)
	return "%s 완성!" % Kitchen.RECIPES[id].label

func can_cook_meal(id: String) -> bool:
	return kitchen.can_prepare(id, day, _inventory)

func meal_recommendation() -> String:
	return kitchen.take_recommendation(day, _inventory)

func eat_food(id: String) -> String:
	var catalog := food_catalog()
	if not catalog.has(id):
		return "먹을 수 없는 물품입니다."
	var food: Dictionary = catalog[id]
	if item_count(id) < 1:
		return "보유한 음식이 없습니다."
	if (food.stamina <= 0 or vitals.stamina >= vitals.max_stamina) and (food.health <= 0 or vitals.health >= vitals.max_health) and (food.mana <= 0 or vitals.mana >= vitals.max_mana):
		return "현재 회복할 능력치가 없습니다."
	if not remove_item(id, 1):
		return "보유한 음식이 없습니다."
	var old_stamina := vitals.stamina
	var old_health := vitals.health
	var old_mana := vitals.mana
	vitals.recover(food.stamina, food.health, food.mana)
	var action := "마시기" if id in Kitchen.TEA_ART else "먹기"
	return "%s %s · 스태미너 +%d / 체력 +%d / 마나 +%d" % [food.label, action, vitals.stamina-old_stamina, vitals.health-old_health, vitals.mana-old_mana] + life.taste(id)

const HILLSIDE_GOODS := {"Spring":"springbell","Summer":"honeybean","Autumn":"shiitake","Winter":"wood"}
const HILLSIDE_NAMES := {"springbell":"냉이","honeybean":"풋콩","shiitake":"표고버섯","wood":"마른 장작"}

func hillside_id() -> String:
	return HILLSIDE_GOODS[season_name()]

func hillside_ready() -> bool:
	return _hillside_day!=day

func gather_hillside() -> String:
	if not hillside_ready(): return "오늘은 이만큼이면 됐다. 내일 다시 들르자."
	var cost:=forage_cost()
	if not vitals.can_spend(cost): return "기력이 모자라요. 잠깐 쉬어 갈까요?"
	var id:=hillside_id()
	if not add_item(id,1): return "가방에 빈자리가 부족해요."
	vitals.spend(cost)
	life.record("explore")
	train_class("forest",2)
	_hillside_day=day
	return "%s 한 아름을 바구니에 담았다.  ·  %s +1" % [HILLSIDE_NAMES[id],HILLSIDE_NAMES[id]]

func forage_available(site: int) -> bool:
	if site < 0 or site >= FORAGE_CROPS.size():
		return false
	if _forage_day == day and _forage_claimed.has(site):
		return false
	if site < 2:
		return season_name() == "Spring"
	return season_name() in ["Spring","Autumn"] and ((season_day() - 1) % LEGACY_DAYS_PER_SEASON + 1) in [1,4,7]

func collect_seed(site: int) -> String:
	if not forage_available(site):
		return "지금은 이곳에서 씨앗을 얻을 수 없습니다."
	var cost:=forage_cost()
	if not vitals.can_spend(cost):
		return "스태미너가 부족합니다."
	var crop: Dictionary = CROPS[FORAGE_CROPS[site]]
	if not add_item(crop.seed, 1):
		return "씨앗을 더 보관할 수 없습니다."
	vitals.spend(cost)
	life.record("explore")
	train_class("forest",2)
	if _forage_day != day:
		_forage_day = day
		_forage_claimed.clear()
	_forage_claimed.append(site)
	return "%s 씨앗 1개 채집 완료" % crop.label

func time_text() -> String:
	return "D%d %02d:%02d" % [day, floori(float(minute_of_day) / 60.0), minute_of_day % 60]

func snapshot() -> Dictionary:
	# A detached primitive dictionary, suitable for JSON serialization.
	var data := {
		"schema_version": SCHEMA_VERSION,
		"crop_care": crop_care.snapshot(),
		"kitchen": kitchen.snapshot(),
		"fishing": fishing.snapshot(),
		"vitals": vitals.snapshot(),
		"tilled": tilled.duplicate(),
		"forage_claims":{"day":_forage_day,"sites":_forage_claimed.duplicate()},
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
	if not mountain_journal.entries.is_empty():data["mountain_journal"]=mountain_journal.entries.duplicate(true)
	if not trail.empty(): data["trail"]=trail.snapshot()
	if boss_seasons.max()>0: data["boss_seasons"]=boss_seasons.duplicate()
	if weapon!=0: data["weapon"]=weapon
	if not goblin.empty(): data["goblin"]=goblin.snapshot()
	if not family.empty(): data["family"]=family.snapshot()
	if frontier and not site_plan.placed.is_empty():data["site_plan"]=site_plan.snapshot()
	if frontier:
		var ground:=yard.snapshot()
		if not ground.tiles.is_empty() or not ground.spares.is_empty():data["yard"]=ground
		var share:=dure.snapshot()
		if not share.is_empty():data["dure"]=share
		var clothes:=wardrobe.snapshot()
		if not clothes.is_empty():data["wardrobe"]=clothes
	if frontier and not interior.snapshot().is_empty():data["interior"]=interior.snapshot()
	if frontier and not garden.snapshot().is_empty():data["garden"]=garden.snapshot()
	if frontier and not improvements.snapshot().is_empty():data["improvements"]=improvements.snapshot()
	if frontier and not household.snapshot().is_empty():data["household"]=household.snapshot()
	if frontier and not party.snapshot().is_empty():data["party"]=party.snapshot()
	if frontier and table_day:data["table_day"]=table_day
	if not travel.empty(): data["travel"]=travel.snapshot()
	if not jobs.empty(): data["jobs"]=jobs.snapshot()
	if not civic.empty(): data["civic"]=civic.snapshot()
	if career.total()>0 or career.challenge_days>0: data["career"]=career.snapshot()
	if frontier and not pathways.empty():data["pathways"]=pathways.snapshot()
	if dive_day>0: data["dive_day"]=dive_day
	if not life.empty(): data["life"]=life.snapshot()
	if not coop.empty(): data["coop"]=coop.snapshot()
	if frontier:data["bills"]=bills.snapshot()
	if not enterprise.empty(): data["enterprise"]=enterprise.snapshot()
	if wild_days[0]>0 or wild_days[1]>0: data["wild_days"]=wild_days.duplicate()
	if _hillside_day==day: data["hillside_picked"]=true
	if tool_grade>1: data["tool_grade"]=tool_grade
	if auto_reap: data["auto_reap"]=true
	if game_day>0: data["game_day"]=game_day
	if mushroom_day>0: data["mushroom_day"]=mushroom_day
	var data_paddy:=paddy.snapshot()
	if not data_paddy.is_empty():data["paddy"]=data_paddy
	var data_sports:=sports.snapshot()
	if not data_sports.is_empty():data["sports"]=data_sports
	var data_dives:=dives.snapshot()
	if not data_dives.is_empty():data["dives"]=data_dives
	var data_wildgrass:=wildgrass.snapshot()
	if not data_wildgrass.is_empty():data["wildgrass"]=data_wildgrass
	if winter_log.last:data["winter_log"]=winter_log.snapshot()
	var data_heirloom:=heirloom.snapshot()
	if not data_heirloom.is_empty():data["heirloom"]=data_heirloom
	var data_rumors:=rumors.snapshot()
	if not data_rumors.is_empty():data["rumors"]=data_rumors
	if hills.last.max()>0:data["hill_walk"]=hills.snapshot()
	if frontier:data["neighborhood"]=neighborhood.snapshot()
	if not council.empty():data["council"]=council.snapshot()
	if snowman_stage > 0 and weather_name()=="Snow": data["snowman_stage"] = snowman_stage
	if home_level > 1:
		data["home_level"] = home_level
	if frontier:
		data["farm_buildings"]=buildings.snapshot()
		data["homestead"]=fields.snapshot()
		if auction.placed:data["auction"]=auction.snapshot()
	if not _housing.is_empty():
		data["ranch_housing"] = _housing.snapshot()
	# Existing v10 saves predate the new species. A cycle ledger is required
	# only for gardens with repeat crops, including their first cycle.
	if _repeat_rounds.count(0) != PLOT_COUNT:
		data["repeat_rounds"] = _repeat_rounds.duplicate()
	if not guardians.starter.is_empty():
		data["guardians"] = guardians.snapshot()
	if not companion.kind.is_empty():
		data["companion"] = companion.kind
	if rider.owned:
		data["rider"] = rider.snapshot()
	if letter.last_claim > 0:
		data["letter"] = letter.snapshot()
	if squirrel.stage > 0:
		data["squirrel"] = squirrel.snapshot()
	return data

func _number_in_range(value: Variant, low: float, high: float) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number >= low and number <= high

func _whole_in_range(value: Variant, low: int, high: int) -> bool:
	if not _number_in_range(value, float(low), float(high)):
		return false
	return floorf(float(value)) == float(value)

static func _mapped_legacy_day(old_day: int) -> int:
	if old_day == 0:
		return 0
	# Keep the season cycle and original day-in-season (including weather).
	return floori(float(old_day - 1) / LEGACY_DAYS_PER_SEASON) * DAYS_PER_SEASON + (old_day - 1) % LEGACY_DAYS_PER_SEASON + 1

func restore(data: Dictionary) -> bool:
	# Validate and normalize all fields before mutating anything. JSON decodes
	# numbers as floats; a valid integer-valued float is accepted.
	for key in ["inventory", "coins", "crop_states", "crop_timers", "day", "minute_of_day", "clock_fraction"]:
		if not data.has(key):
			return false
	if not _whole_in_range(data["coins"], 0, MAX_COINS):
		return false
	var current_schema := _whole_in_range(data.get("schema_version"), CALENDAR_SCHEMA_VERSION, SCHEMA_VERSION)
	if not _whole_in_range(data["day"], 1, MAX_DAY if current_schema else LEGACY_MAX_DAY):
		return false
	if data.has("game_day"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION): return false
		if not _whole_in_range(data.game_day,1,int(data.day)): return false
		if int(data.game_day)!=1 and int(data.game_day)%5!=0: return false
	if typeof(data.get("hillside_picked",false))!=TYPE_BOOL: return false
	if data.has("hillside_picked") or data.has("tool_grade") or data.has("auto_reap") or data.has("mushroom_day"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION): return false
	if not _whole_in_range(data.get("tool_grade",1),1,3): return false
	if not _whole_in_range(data.get("mushroom_day",0),0,mini(int(data.day),MAX_DAY-3)): return false
	if typeof(data.get("auto_reap",false))!=TYPE_BOOL: return false
	var next_snowman := 0
	if data.has("snowman_stage"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION): return false
		if not _whole_in_range(data.snowman_stage,1,3) or weather_for_day(int(data.day))!="Snow": return false
		next_snowman = int(data.snowman_stage)
	var next_home_level := 1
	if data.has("home_level"):
		if not _whole_in_range(data.get("schema_version"), SCHEMA_VERSION, SCHEMA_VERSION):
			return false
		if not _whole_in_range(data.home_level, 2, HOME_STAGES.size()):
			return false
		next_home_level = int(data.home_level)
	if data.has("weapon") and (not current_schema or not _whole_in_range(data.weapon,0,Arms.NAMES.size()-1)): return false
	var next_journal:=MountainJournal.new()
	if data.has("mountain_journal") and (not current_schema or not next_journal.restore(data.mountain_journal,int(data.day))):return false
	var next_trail:=Trail.new()
	if data.has("trail") and (not current_schema or not next_trail.restore(data.trail,int(data.day))): return false
	var next_boss:Array[int]=[0,0,0]
	if data.has("boss_seasons"):
		if not current_schema or not data.boss_seasons is Array or data.boss_seasons.size()!=3: return false
		for i in 3:
			if not _whole_in_range(data.boss_seasons[i],0,1+floori(float(data.day-1)/28.0)): return false
			next_boss[i]=int(data.boss_seasons[i])
	var next_companion:=FieldCompanion.new()
	if data.has("companion") and (not current_schema or not next_companion.adopt(data.companion)):return false
	var next_guardians := GuardianPet.new()
	if data.has("guardians") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_guardians.restore(data.guardians,int(data.day))):
		return false
	var next_rider := Rider.new()
	if data.has("rider") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_rider.restore(data.rider)):
		return false
	var next_letter := SeasonalLetter.new()
	if data.has("letter") and (not _whole_in_range(data.get("schema_version"), SCHEMA_VERSION, SCHEMA_VERSION) or not next_letter.restore(data.letter, int(data.day))):
		return false
	var next_squirrel := SquirrelFriend.new()
	if data.has("squirrel") and (not _whole_in_range(data.get("schema_version"), SCHEMA_VERSION, SCHEMA_VERSION) or not next_squirrel.restore(data.squirrel, int(data.day))):
		return false
	var next_kitchen := Kitchen.new()
	var next_fishing := StreamFishing.new()
	if _whole_in_range(data.get("schema_version"), LIFESTYLE_SCHEMA_VERSION, SCHEMA_VERSION):
		if not next_kitchen.restore(data.get("kitchen"), int(data.day)) or not next_fishing.restore(data.get("fishing"), int(data.day),data.minute_of_day):
			return false
	elif data.has("kitchen") or data.has("fishing"):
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
	var vitals_schema := _whole_in_range(data.get("schema_version"), VITALS_SCHEMA_VERSION, SCHEMA_VERSION)
	var crop_schema := _whole_in_range(data.get("schema_version"), CROP_SCHEMA_VERSION, SCHEMA_VERSION)
	var next_travel:=Travel.new()
	if data.has("travel") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_travel.restore(data.travel,int(data.day))): return false
	var next_paddy:=Paddy.new()
	if data.has("paddy") and (not current_schema or not next_paddy.restore(data.paddy,int(data.day))):return false
	var next_sports:=Sports.new()
	if data.has("sports") and (not current_schema or not next_sports.restore(data.sports,int(data.day))):return false
	var next_dives:=Dives.new()
	if data.has("dives") and (not current_schema or not next_dives.restore(data.dives,int(data.day))):return false
	var next_wildgrass:=Grasses.new()
	if data.has("wildgrass") and (not current_schema or not next_wildgrass.restore(data.wildgrass,int(data.day))):return false
	var next_winter:=WinterLog.new()
	if data.has("winter_log") and (not current_schema or not next_winter.restore(data.winter_log,int(data.day))):return false
	var next_heirloom:=Heirloom.new()
	if data.has("heirloom") and (not current_schema or not next_heirloom.restore(data.heirloom,int(data.day))):return false
	var next_rumors:=Rumors.new()
	if data.has("rumors") and (not current_schema or not next_rumors.restore(data.rumors,int(data.day))):return false
	var next_hills:=Hills.new()
	if data.has("hill_walk") and (not current_schema or not next_hills.restore(data.hill_walk,int(data.day))):return false
	var next_council:=Council.new()
	if data.has("council") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_council.restore(data.council,int(data.day))):return false
	var next_jobs:=NeighborJobs.new()
	if data.has("jobs") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_jobs.restore(data.jobs,int(data.day))): return false
	var next_family:=FamilyLife.new()
	if data.has("family") and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_family.restore(data.family,int(data.day))): return false
	var next_goblin:=Goblin.new()
	if data.has("goblin") and (not current_schema or not next_goblin.restore(data.goblin,int(data.day))): return false
	var next_civic:=Civic.new()
	if data.has("civic") and (not current_schema or not next_civic.restore(data.civic,int(data.day))): return false
	var next_career:=Career.new()
	if data.has("career") and (not current_schema or not next_career.restore(data.career,int(data.day))): return false
	if not _whole_in_range(data.get("dive_day",0),0,int(data.day)): return false
	if data.has("dives") and next_dives.last_day!=int(data.get("dive_day",0)):return false
	var next_vitals := Vitals.new()
	next_vitals.apply_level(next_career.level())
	if data.get("auto_reap",false) and (int(data.get("tool_grade",1))!=3 or not next_inventory.has("irrigator")): return false
	var next_tilled: Array[bool] = []
	var next_forage_day := 0
	var next_forage_claimed: Array[int] = []
	if vitals_schema:
		if not next_vitals.restore(data.get("vitals")) or not data.get("tilled") is Array or data.tilled.size() != PLOT_COUNT:
			return false
		for flag in data.tilled:
			if typeof(flag) != TYPE_BOOL:
				return false
			next_tilled.append(flag)
		if not data.get("forage_claims") is Dictionary:
			return false
		var claims: Dictionary = data.forage_claims
		if claims.size() != 2 or not _whole_in_range(claims.get("day"), 0, int(data.day)) or not claims.get("sites") is Array or claims.sites.size() > FORAGE_CROPS.size():
			return false
		next_forage_day = int(claims.day)
		if (next_forage_day == 0) != claims.sites.is_empty():
			return false
		for site in claims.sites:
			if not _whole_in_range(site, 0, FORAGE_CROPS.size()-1) or next_forage_claimed.has(int(site)):
				return false
			next_forage_claimed.append(int(site))
		if int(data.minute_of_day) >= (FORCED_SLEEP_MINUTE if current_schema else LEGACY_FORCED_SLEEP_MINUTE) and int(data.minute_of_day) < WAKE_MINUTE:
			return false
	else:
		if data.has("vitals") or data.has("tilled") or data.has("forage_claims"):
			return false
		next_tilled.resize(PLOT_COUNT)
		next_tilled.fill(true)
	var expected_plot_count := PLOT_COUNT if crop_schema else LEGACY_PLOT_COUNT
	if saved_states.size() != expected_plot_count or saved_timers.size() != expected_plot_count:
		return false
	var next_progress := Progress.new()
	if crop_schema:
		if not next_progress.restore(data.get("progress")):
			return false
	elif data.has("progress"):
		return false
	var next_wild:Array[int]=[0,0]
	if data.has("wild_days"):
		if not current_schema or not data.wild_days is Array or data.wild_days.size()!=2: return false
		for i in 2:
			if not _whole_in_range(data.wild_days[i],0,int(data.day)): return false
			next_wild[i]=int(data.wild_days[i])
	var next_enterprise:=CropEnterprise.new()
	if data.has("enterprise"):
		if not current_schema or not next_enterprise.restore(data.enterprise,int(data.day),self):return false
	var next_coop := Cooperative.new()
	if data.has("coop"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_coop.restore(data.coop,int(data.day),CROPS):
			return false
	if not data.has("farm_buildings"):
		if next_coop.shop.frontier_lot():return false
		for id in next_coop.shop.basket:
			if next_coop.shop.frontier_only(id):return false
	if not next_career.valid_practice(next_jobs,next_coop,next_sports,next_winter):return false
	var next_life := LifeSkills.new()
	if data.has("life"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_life.restore(data.life,next_progress):
			return false
	var next_seasonal_claim_cycle := -1
	var next_seasonal_claimed: Array[int] = []
	if crop_schema:
		if not data.get("seasonal_claims") is Dictionary:
			return false
		var seasonal: Dictionary = data.seasonal_claims
		var maximum_cycle := floori(float(int(data.day) - 1) / float(DAYS_PER_SEASON if current_schema else LEGACY_DAYS_PER_SEASON))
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
	if crop_schema:
		if not data.get("selected_crop") is String or not CROPS.has(data.selected_crop):
			return false
		if not data.get("crop_ids") is Array or data.crop_ids.size() != PLOT_COUNT:
			return false
		next_selected_crop = data.selected_crop
		if not vitals_schema and not LEGACY_CROP_SECONDS.has(next_selected_crop):
			return false
		saved_crop_ids = data.crop_ids
	elif data.has("selected_crop") or data.has("crop_ids"):
		return false
	var has_rounds := data.has("repeat_rounds")
	if has_rounds and (not _whole_in_range(data.get("schema_version"), 10, SCHEMA_VERSION) or not data.repeat_rounds is Array or data.repeat_rounds.size() != PLOT_COUNT):
		return false
	var next_rounds: Array[int] = []
	next_rounds.resize(PLOT_COUNT)
	next_rounds.fill(0)
	var next_crop_ids: Array[String] = []
	var next_states: Array[int] = []
	var next_timers: Array[float] = []
	for i in range(expected_plot_count):
		if not _whole_in_range(saved_states[i], CropState.EMPTY, CropState.RIPE):
			return false
		var state := int(saved_states[i])
		var id := "" if state == CropState.EMPTY else CROP_ID
		if crop_schema:
			if not saved_crop_ids[i] is String:
				return false
			id = saved_crop_ids[i]
			if (state == CropState.EMPTY and not id.is_empty()) or (state != CropState.EMPTY and not CROPS.has(id)):
				return false
		if not vitals_schema and not id.is_empty() and not LEGACY_CROP_SECONDS.has(id):
			return false
		var rounds := 0 if id.is_empty() else int(CROPS[id].get("harvests", 0))
		if has_rounds:
			if not _whole_in_range(data.repeat_rounds[i], 1 if rounds > 0 else 0, rounds):
				return false
			next_rounds[i] = int(data.repeat_rounds[i])
		elif rounds > 0:
			return false
		var maximum := 0.0 if id.is_empty() else (_cycle_duration(CROPS[id], next_rounds[i]) if vitals_schema else float(LEGACY_CROP_SECONDS[id]))
		if not _number_in_range(saved_timers[i], 0.0, maximum):
			return false
		next_crop_ids.append(id)
		var timer := float(saved_timers[i])
		if (state == CropState.WATERED and timer <= 0.0) or (state != CropState.WATERED and timer != 0.0):
			return false
		if not next_tilled[i] and state != CropState.EMPTY:
			return false
		next_states.append(state)
		next_timers.append(timer if vitals_schema or timer == 0.0 else maxf(0.000000001, float("%.9f" % (timer / maximum * float(CROPS[id].grow_seconds)))))
	for i in range(expected_plot_count, PLOT_COUNT):
		next_states.append(CropState.EMPTY)
		next_timers.append(0.0)
		next_crop_ids.append("")
	var next_crop_care := CropCare.new(PLOT_COUNT)
	if _whole_in_range(data.get("schema_version"), SCHEMA_VERSION, SCHEMA_VERSION):
		if not next_crop_care.restore(data.get("crop_care"), int(data.day), next_states):
			return false
	elif data.has("crop_care"):
		return false
	if has_rounds:
		if next_rounds.count(0) == PLOT_COUNT:
			return false
		for i in range(PLOT_COUNT):
			if next_rounds[i] == 0:
				continue
			var start: int = next_crop_care.plots[i].start
			# The cycle must have actually started in a permitted season.
			if start < 1 or not SEASONS[_season_for_day(start)] in CROPS[next_crop_ids[i]].seasons:
				return false
	var next_tree_states: Array[int] = [TreeState.EMPTY, TreeState.EMPTY]
	var next_tree_timers: Array[float] = [0.0, 0.0]
	var next_buildings:=FarmBuildings.new()
	var new_ranch:=data.has("farm_buildings")
	var next_neighborhood:=Neighborhood.new()
	if data.has("neighborhood") and (not new_ranch or not next_neighborhood.restore(self,data.neighborhood,int(data.day))):return false
	if next_neighborhood.memory>next_career.total()/2+mini(40,next_council.service()):return false
	if new_ranch and (not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION) or not next_buildings.restore(data.farm_buildings)):return false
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
		if not current_schema:
			next_mine.day = _mapped_legacy_day(next_mine.day)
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
			var expected_targets: Array = LIVESTOCK.keys() if vitals_schema else LEGACY_LIVESTOCK_TARGETS
			if saved_livestock.size() != expected_targets.size():
				return false
			for target in expected_targets:
				var target_key := str(target)
				if not saved_livestock.has(target_key) or typeof(saved_livestock[target_key]) != TYPE_DICTIONARY:
					return false
				var entry: Dictionary = saved_livestock[target_key]
				if entry.size() != 3 or not entry.has("owned") or not entry.has("state") or not entry.has("timer"):
					return false
				if typeof(entry["owned"]) != TYPE_BOOL:
					return false
				var owned: bool = entry["owned"]
				if target == 12 and not owned and not new_ranch:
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
	var next_housing := Housing.new()
	var baseline := {7:not new_ranch or next_buildings.has_cow}
	for target in LIVESTOCK:baseline[target] = bool(next_livestock[str(target)].owned)
	if data.has("ranch_housing"):
		if not _whole_in_range(data.get("schema_version"),SCHEMA_VERSION,SCHEMA_VERSION):
			return false
		var maximums := {7:COW_SECONDS}
		for target in LIVESTOCK:
			maximums[target] = float(LIVESTOCK[target].seconds)
		if not next_housing.restore(data.ranch_housing,baseline,maximums):
			return false
	if new_ranch:
		if not next_buildings.valid_layout(next_housing,baseline):return false
		if not next_buildings.has_cow and next_cow_state!=CowState.HUNGRY:return false
		if next_barn_upgraded and not next_housing.levels.has("cow"):return false
	var next_fields:=FieldPlan.new()
	if data.has("homestead")!=new_ranch:return false
	if new_ranch and not next_fields.restore(data.homestead,int(data.day),[6,12,24][int(data.get("tool_grade",1))-1],next_tilled,next_states):return false
	var next_garden:=Garden.new()
	if data.has("garden") and (not new_ranch or not next_garden.restore(data.garden)):return false
	var next_improvements:=Improvements.new()
	if data.has("improvements") and (not new_ranch or not next_improvements.restore(data.improvements,self,int(data.day),next_home_level,int(data.get("tool_grade",1)))):return false
	var next_site:=SitePlan.new()
	if data.has("site_plan"):
		if not new_ranch or not next_site.restore(data.site_plan):return false
	var staged:={"site_plan":next_site,"frontier":new_ranch,"fields":next_fields,"buildings":next_buildings,"_housing":next_housing,"garden":next_garden,"mushroom_day":int(data.get("mushroom_day",0))}
	if data.has("site_plan") and not next_site.valid(staged):return false
	var next_yard:=Yard.new()
	if data.has("yard"):
		if not new_ranch or not next_yard.restore(data.yard):return false
		for p in next_yard.cells():
			if not next_yard.allowed_site(staged,p,next_yard.at(p)):return false
	var next_dure:=Dure.new()
	if data.has("dure") and (not new_ranch or not next_dure.restore(data.dure,int(data.day))):return false
	var next_clothes:=Wardrobe.new()
	if data.has("wardrobe") and (not new_ranch or not next_clothes.restore(data.wardrobe)):return false
	if not next_clothes.valid_rewards(next_letter,next_enterprise,next_paddy,next_kitchen,next_squirrel,next_goblin,next_winter):return false
	var next_interior:=Interior.new()
	if next_neighborhood.feast:
		var has_master:=false
		for id in Career.IDS:
			if next_career.xp(id)>=Career.MASTERY:has_master=true
		if not has_master:return false
		if next_coop.owned()==0 and next_council.wins==0 and next_home_level+next_improvements.level("house")<4:return false
	if data.has("interior") and (not new_ranch or not next_interior.restore(data.interior,next_home_level+next_improvements.level("house"))):return false
	var next_household:=Household.new()
	if data.has("household") and (not new_ranch or not next_household.restore(data.household,int(data.day),next_family,CROPS)):return false
	if data.has("table_day") and (not new_ranch or not _whole_in_range(data.table_day,1,int(data.day))):return false
	var next_party:=FamilyParty.new()
	if data.has("party") and (not new_ranch or not next_party.restore(data.party,int(data.day),next_family)):return false
	if next_household.last_day==int(data.day):
		for i in 2:
			if (next_household.child_mask & (1<<i))!=0 and (next_party.member==i or next_party.used_day[i]==int(data.day)):return false
	var next_pathways:=Pathways.new()
	if data.has("pathways") and (not new_ranch or not next_pathways.restore(self,data.pathways,int(data.day))):return false
	if not next_enterprise.valid_focus(next_pathways):return false
	var next_auction:=DawnAuction.new()
	if data.has("auction") and (not new_ranch or not next_auction.restore(self,data.auction,int(data.day))):return false
	var next_bills:=LivingCosts.new()
	if data.has("bills"):
		if not new_ranch or not next_bills.restore(data.bills,int(data.day)):return false
	else:next_bills.financed=false
	party=next_party
	household=next_household
	bills=next_bills
	yard=next_yard
	dure=next_dure
	wardrobe=next_clothes
	site_plan=next_site
	interior=next_interior
	garden=next_garden
	improvements=next_improvements
	table_day=int(data.get("table_day",0))
	pathways=next_pathways
	auction=next_auction
	fields=next_fields
	frontier=new_ranch
	buildings=next_buildings
	_hillside_day = int(data.day) if data.get("hillside_picked",false) else 0
	tool_grade = int(data.get("tool_grade",1))
	auto_reap = data.get("auto_reap",false)
	game_day = int(data.get("game_day",0))
	mushroom_day = int(data.get("mushroom_day",0))
	snowman_stage = next_snowman
	home_level = next_home_level
	_housing = next_housing
	_repeat_rounds = next_rounds
	crop_care = next_crop_care
	companion=next_companion
	guardians = next_guardians
	if frontier: guardians.first_spring = DAYS_PER_YEAR + 1
	rider = next_rider
	letter = next_letter
	squirrel = next_squirrel
	kitchen = next_kitchen
	fishing = next_fishing
	mine = next_mine
	progress = next_progress
	life = next_life
	coop = next_coop
	enterprise=next_enterprise
	wild_days=next_wild
	mountain_journal=next_journal
	trail=next_trail
	boss_seasons=next_boss
	weapon=int(data.get("weapon",0))
	dive_day=int(data.get("dive_day",0))
	goblin=next_goblin
	family=next_family
	jobs=next_jobs
	hills=next_hills
	wildgrass=next_wildgrass
	heirloom=next_heirloom
	winter_log=next_winter
	rumors=next_rumors
	dives=next_dives
	sports=next_sports
	paddy=next_paddy
	council=next_council
	neighborhood=next_neighborhood
	travel=next_travel
	civic=next_civic
	career=next_career
	if new_ranch and not data.has("neighborhood"):neighborhood.inherit_work(self)
	vitals = next_vitals
	mine.bind_vitals(vitals)
	tilled = next_tilled
	_forage_day = next_forage_day if current_schema else _mapped_legacy_day(next_forage_day)
	_forage_claimed = next_forage_claimed
	auto_sleep_serial = 0
	_inventory = next_inventory
	coins = int(data["coins"])
	crop_states = next_states
	crop_timers = next_timers
	crop_ids = next_crop_ids
	selected_crop = next_selected_crop
	day = int(data["day"]) if current_schema else _mapped_legacy_day(int(data["day"]))
	minute_of_day = int(data["minute_of_day"])
	_clock_fraction = float(data["clock_fraction"])
	if not current_schema and minute_of_day >= LEGACY_FORCED_SLEEP_MINUTE and minute_of_day < WAKE_MINUTE:
		minute_of_day = WAKE_MINUTE
		_clock_fraction = 0.0
	elif not current_schema and minute_of_day >= FORCED_SLEEP_MINUTE and minute_of_day < LEGACY_FORCED_SLEEP_MINUTE:
		# Do not advance the lifestyle day during migration or regrant claims.
		minute_of_day = FORCED_SLEEP_MINUTE - 1
		_clock_fraction = 0.0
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

const Arms=preload("res://scripts/combat_arms.gd")
var weapon:=0
func cycle_weapon()->String:
	weapon=(weapon+1)%Arms.NAMES.size()
	return "%s 장착  ·  %s  ·  기술 %s"%[Arms.NAMES[weapon],Arms.STRIKES[weapon],Arms.SKILLS[weapon]]
