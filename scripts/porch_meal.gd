extends RefCounted
## A seat at the table uses the farm's own kitchen, portions and recovery rules.
## Previewing a dish never recommends, cooks or eats it.
const State = preload("res://scripts/game_state.gd")
const Kitchen = preload("res://scripts/seasonal_kitchen.gd")
const READY := ["rice_ball","redbean_porridge"]
var _farm: State

func setup(farm: State) -> void:
	_farm = farm

func options() -> Array[String]:
	var fresh: Array[String] = []
	var made: Array[String] = []
	if _farm == null: return fresh
	for id in Kitchen.RECIPES:
		if id in Kitchen.MARKET_ART and not _farm.kitchen.learned(id): continue
		if _farm.item_count(id)>0: made.append(id)
		elif _farm.can_cook_meal(id): fresh.append(id)
	fresh.sort_custom(func(a,b): return title(a)<title(b))
	made.sort_custom(func(a,b): return title(a)<title(b))
	fresh.append_array(made)
	for id in READY:
		if _farm.item_count(id)>0: fresh.append(id)
	return fresh

func title(id: String) -> String:
	if id in Kitchen.RECIPES: return Kitchen.RECIPES[id].label
	if id in READY: return State.FOODS[id].label
	return ""

func needs_fire(id: String) -> bool:
	return _farm!=null and id in Kitchen.RECIPES and _farm.item_count(id)==0 and _farm.can_cook_meal(id)

# The caller invokes this only after the player confirms the listed ingredients.
func prepare(id: String) -> String:
	if _farm==null or title(id).is_empty(): return "상에 올릴 음식을 골라 주세요."
	if _farm.item_count(id)>0: return "차려 둔 음식 · %s 1개" % title(id)
	if not needs_fire(id): return "지금은 이 음식을 준비할 수 없어요."
	return _farm.cook_meal(id)

func eat(id: String) -> String:
	if _farm==null or title(id).is_empty(): return "상에 올릴 음식을 골라 주세요."
	if _farm.item_count(id)<1: return "아직 차려 둔 음식이 없어요."
	return _farm.eat_food(id)

func _ingredient(id: String) -> String:
	if id=="shiitake": return "표고버섯"
	if id in State.TrailFood.ITEMS: return State.TrailFood.ITEMS[id][0]
	if id in State.CROPS: return State.CROPS[id].label
	if id in State.StreamFishing.FISH: return State.StreamFishing.FISH[id].label
	if id in State.FOODS: return State.FOODS[id].label
	for target in State.LIVESTOCK:
		if State.LIVESTOCK[target].product==id: return State.HOUSING_PRODUCTS[target]
	return id

func detail(id: String) -> String:
	if _farm==null or title(id).is_empty(): return ""
	if id in Kitchen.TEA_ART and _farm.item_count(id)>0:
		return "보유 %d잔  ·  마실 때 한 잔 사용" % _farm.item_count(id)
	if _farm.item_count(id)>0: return "보유 %d개  ·  먹을 때 1개 사용" % _farm.item_count(id)
	if not needs_fire(id): return "지금은 준비할 수 없어요."
	if id=="cook_ginseng_tea": return "백년산삼 한 뿌리를 모두 써요"
	var parts := PackedStringArray()
	var needs: Dictionary = Kitchen.RECIPES[id].needs
	for key in needs: parts.append("%s %d개" % [_ingredient(key),needs[key]])
	return " · ".join(parts)

func meal_time() -> String:
	if _farm==null: return ""
	var hour := floori(float(_farm.minute_of_day)/60.0)
	if hour<6 or hour>=21: return "밤참"
	if hour<11: return "아침"
	if hour<17: return "점심"
	return "저녁"

func line(id: String) -> String:
	if _farm==null or title(id).is_empty(): return ""
	if id=="cook_ongsimi": return "옹심이를 꼭 네 어릴 적 주먹만 하게 빚었네."
	if id=="cook_olchaengi": return "국수 한 사발에 올챙이가 몇 마리냐?"
	if id=="cook_kotdeung": return "후루룩 먹다가 콧등을 탁 치면 한바탕 웃었지."
	if id=="cook_jeonbyeong": return "장 보러 갔다가 이 냄새에 발길을 멈추곤 했지."
	if id=="cook_corn_tea": return "볶은 옥수수 냄새가 대문 밖까지 나더라."
	if id=="cook_pumpkin_tea": return "네가 키운 단호박이라 그런가, 참 달다."
	if id=="cook_ginseng_tea": return "그 귀한 걸 가져왔구나. 천천히 마시렴."
	var weather := _farm.weather_name()
	if weather=="Rain" and title(id).ends_with("전"):
		return "나는 비 오는 날 전 부치는 소리가 좋더라."
	if id=="cook_shiitake_rice":
		return "밥솥 뚜껑을 여니 뒷산 냄새가 다 나네."
	if id=="redbean_porridge":
		return "어릴 땐 내 그릇에 새알심이 하나 더 들었지."
	if weather=="Snow": return "눈 오는 날엔 밥그릇을 두 손으로 감싸곤 했지."
	if weather=="Rain": return "밥 먹다 보면 처마 밑 빗소리가 꼭 장단 같아."
	if id=="cook_cucumber_soup": return "난 오이냉국에 얼음 두 알 띄운 게 좋더라."
	if id.begins_with("cook_river_") or id=="cook_trout_grill":
		return "저 다리 밑이 내 어릴 적 낚시터였지."
	match meal_time():
		"아침": return "난 아침 햇살이 밥상에 드는 이 자리가 좋아."
		"점심": return "밭일 끝에 그늘에서 먹던 점심이 생각나네."
		"저녁": return "옆집에도 저녁 짓는 냄새가 나기 시작했구나."
		_: return "우리 둘이 조용히 밤참 먹던 때가 떠오르네."
