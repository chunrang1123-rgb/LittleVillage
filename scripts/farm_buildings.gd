extends RefCounted
## The small courtyard run is sheltered by the main fence. Once relocated,
## only a torn fence interrupts feeding. Animals and existing eggs stay safe.
const COURT := Vector2(-85,286)
const FEES := {"coop":[800,1200],"cow":[2400,3600],"grazing":[1900,2700],"rabbit":[950,1450],"pig":[1800,2600]}
const GUARD_WOOD:=2
const REPAIR_COST:=4
const VISITS:=["","너구리가 철망을 뜯었어요. 닭장 앞 E로 수리해 주세요.","개가 짖자 너구리가 달아났어요!","튼튼한 철망이 너구리를 막았어요.","둘러친 울타리가 너구리를 막았어요."]
var legacy:=false
var has_cow:=false
var reinforced:=false
var torn:=false
var visit:=0
var roll_seed:=1

func start(farm)->void:
	# Only call for a brand-new game. Older farms keep their original residents.
	farm._housing.levels["coop"]=1
	farm._livestock["12"].owned=true
	farm.add_item("feed",3)
	roll_seed=randi_range(1,9999999)

func inherit_farm(farm)->void:
	# A pre-existing farm already owns a cow and chicken. Preserve inferred
	# building levels (including mixed herds) before activating paid permits.
	has_cow=true
	legacy=true
	roll_seed=randi_range(1,9999999)
	for id in FEES:
		var level:int=farm.housing_level(id)
		if level>0:farm._housing.levels[id]=level

func in_yard(farm)->bool:
	return farm.frontier and not legacy and farm.housing_level("coop")<2

func charge(id:String,upgrade:bool)->int:
	return int(FEES[id][int(upgrade)])

func night(farm)->void:
	visit=0
	if farm.housing_level("coop")<2 or farm.housing_count("coop")==0 or torn:return
	var rng:=RandomNumberGenerator.new()
	rng.seed=roll_seed*4000001+farm.day
	if rng.randi_range(0,99)>=25:return
	if reinforced:visit=3
	elif "companion" in farm and farm.companion.kind=="dog" and rng.randi_range(0,3)>0:
		visit=2
	elif "yard" in farm and rng.randi_range(0,99)<farm.yard.defense(farm.site_plan.at(farm,"coop")):
		visit=4
	else:
		visit=1
		torn=true

func secure(farm)->String:
	if farm.housing_level("coop")<2:return "바깥 닭장에서만 철망을 손볼 수 있어요."
	if reinforced:return "이미 철망을 보강했어요."
	if torn:
		if not farm.vitals.can_spend(REPAIR_COST):return "철망을 고치려면 기력 %d가 필요해요."%REPAIR_COST
		farm.vitals.spend(REPAIR_COST)
		torn=false
		visit=0
		return "철망을 고쳤어요. 다시 먹이를 줄 수 있어요."
	if not farm.remove_item("wood",GUARD_WOOD):return "철망을 보강하려면 목재 %d개가 필요해요."%GUARD_WOOD
	reinforced=true
	return "기둥을 덧대 철망을 보강했어요. 이제 너구리가 들어올 수 없어요."

func snapshot()->Dictionary:
	return {"legacy":legacy,"cow":has_cow,"seed":roll_seed,"reinforced":reinforced,"torn":torn,"visit":visit}

func restore(value:Variant)->bool:
	if not value is Dictionary or value.size()!=6:return false
	for key in ["legacy","cow","torn","reinforced"]:
		if not value.get(key) is bool:return false
	var housing=preload("res://scripts/ranch_housing.gd")
	if not housing._whole(value.get("seed"),1,9999999) or not housing._whole(value.get("visit"),0,4):return false
	if value.torn and value.reinforced:return false
	if value.visit==1 and not value.torn:return false
	if value.visit==3 and not value.reinforced:return false
	if value.visit in [2,4] and value.torn:return false
	roll_seed=int(value.seed)
	legacy=value.legacy
	has_cow=value.cow
	torn=value.torn
	reinforced=value.reinforced
	visit=int(value.visit)
	return true

func valid_layout(housing,baseline:Dictionary)->bool:
	var outside:bool=housing.levels.get("coop",0)==2
	if not outside and (reinforced or torn or visit>0):return false
	var birds:=0
	for target in baseline:
		var id:String=housing.group_for(target)
		if baseline[target] and not housing.levels.has(id):return false
		if id=="coop":birds+=int(baseline[target])+housing.extra_count(target)
	if legacy:return has_cow and baseline[12]
	return birds>=2 if outside else birds<=2
