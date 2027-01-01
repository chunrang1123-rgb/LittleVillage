extends RefCounted
## Resolve a selected implement to an existing, validated farm transaction.
## This bridge never spends stamina, changes an animal or grants items itself.
const State = preload("res://scripts/game_state.gd")
const Belt = preload("res://scripts/toolbelt.gd")
const ROOTS := ["carrot","potato","moonroot","onion"]
const CUTTABLE := ["tomato","cucumber","pepper","lettuce","zucchini","ember_pumpkin","frostleaf"]
const COLLECT := {7:"milk_pail",14:"milk_pail",13:"shears",16:"shears",17:"shears",
	12:"egg_basket",15:"egg_basket",32:"egg_basket",33:"egg_basket",18:"basket"}

static func collect_tool(target: int) -> String:
	return COLLECT.get(target,"collect")

static func care_tool(target: int, status: int) -> String:
	if status==State.CowState.HUNGRY: return "grain_scoop"
	if status==State.CowState.READY: return collect_tool(target)
	return "hand"

static func _species(farm: State, target: int, status: int, tool := "") -> int:
	var id := State.Housing.group_for(target)
	if id.is_empty(): return -1
	var species: Array = State.Housing.SPECS[id].targets
	# Only the shared entrance can redirect to another species in that house.
	if target!=species[0]: species = [target]
	for kind in species:
		if status==State.CowState.READY and tool not in ["","collect",collect_tool(kind)]: continue
		for member in farm.animal_members(kind):
			if member.state==status: return kind
	return -1

static func recommended(farm: State, target: int) -> String:
	if target in [29,30,31]: return "basket"
	if target==38: return "rod"
	if target==20: return "pickaxe"
	if COLLECT.has(target):
		var ready := _species(farm,target,State.CowState.READY)
		if ready>=0: return collect_tool(ready)
		if _species(farm,target,State.CowState.HUNGRY)>=0: return "grain_scoop"
		return "hand"
	var tool := farm.contextual_tool(target)
	if tool=="axe" and farm.item_count("saw")>0: return "saw"
	if tool=="compost": return "shovel"
	if tool=="sickle":
		var crop := farm.crop_ids[State.plot_index(target)]
		if crop in ROOTS: return "shovel"
		if crop in ["springbell","honeybean","pepper","tomato"]: return "basket"
		if crop in CUTTABLE: return "knife"
	return tool

static func _wrong(farm: State, target: int) -> String:
	var expected := recommended(farm,target)
	if expected!="hand": return "지금 필요한 도구는 %s입니다. B로 도구를 바꿀 수 있어요." % farm.tool_label(expected)
	if COLLECT.has(target): return "지금 돌볼 가축이 없어요. E로 축사 상태를 살펴보세요."
	if State.plot_index(target)>=0 or target in [8,9]: return "아직 자라고 있어요. 조금 더 기다려 주세요."
	return "가까이 다가가 E로 살펴보세요."

static func _at_house(farm: State, tool: String, target: int) -> String:
	var feeding := tool in ["grain_scoop","feed"]
	if not feeding and tool!="collect" and not COLLECT.values().has(tool):
		return _wrong(farm,target)
	var kind := _species(farm,target,State.CowState.HUNGRY if feeding else State.CowState.READY,tool)
	if kind<0: return _wrong(farm,target)
	if feeding: return farm.housing_feed(kind)
	return farm.housing_collect(kind)

static func use(farm: State, tool: String, target: int) -> String:
	# Shops, house, fishing and travel have their own controls. In particular,
	# never pass a hand action here that could buy or sell on a stale target.
	if COLLECT.has(target): return _at_house(farm,tool,target)
	if target in [29,30,31] and tool=="basket": return farm.collect_seed(target-29)
	if target==20 and tool=="pickaxe": return "E로 광산에 들어가 광맥에 곡괭이를 사용하세요."
	if target==38 and tool=="rod": return "E로 낚싯대를 펼치세요."
	var expected := farm.contextual_tool(target)
	var plot := State.plot_index(target)
	if plot>=0:
		if tool=="fertilizer" and farm.crop_states[plot] in [State.CropState.PLANTED,State.CropState.WATERED]:
			return farm.fertilize_plot(plot)
		if tool=="shovel" and expected=="hoe": return farm.use_tool("hoe",target)
		if expected=="sickle":
			var crop := farm.crop_ids[plot]
			if tool=="basket" or (tool=="knife" and crop in CUTTABLE) or (tool=="shovel" and crop in ROOTS):
				return farm.use_tool("sickle",target)
	if expected=="axe" and tool in ["saw","woodpack"]:
		if tool=="saw" and farm.item_count("saw")<1:
			return "철제 톱은 J 공방에서 먼저 만드세요. 지금은 도끼로 벨 수 있어요."
		return farm.use_tool("axe",target)
	if expected=="compost" and tool=="shovel": return farm.use_tool("compost",target)
	if tool==expected and expected!="hand": return farm.use_tool(tool,target)
	return _wrong(farm,target)
